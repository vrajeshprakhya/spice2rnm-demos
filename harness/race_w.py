"""Portable speed race for a W-wire bus, any machine: circuit B, 30 ns
(6000 steps of 5 ps), SV model in xezim against the N-cell coupled RLGC
ladder in ngspice, RUNS runs per side, sides alternating, CPU time of the
simulator child only (sim_cost.measure). Each run starts only when the load
average is below max(1, cores/4); a run whose CPU time exceeds 1.2x its wall
time used more than one core and is NOT TIMED. The verdict is the ratio of
medians: >= 1.1 model faster, <= 1/1.1 SPICE faster, else too close to call.
Accuracy of each run is reported against the exact response computed from
the Touchstone file.

usage: python3 race_w.py W BUS.sNp MODEL.json OUTDIR [N=50] [RUNS=3]
needs: make_bus.py (matrices, RT) beside this script; PYTHONPATH = spice2rnm
checkout; env XEZIM and NGSPICE (or both on PATH).
"""
import json
import os
import shutil
import subprocess
import sys
import time
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_bus import matrices, RT  # noqa: E402
import spice2rnm.nport_waveforms as nw  # noqa: E402
from spice2rnm.nport_waveforms import circuits, drive, reference_n  # noqa: E402
from spice2rnm.nport_fit import H, GRID, NModel  # noqa: E402
from spice2rnm.nport_sv import PKG_NAME, Style, model_sv, package  # noqa: E402
from spice2rnm.sim_cost import measure  # noqa: E402
from spice2rnm.sparams import read_touchstone  # noqa: E402

W, BUS, MODEL_PATH, OUT = int(sys.argv[1]), sys.argv[2], sys.argv[3], Path(sys.argv[4])
N = int(sys.argv[5]) if len(sys.argv) > 5 else 50
RUNS = int(sys.argv[6]) if len(sys.argv) > 6 else 3
NSTEP = 6000
XZ = os.environ.get("XEZIM") or shutil.which("xezim")
NG = os.environ.get("NGSPICE") or shutil.which("ngspice")
assert XZ and NG, "set XEZIM and NGSPICE (or put both on PATH)"
MODEL = NModel.load(MODEL_PATH)
PORTS, QUIET = circuits(2 * W)["B"]


def drive_span(nstep):
    t = np.arange(nstep + 1) * H
    return drive(np.mod(t, 6000 * H))


def ladder_deck(nstep):
    L, C = matrices(W)
    L, C = L * 1e-9, C * 1e-9
    v = drive_span(nstep)
    t_ps = np.arange(nstep + 1) * H * 1e3
    pwl = " ".join("%.4fp %.12e" % (a, b) for a, b in zip(t_ps, v))
    out = ["* race B: %d-wire bus, %d-cell coupled RLGC ladder" % (W, N),
           "VD d 0 PWL(%s)" % pwl, "EN dn 0 d 0 -1"]
    node = lambda w, c: ("n%d" % (w + 1) if c == 0 else
                         "n%d" % (W + w + 1) if c == N else "x%d_%d" % (w, c))
    for k, (R, sg) in enumerate(PORTS):
        n = "n%d" % (k + 1)
        out.append(("RS%d %s %s %r" % (k + 1, "d" if sg > 0 else "dn", n, R))
                   if sg else "RT%d %s 0 %r" % (k + 1, n, R))
    for c in range(N):
        for w in range(W):
            m = "m%d_%d" % (w, c)
            out.append("R%d_%d %s %s %.6e" % (w, c, node(w, c), m, RT / N))
            out.append("L%d_%d %s %s %.6e" % (w, c, m, node(w, c + 1), L[w, w] / N))
        for i in range(W):
            for j in range(i + 1, W):
                out.append("K%d_%d_%d L%d_%d L%d_%d %.9f" % (
                    i, j, c, i, c, j, c, L[i, j] / np.sqrt(L[i, i] * L[j, j])))
    for c in range(N + 1):
        f = (0.5 if c in (0, N) else 1.0) / N
        for i in range(W):
            out.append("C%d_%d %s 0 %.6e" % (i, c, node(i, c), f * C[i].sum()))
            for j in range(i + 1, W):
                out.append("CC%d_%d_%d %s %s %.6e" % (
                    i, j, c, node(i, c), node(j, c), -f * C[i, j]))
    out.append(".tran 5p %gp" % (nstep * H * 1e3))
    out += [".control", "run",
            "wrdata out.txt " + " ".join("v(n%d)" % (k + 1) for k in range(2 * W)),
            "quit", ".endc", ".end"]
    return "\n".join(out) + "\n"


def run_spice(d):
    d.mkdir(parents=True, exist_ok=True)
    (d / ".spiceinit").write_text("set num_threads=1\n")
    (d / "deck.cir").write_text(ladder_deck(NSTEP))
    (d / "out.txt").unlink(missing_ok=True)
    with measure("ngspice ladder B N=%d" % N, span_steps=NSTEP) as c:
        p = subprocess.run([NG, "-b", "deck.cir"], cwd=d, capture_output=True,
                           text=True, timeout=7200)
    (d / "ngspice.log").write_text(p.stdout + p.stderr)
    a = np.loadtxt(d / "out.txt")
    tg = np.arange(NSTEP) * H * 1e-9
    return np.array([np.interp(tg, a[:, 0], a[:, 2 * k + 1]) for k in range(2 * W)]).T, c


def run_sv(d):
    d.mkdir(parents=True, exist_ok=True)
    s = Style(PKG_NAME)
    (d / "pkg.sv").write_text(package(PKG_NAME, None))
    (d / "model.sv").write_text(model_sv(MODEL, module="nport_dut", style=None))
    nw.NSTEP = NSTEP
    (d / "tb.sv").write_text(nw._tb_sv_n(PORTS, "nport_dut", s))
    (d / "drive.txt").write_text("\n".join("%.17e" % x for x in drive_span(NSTEP)) + "\n")
    (d / "out.txt").unlink(missing_ok=True)
    cmd = [XZ, "--max-time", "%dns" % (NSTEP * 0.005 + 10), "-s", "tb"] + \
          [str(x) for x in s.files] + ["pkg.sv", "model.sv", "tb.sv"]
    with measure("xezim B", span_steps=NSTEP) as c:
        p = subprocess.run(cmd, cwd=d, capture_output=True, text=True, timeout=7200)
    (d / "xezim.log").write_text(p.stdout + p.stderr)
    assert "TB_DONE" in p.stdout + p.stderr, (p.stdout + p.stderr)[-1500:]
    a = np.loadtxt(d / "out.txt")
    assert a.shape == (NSTEP, 2 * W + 1), a.shape
    return a[:, 1:], c


def main():
    sp = read_touchstone(BUS)
    assert np.allclose(sp.freq_hz * 1e-9, GRID), "the bus file is not on the model grid"
    ref = reference_n(GRID, sp.s, PORTS)[:NSTEP]
    pt = sum(len(MODEL.fam[nm]["poles"]) * len(MODEL.fam[nm]["coef"]) for nm in MODEL.fam)
    print("%d ports; pairs per family %s; pole-terms %d; ladder N=%d; %d runs per side"
          % (2 * W, {nm: int(sum(1 for p in MODEL.fam[nm]["poles"] if p.imag)) for nm in MODEL.fam},
             pt, N, RUNS), flush=True)
    rows = []
    for r in range(RUNS):
        for side in (("sv", "spice") if r % 2 == 0 else ("spice", "sv")):
            while os.getloadavg()[0] >= max(1.0, os.cpu_count() / 4):
                time.sleep(15)
            ld = os.getloadavg()[0]
            v, c = (run_sv if side == "sv" else run_spice)(OUT / ("%s_%d" % (side, r)))
            e = v[:len(ref)] - ref
            mx = 1e3 * np.abs(e).max()
            timed = bool(c.cpu_s / c.wall_s <= 1.2)
            rows.append(dict(side=side, run=r, cpu=c.cpu_s, wall=c.wall_s, load=ld,
                             timed=timed, max_mv=float(mx)))
            print("B run %d %-5s cpu %7.2f s wall %7.2f s load %.2f %s largest gap %.2f mV vs exact"
                  % (r, side, c.cpu_s, c.wall_s, ld, "" if timed else "NOT TIMED", mx), flush=True)
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "race.json").write_text(json.dumps(rows, indent=1))
    med = {}
    for s in ("sv", "spice"):
        xs = [x["cpu"] for x in rows if x["side"] == s and x["timed"]]
        med[s] = float(np.median(xs)) if len(xs) == RUNS else None
    if None in med.values():
        print("NOT TIMED: a run used more than one core")
        return
    q = med["spice"] / med["sv"]
    print("B 30 ns, %d ports: model %.2f s, SPICE %.2f s: SPICE/model %.2fx -> %s" % (
        2 * W, med["sv"], med["spice"], q,
        "model faster (S PASS)" if q >= 1.1 else "SPICE faster (S FAIL)" if q <= 1 / 1.1
        else "too close to call"))


if __name__ == "__main__":
    main()
