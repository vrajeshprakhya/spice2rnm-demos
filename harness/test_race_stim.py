#!/usr/bin/env python3
"""race_stim's sampling and writers, on synthetic signals and a tiny raw
file written here. No simulator is run.

    python3 harness/test_race_stim.py
"""
import array
import struct
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import race_stim as rs  # noqa: E402

FAILS = []


def check(name, ok, detail=""):
    print("  %s %s%s" % ("ok  " if ok else "FAIL", name,
                         "" if ok else "  -- %s" % (detail,)))
    if not ok:
        FAILS.append(name)


# A pulse train: 1 mA for 2 ns every 100 ns, with a slow 1 uA leak between,
# on an uneven grid as ngspice would write it.
t, x = [], []
tt = 0.0
while tt < 1e-6:
    ph = tt % 100e-9
    t.append(tt)
    x.append(1e-3 if 50e-9 <= ph < 52e-9 else 1e-6)
    tt += 5e-12 if 49e-9 <= ph < 53e-9 else 1e-9
q_rec = sum(0.5 * (x[k] + x[k - 1]) * (t[k] - t[k - 1])
            for k in range(1, len(t)))
segs, t_end = rs.charge_segments(t, x, rs.tol_of(x))
q_seg = sum(v * ((segs[j + 1][0] if j + 1 < len(segs) else t_end)
                 - segs[j][0]) * rs.QUANTUM_S for j, (_, v) in enumerate(segs))
check("charge segments keep the recording's charge",
      abs(q_seg - q_rec) <= 1e-6 * abs(q_rec), (q_seg, q_rec))
check("a few segments per pulse, not one per sample",
      len(segs) < 6 * 10 and len(segs) >= 2 * 10, len(segs))
check("segment times are increasing", all(
    segs[j][0] < segs[j + 1][0] for j in range(len(segs) - 1)))
pwl = rs.step_pwl(segs, t_end)
check("the step PWL's times are strictly increasing", all(
    pwl[j][0] < pwl[j + 1][0] for j in range(len(pwl) - 1)))

v = [1.65 * abs((k % 400) / 100.0 - 2.0) for k in range(4000)]  # triangle
tv = [k * 1e-12 for k in range(4000)]
ev = rs.level_events(tv, v, rs.tol_of(v))
held_err = 0.0
j = 0
for k, tk in enumerate(tv):
    while j + 1 < len(ev) and ev[j + 1][0] <= rs.q(tk):
        j += 1
    held_err = max(held_err, abs(v[k] - ev[j][1]))
check("level events: a held value is never further than the tolerance",
      held_err <= rs.tol_of(v) + 1e-12, held_err)
check("level events keep the first and last sample",
      ev[0] == (0, v[0]) and ev[-1][1] == v[-1])

dts, vs = rs.replay_hex([(0, 1.0), (5, 2.0), (12, -0.5)])
d = [struct.unpack(">d", bytes.fromhex(h))[0] for h in dts.split()]
check("replay delays: -1 first, then the gaps", d == [-1.0, 5.0, 7.0], d)

deck = ("R1 dra  int1 300\nR2 int1 c1   200\nC1 c1 0 10n\n"
        "Iinj 0 dra DC 1m\n")
check("the injection resistor is found",
      rs.injection_resistor(deck, "dra") == ("int1", 300.0))
check("spice numbers", rs.spice_number("4.7k") == 4700.0
      and abs(rs.spice_number("10n") - 1e-8) < 1e-20
      and rs.spice_number("1meg") == 1e6)
card = rs.filesource_card("in", "0", "w.txt")
check("filesource drives the node", card.startswith("a_s2r_in %v([in]) ")
      and 'file="w.txt"' in card and "amplstep=false" in card, card)

# A clock: its shape read back from a sampled PWL card, then rebuilt longer.
P, E = 2e-9, 200e-12
card_pts = []
for k in range(4):
    t0 = k * P
    card_pts += [(t0, 0.0), (t0 + E, 1.8), (t0 + 0.6 * P, 1.8),
                 (t0 + 0.6 * P + E, 0.0)]
fine = []
for (ta, va), (tb, vb) in zip(card_pts, card_pts[1:]):
    for j in range(25):
        fine.append((ta + (tb - ta) * j / 25, va + (vb - va) * j / 25))
card = "VCLK clk 0 PWL(" + " ".join("%.9e %.9g" % p for p in fine) + ")"
check("PWL points read back", len(rs.pwl_points(card)) == len(fine))
sh = rs.clock_shape(rs.pwl_points(card))
check("clock shape: period, edge, swing, duty",
      abs(sh["period_s"] - P) < 1e-15 and abs(sh["edge_s"] - E) < 1e-15
      and sh["v_lo"] == 0.0 and sh["v_hi"] == 1.8
      and abs(sh["duty"] - 0.6) < 1e-6, sh)
du = rs.duty_sweep(5, 0.35, 0.65)
check("duty sweep: lo, up to hi, back to lo",
      [round(d, 6) for d in du] == [0.35, 0.5, 0.65, 0.5, 0.35], du)
corners = rs.clock_corners(P, E, 0.0, 1.8, rs.duty_sweep(100, 0.35, 0.65),
                           2e-12, seed=7)
check("clock corners: 4 a cycle, plus start and end",
      len(corners) == 4 * 100 + 2 and corners[0] == (0.0, 0.0)
      and corners[-1][1] == 0.0)
check("clock corners are seeded", corners == rs.clock_corners(
    P, E, 0.0, 1.8, rs.duty_sweep(100, 0.35, 0.65), 2e-12, seed=7))
ev = rs.clock_events(corners)
check("clock events: every corner kept",
      {rs.q(t) for t, _ in corners} <= {t for t, _ in ev})
steps = [abs(ev[j + 1][1] - ev[j][1]) for j in range(len(ev) - 1)]
check("clock events: no step on a ramp larger than 1% of the swing",
      max(steps) <= 0.018 + 1e-12, max(steps))
check("clock events: 100 a ramp, none on the flats",
      len(ev) == 1 + 2 * 100 * 100 + 2 * 100 + 1, len(ev))
mid = 0.9
cr = [ev[j][0] for j in range(len(ev) - 1)
      if (ev[j][1] < mid) != (ev[j + 1][1] < mid)]
check("clock events: one mid crossing per edge", len(cr) == 200, len(cr))

with tempfile.TemporaryDirectory() as td:
    p = Path(td) / "t.raw"
    names = ["time", "v(dra)", "v(xlf.int1)"]
    pts = [(0.0, 1.0, 1.0), (1e-9, 1.3, 1.0), (2e-9, 1.0, 1.0)]
    hdr = ("Title: t\nPlotname: Transient Analysis\nFlags: real\n"
           "No. Variables: 3\nNo. Points: 3\nVariables:\n"
           + "".join("\t%d\t%s\t%s\n" % (i, n, "time" if i == 0 else
                                         "voltage")
                     for i, n in enumerate(names)) + "Binary:\n")
    a = array.array("d", [c for row in pts for c in row])
    if sys.byteorder != "little":
        a.byteswap()
    p.write_bytes(hdr.encode() + a.tobytes())
    tt, ii, extra = rs.injected_current(p, deck, "dra", "xlf")
    check("current read from the raw file by KCL",
          list(tt) == [0.0, 1e-9, 2e-9]
          and abs(ii[1] - 1e-3) < 1e-12 and ii[0] == 0.0, (tt, ii))

print("RESULT: %s" % ("PASS" if not FAILS else "FAIL (%d)" % len(FAILS)))
sys.exit(1 if FAILS else 0)
