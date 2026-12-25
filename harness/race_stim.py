#!/usr/bin/env python3
"""Recorded stimuli for the races that are too short to mean anything.

The equivalence checks drive each block with a stimulus built to CHECK it:
the loop filter gets one constant current step (2,000 samples, 3.6 us), the
co-simulated PLL's inverters an 11-14 ns staircase. That is the right job
for a check and the wrong one for a race: ngspice finishes the loop filter
in about 8 ms, less than xezim takes to start, so the ratio measured start-up
and noise. sim_race.py races those blocks instead on what the demo itself
put through them: the signals the transistor PLL recorded at that block,
over the whole co-simulated lock (golden_analog.raw, written by the golden
half of the whole-PLL co-simulation, every ngspice timepoint).

  * loop filter: the charge pump's output current, i.e. the current into
    the filter's input node. dra joins the pump and the filter only, so by
    KCL it is the current through the filter's first resistor, read from
    the two node voltages the raw file keeps: (v(dra) - v(xlf.int1)) / R1.
  * inverters: the voltage at the instance's input node inside the ring
    oscillator, v(xvco.outm1) for inv1 and v(xvco.outm2) for inv2.

SAMPLED AT EVENTS, not on a fixed grid, so neither side is handed work the
signal does not need: a new sample only when the signal has moved by more
than a tolerance (1% of its range). The current is cut into
piecewise-constant segments whose values conserve charge exactly (each is
the mean current over its segment), because that is what the filter
integrates; the voltage is level-crossing sampled.

Pure Python (no numpy): the harness runs with the system python3.
"""
import array
import re
import struct
import sys

# Event tolerance, as a fraction of the signal's range over the window.
TOL_FRAC = 0.01
# Times are quantised to the model bench's unit, so both sides step at the
# same instants and the bench's integer delays add up exactly.
QUANTUM_S = 1e-15
# The shortest segment kept, and the ramp SPICE gets in place of a step
# (a PWL source needs strictly increasing times; the ramp is centred on the
# step, so it moves no charge).
MIN_SEG_S = 1e-12
RAMP_S = 0.2e-12


# ------------------------------------------------------------------ raw file
def read_raw(path, names):
    """Vectors from an ngspice binary raw file (real data, one plot), as
    array('d') by name. Only the named vectors are returned."""
    data = open(path, "rb").read()
    mark = b"Binary:\n"
    i = data.index(mark) + len(mark)
    hdr = data[:i].decode("latin-1")
    if "complex" in hdr.split("Flags:", 1)[1].splitlines()[0]:
        raise ValueError("%s: complex raw data, not a transient" % path)
    nv = int(re.search(r"No\. Variables:\s*(\d+)", hdr).group(1))
    npts = int(re.search(r"No\. Points:\s*(\d+)", hdr).group(1))
    var_block = hdr.split("\nVariables:", 1)[1]
    have = [m.group(1) for m in re.finditer(r"(?m)^\s*\d+\s+(\S+)\s+\S+",
                                             var_block)][:nv]
    a = array.array("d")
    a.frombytes(data[i:i + 8 * nv * npts])
    if sys.byteorder != "little":
        a.byteswap()
    out = {}
    for n in names:
        if n not in have:
            raise KeyError("%s: no vector %s" % (path, n))
        out[n] = a[have.index(n)::nv]
    return out


# ------------------------------------------------------------------ sources
def injection_resistor(deck_text, node):
    """The one resistor of the filter deck that touches the injection node:
    (other node, ohms). The RC deck is the filter alone, so the current a
    source pushes into `node` all flows through it."""
    hits = []
    for line in deck_text.splitlines():
        f = line.split()
        if len(f) >= 4 and f[0][:1].upper() == "R" and node in f[1:3]:
            other = f[2] if f[1] == node else f[1]
            hits.append((other, spice_number(f[3])))
    if len(hits) != 1:
        raise ValueError("expected one resistor on %s, found %d"
                         % (node, len(hits)))
    return hits[0]


def spice_number(s):
    m = re.match(r"([-+]?[\d.]+(?:[eE][-+]?\d+)?)([a-zA-Z]*)", s)
    scale = {"t": 1e12, "g": 1e9, "meg": 1e6, "k": 1e3, "m": 1e-3,
             "u": 1e-6, "n": 1e-9, "p": 1e-12, "f": 1e-15}
    suf = m.group(2).lower()
    for k in ("meg", "t", "g", "k", "m", "u", "n", "p", "f"):
        if suf.startswith(k):
            return float(m.group(1)) * scale[k]
    return float(m.group(1))


def injected_current(raw, deck_text, node, inst):
    """(t, i): the current into `node` of the filter instance `inst` over
    the recorded run, from its first resistor's two node voltages."""
    other, ohms = injection_resistor(deck_text, node)
    va, vb = "v(%s)" % node, "v(%s.%s)" % (inst, other)
    d = read_raw(raw, ["time", va, vb])
    return d["time"], [(a - b) / ohms for a, b in zip(d[va], d[vb])], {
        "vector": "(%s - %s) / %g ohm" % (va, vb, ohms)}


def node_voltage(raw, vec):
    d = read_raw(raw, ["time", vec])
    return d["time"], list(d[vec]), {"vector": vec}


# ------------------------------------------------------------------ events
def q(t):
    return int(round(t / QUANTUM_S))


def charge_segments(t, x, tol):
    """Piecewise-constant segments [(t0_q, value)], plus the end time, both
    in quanta. A segment closes at the first sample more than `tol` from the
    sample that opened it (and at least MIN_SEG_S long); its value is the
    trapezoidal mean of x over it, so the charge of each segment, and so of
    the whole record, is the recording's own."""
    min_q = q(MIN_SEG_S)
    segs = []
    s, ref, area = 0, x[0], 0.0
    for k in range(1, len(t)):
        area += 0.5 * (x[k] + x[k - 1]) * (t[k] - t[k - 1])
        last = k == len(t) - 1
        if (abs(x[k] - ref) > tol and q(t[k]) - q(t[s]) >= min_q) or last:
            segs.append((q(t[s]), area / (t[k] - t[s])))
            s, ref, area = k, x[k], 0.0
    return segs, q(t[-1])


def level_events(t, x, tol):
    """[(t_q, v)]: the first sample, every sample more than `tol` from the
    last one kept, and the last sample. At most one event per quantum."""
    ev = [(q(t[0]), x[0])]
    for k in range(1, len(t)):
        tq = q(t[k])
        if (abs(x[k] - ev[-1][1]) > tol or k == len(t) - 1) and tq > ev[-1][0]:
            ev.append((tq, x[k]))
    return ev


def tol_of(x):
    return TOL_FRAC * (max(x) - min(x))


# ------------------------------------------------------------------ writers
def real_hex(v):
    return struct.pack(">d", float(v)).hex()


def replay_hex(events):
    """The bench's two columns: delay before each event (fs, -1 for the
    first, applied at time 0) and the value it applies."""
    dts, vs, prev = [], [], None
    for tq, v in events:
        dts.append(real_hex(-1.0 if prev is None else float(tq - prev)))
        vs.append(real_hex(v))
        prev = tq
    return "\n".join(dts) + "\n", "\n".join(vs) + "\n"


def pwl_card(points, per_line=8):
    """PWL(...) over continuation lines; times in seconds, %.15g so a
    femtosecond is still resolved at microseconds."""
    body = ["%.15g %.9g" % (tq * QUANTUM_S, v) for tq, v in points]
    lines = [" ".join(body[i:i + per_line])
             for i in range(0, len(body), per_line)]
    return "PWL(" + "\n+ ".join(lines) + ")"


WAVE_FILE = "in_wave.txt"


def wave_file(events):
    """XSPICE filesource's input: one 'time value' line per event."""
    return "".join("%.15g %.9g\n" % (tq * QUANTUM_S, v) for tq, v in events)


def filesource_card(np_, nn, path):
    """A voltage source between np_ and nn that replays `path` in order,
    interpolating linearly between samples as a PWL source does."""
    if nn in ("0", "gnd"):
        port = "%%v([%s])" % np_
    else:
        port = "%%vd([%s %s])" % (np_, nn)
    return ("a_s2r_in %s s2r_in_wave\n"
            ".model s2r_in_wave filesource (file=\"%s\" amploffset=[0] "
            "amplscale=[1] timeoffset=0 timescale=1 timerelative=false "
            "amplstep=false)\n" % (port, path))


def step_pwl(segs, t_end_q):
    """The segments as a PWL a SPICE source can take: each step a RAMP_S
    ramp centred on the bench's instant."""
    h = q(RAMP_S) / 2.0
    pts = [(0, segs[0][1])]
    for j in range(1, len(segs)):
        tq = segs[j][0]
        pts.append((tq - h, segs[j - 1][1]))
        pts.append((tq + h, segs[j][1]))
    pts.append((t_end_q, segs[-1][1]))
    return pts


def summary(t, x, events, tol, extra):
    d = {"window_s": t[-1] - t[0], "recorded_points": len(t),
         "events": len(events), "tolerance": tol,
         "range": [min(x), max(x)]}
    d.update(extra)
    return d
