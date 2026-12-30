"""Portable speed race for a W-wire bus, any machine: circuit B, 30 ns
(6000 steps of 5 ps), SV model in xezim against the N-cell coupled RLGC
ladder in ngspice, RUNS runs per side, sides alternating. Each run starts
only when the load average is below max(1, cores/4), or below RACE_MAX_LOAD
when that is set (a machine whose background services keep the load just
over the default, with most cores idle, would otherwise wait forever).
Every run records the load it started at.

TIMED IS SIMULATION, AS harness/sim_race.py TIMES EVERY OTHER RACE: wall
clock, start to finish, of each simulator run, and each run is followed by
a SETUP run of the same side (SPICE: the deck stopped after one output
step; model: the bench stopped at time 0), so

    simulation = total - setup        (each side, each run)

The verdict is the ratio of the medians of simulation time: >= 1.1 model
faster, <= 1/1.1 SPICE faster, else too close to call. Setup and totals are
printed beside it. On macOS each run also goes through /usr/bin/time -l,
which gives the instructions the simulator retired. A run whose CPU time
exceeds 1.2x its wall time used more than one core and is NOT TIMED.

THE RACE IS ONLY A TIMING IF THE MODEL IS RIGHT, so it checks that before
anything is timed, and stops (exit 2, "INVALID RACE") when it is not:

  * the pairing: the bench (tb.sv), the terminations (pkg.sv) and the
    model (model.sv) must all be on the same nettypes, every package they
    name must be declared by a file the race compiles, and the model must
    be on the same nets as the published model beside MODEL.json. One
    Style makes all three, from spice2rnm's own net mode (ee by default
    since spice2rnm #153: one s2r_nets_pkg::s2r_ee net per port; udn, the
    default from #149 to #153: s2r_nets_pkg::s2r_g/s2r_j; both with
    s2r_nets_pkg.sv written and compiled first; legacy:
    s2r_nport_pkg::sum_net, which pkg.sv declares). The 2026-12-21 race wired a legacy bench (sum_net,
    s2r_nport_pkg never compiled) to udn terminations and model
    (s2r_nets_pkg never compiled either); xezim ran it without a word and
    the model came out 651 mV off, so its 34x was not a timing;
  * the answer: every run's largest gap against the exact response from
    the Touchstone file must be within MAX_GAP_MV (rule 5 allows 10 mV on
    the fit's own runs of this circuit), and the model's bench must echo
    the drive it was given.

usage: python3 race_w.py W BUS.sNp MODEL.json OUTDIR [N=50] [RUNS=3]
needs: make_bus.py (matrices, RT) beside this script; PYTHONPATH = spice2rnm
checkout; env XEZIM and NGSPICE (or both on PATH). RACE_MAX_GAP_MV
overrides the accuracy limit.
"""
import json
import os
import re
import resource
import shutil
import statistics
import subprocess
import sys
import time
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from make_bus import matrices, RT  # noqa: E402
from sim_race import setup_deck, stop_at_time0  # noqa: E402
import spice2rnm.nport_waveforms as nw  # noqa: E402
from spice2rnm.nport_waveforms import circuits, drive, reference_n  # noqa: E402
from spice2rnm.nport_fit import H, GRID, NModel  # noqa: E402
from spice2rnm.nport_sv import PKG_NAME, Style, model_sv, package  # noqa: E402
from spice2rnm.sparams import read_touchstone  # noqa: E402
try:    # spice2rnm with --nets (udn the default from #149, ee from #153)
    from spice2rnm import nets_pkg  # noqa: E402
    from spice2rnm.nport_sv import nets_style  # noqa: E402
except ImportError:    # older spice2rnm: legacy nets only
    nets_pkg = nets_style = None

W, BUS, MODEL_PATH, OUT = int(sys.argv[1]), sys.argv[2], sys.argv[3], Path(sys.argv[4])
N = int(sys.argv[5]) if len(sys.argv) > 5 else 50
RUNS = int(sys.argv[6]) if len(sys.argv) > 6 else 3
NSTEP = 6000
XZ = os.environ.get("XEZIM") or shutil.which("xezim")
NG = os.environ.get("NGSPICE") or shutil.which("ngspice")
assert XZ and NG, "set XEZIM and NGSPICE (or put both on PATH)"
MAX_LOAD = float(os.environ.get("RACE_MAX_LOAD") or max(1.0, os.cpu_count() / 4))
MODEL = NModel.load(MODEL_PATH)
PORTS, QUIET = circuits(2 * W)["B"]
# The model's net mode is spice2rnm's own (demo 7 fits with its default, ee
# since spice2rnm #153),
# so the race runs the nets the published model is on.
NETS = getattr(nets_pkg, "MODE", "legacy") if nets_pkg else "legacy"
MAX_GAP_MV = float(os.environ.get("RACE_MAX_GAP_MV", "30"))
MAX_CORES = 1.2
TIME_L = sys.platform == "darwin" and os.access("/usr/bin/time", os.X_OK)
HOME = str(Path.home())


class InvalidRace(Exception):
    pass


def tilde(s):
    return str(s).replace(HOME, "~")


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


def timed(cmd, cwd):
    """One simulator run: wall seconds, CPU seconds, cores used and (macOS)
    instructions retired, from /usr/bin/time -l."""
    pre = ["/usr/bin/time", "-l"] if TIME_L else []
    c0 = resource.getrusage(resource.RUSAGE_CHILDREN)
    t0 = time.perf_counter()
    p = subprocess.run(pre + cmd, cwd=cwd, capture_output=True, text=True,
                       timeout=7200)
    wall = time.perf_counter() - t0
    c1 = resource.getrusage(resource.RUSAGE_CHILDREN)
    cpu = (c1.ru_utime - c0.ru_utime) + (c1.ru_stime - c0.ru_stime)
    m = re.search(r"(\d+)\s+instructions retired", p.stderr)
    return {"wall": wall, "cpu": cpu, "cores": cpu / wall,
            "insn": int(m.group(1)) if m else None, "exit": p.returncode}, p


# ------------------------------------------------------------- the pairing

QUAL = re.compile(r"\b([A-Za-z_]\w*)::([A-Za-z_]\w*)")
PORT_NT = re.compile(r"\b(?:input|output|inout)\s+([A-Za-z_]\w*::[A-Za-z_]\w*)")
# A qualified name that is not called: a nettype or a type, not a function.
# The "same nets" test compares these alone. Under --nets ee the model and
# the terminations also CALL s2r_nets_pkg::s2r_ee_drive() to drive their
# nets, which the bench has no reason to, so comparing every qualified name
# refused a correctly paired ee race.
NET_QUAL = re.compile(r"\b([A-Za-z_]\w*)::([A-Za-z_]\w*)\b(?!\s*\()")


def code(text):
    """SystemVerilog with its comments removed."""
    return re.sub(r"//[^\n]*", "", re.sub(r"/\*.*?\*/", "", text, flags=re.S))


def race_style(d):
    """ONE Style for the bench, the terminations and the model, and the
    package file that declares its nets (compiled first), or none."""
    # udn and ee both take their nets from s2r_nets_pkg; nets_style() gives
    # the ee Style under ee. Testing for udn alone sent an ee model down the
    # legacy branch, and the pairing check refused the race.
    if NETS in ("udn", "ee"):
        pkg = nets_pkg.write_package(d)
        return nets_style(pkg.name), "s2r_nets_pkg.sv (written by spice2rnm)"
    return Style(PKG_NAME), "pkg.sv (spice2rnm's legacy package)"


def published_model_nets():
    """The nettypes on the ports of the published model beside MODEL.json
    (the fit writes <name>.sv next to <name>_model.json), or None."""
    mp = Path(MODEL_PATH)
    sv = mp.with_name(mp.name.replace("_model.json", ".sv"))
    if not sv.is_file() or sv == mp:
        return None, None
    return sorted(set(PORT_NT.findall(code(sv.read_text())))), sv.name


def check_pairing(d, files):
    """Raise InvalidRace unless the bench, the terminations and the model
    are on the same nets, every package they name is declared by a file
    the race compiles, and the model is on the published model's nets.
    Returns a one-line description of what was checked."""
    declared, used, nets = set(), {}, {}
    for f in files:
        t = code((d / f).read_text())
        declared |= set(re.findall(r"(?m)^\s*package\s+(\w+)\s*;", t))
        used[f] = {"%s::%s" % q for q in QUAL.findall(t)}
        nets[f] = {"%s::%s" % q for q in NET_QUAL.findall(t)}
    bad = []
    for f in files:
        for q in sorted(used[f]):
            if q.split("::")[0] not in declared:
                bad.append("%s uses %s, but no file the race compiles declares "
                           "package %s" % (f, q, q.split("::")[0]))
    trio = {f: nets[f] for f in ("tb.sv", "pkg.sv", "model.sv")}
    if len({frozenset(u) for u in trio.values()}) != 1:
        bad.append("the bench, the terminations and the model are not on the "
                   "same nets: " + "; ".join("%s on %s" % (f, ", ".join(sorted(u)) or "none")
                                             for f, u in trio.items()))
    pub, pub_name = published_model_nets()
    mine = sorted(set(PORT_NT.findall(code((d / "model.sv").read_text()))))
    if pub is not None and pub != mine:
        bad.append("the raced model is on %s but the published %s is on %s"
                   % (", ".join(mine), pub_name, ", ".join(pub)))
    if bad:
        raise InvalidRace("PAIRING MISMATCH in %s:\n  " % tilde(d) + "\n  ".join(bad))
    return ("bench, terminations and model all on %s; packages declared: %s%s"
            % (", ".join(sorted(trio["tb.sv"])), ", ".join(sorted(declared)),
               "; same nets as the published %s" % pub_name if pub is not None else ""))


# ------------------------------------------------------------- the two sides

def run_spice(d):
    d.mkdir(parents=True, exist_ok=True)
    (d / ".spiceinit").write_text("set num_threads=1\n")
    deck = ladder_deck(NSTEP)
    (d / "deck.cir").write_text(deck)
    sdeck, _ = setup_deck(deck)
    (d / "setup_deck.cir").write_text(sdeck)
    for f in ("out.txt", "setup_out.txt"):
        (d / f).unlink(missing_ok=True)
    tot, p = timed([NG, "-b", "deck.cir"], d)
    (d / "ngspice.log").write_text(p.stdout + p.stderr)
    sup, ps = timed([NG, "-b", "setup_deck.cir"], d)
    (d / "setup_ngspice.log").write_text(ps.stdout + ps.stderr)
    if tot["exit"] or sup["exit"] or not (d / "setup_out.txt").is_file():
        raise InvalidRace("ngspice failed in %s (exit %d, setup exit %d)"
                          % (tilde(d), tot["exit"], sup["exit"]))
    a = np.loadtxt(d / "out.txt")
    tg = np.arange(NSTEP) * H * 1e-9
    v = np.array([np.interp(tg, a[:, 0], a[:, 2 * k + 1]) for k in range(2 * W)]).T
    return v, tot, sup, None


def run_sv(d):
    d.mkdir(parents=True, exist_ok=True)
    s, declared_by = race_style(d)
    # Legacy: package() declares s2r_nport_pkg and its terminations. udn and
    # ee: the terminations alone, on the Style's nets; s2r_nets_pkg.sv
    # declares them.
    (d / "pkg.sv").write_text(package(PKG_NAME, s if NETS in ("udn", "ee") else None))
    (d / "model.sv").write_text(model_sv(MODEL, module="nport_dut", style=s))
    nw.NSTEP = NSTEP
    tb = nw._tb_sv_n(PORTS, "nport_dut", s)
    (d / "tb.sv").write_text(tb)
    (d / "tb_t0.sv").write_text(stop_at_time0(tb))
    dv = drive_span(NSTEP)
    (d / "drive.txt").write_text("\n".join("%.17e" % x for x in dv) + "\n")
    files = [str(x) for x in s.files] + ["pkg.sv", "model.sv"]
    pairing = check_pairing(d, files + ["tb.sv"])
    (d / "out.txt").unlink(missing_ok=True)
    head = [XZ, "--max-time", "%dns" % (NSTEP * 0.005 + 10), "-s", "tb"] + files
    tot, p = timed(head + ["tb.sv"], d)
    (d / "xezim.log").write_text(p.stdout + p.stderr)
    if "TB_DONE" not in p.stdout + p.stderr:
        raise InvalidRace("xezim did not finish in %s:\n%s"
                          % (tilde(d), (p.stdout + p.stderr)[-1500:]))
    a = np.loadtxt(d / "out.txt")
    if a.shape != (NSTEP, 2 * W + 1):
        raise InvalidRace("%s/out.txt is %s, not %s" % (tilde(d), a.shape, (NSTEP, 2 * W + 1)))
    if np.abs(a[:, 0] - dv[:NSTEP]).max() > 1e-9:
        raise InvalidRace("%s: the bench's output is not the drive it was given" % tilde(d))
    (d / "out.txt").rename(d / "out_keep.txt")
    sup, ps = timed(head + ["tb_t0.sv"], d)
    (d / "setup_xezim.log").write_text(ps.stdout + ps.stderr)
    (d / "out_keep.txt").rename(d / "out.txt")
    if sup["exit"] or "Simulation finished at time 0 " not in ps.stdout + ps.stderr:
        raise InvalidRace("the model's setup run did not stop cleanly at time 0 in %s"
                          % tilde(d))
    build = re.search(r"^git (\S+)", p.stdout, re.M)
    return a[:, 1:], tot, sup, {"pairing": pairing, "nets_declared_by": declared_by,
                                "xezim_build": build.group(1) if build else None}


def med(rows, side, key):
    xs = [r[key] for r in rows if r["side"] == side and r[key] is not None]
    return float(statistics.median(xs)) if xs else None


def fmt(x, unit="s"):
    if x is None:
        return "-"
    return ("%.3g %s" % (x, unit)) if x < 100 else ("%.0f %s" % (x, unit))


def mi(x):
    return "-" if x is None else "%.0f Mi" % (x / 1e6)


def main():
    sp = read_touchstone(BUS)
    assert np.allclose(sp.freq_hz * 1e-9, GRID), "the bus file is not on the model grid"
    ref = reference_n(GRID, sp.s, PORTS)[:NSTEP]
    pt = sum(len(MODEL.fam[nm]["poles"]) * len(MODEL.fam[nm]["coef"]) for nm in MODEL.fam)
    print("%d ports; pairs per family %s; pole-terms %d; ladder N=%d; %d runs per side"
          % (2 * W, {nm: int(sum(1 for p in MODEL.fam[nm]["poles"] if p.imag)) for nm in MODEL.fam},
             pt, N, RUNS), flush=True)
    print("nets: %s (spice2rnm's net mode); accuracy limit %.0f mV against the exact response"
          % (NETS, MAX_GAP_MV), flush=True)
    rows, info = [], {}
    OUT.mkdir(parents=True, exist_ok=True)

    def save(status):
        (OUT / "race.json").write_text(json.dumps(
            {"status": status, "nets": NETS, "max_gap_mv": MAX_GAP_MV,
             "metric": "wall seconds; sim = total - setup, per run; median of runs",
             "instructions": "retired, from /usr/bin/time -l" if TIME_L else None,
             "xezim": tilde(XZ), "ngspice": tilde(NG), "info": info, "runs": rows},
            indent=1))

    try:
        for r in range(RUNS):
            for side in (("sv", "spice") if r % 2 == 0 else ("spice", "sv")):
                while os.getloadavg()[0] >= MAX_LOAD:
                    time.sleep(15)
                ld = os.getloadavg()[0]
                v, tot, sup, extra = (run_sv if side == "sv" else run_spice)(
                    OUT / ("%s_%d" % (side, r)))
                if extra and not info:
                    info.update(extra)
                    print("pairing: " + extra["pairing"], flush=True)
                mx = 1e3 * np.abs(v[:len(ref)] - ref).max()
                timed_ok = bool(tot["cores"] <= MAX_CORES and sup["cores"] <= MAX_CORES)
                sim = tot["wall"] - sup["wall"]
                insn_sim = (tot["insn"] - sup["insn"]) if tot["insn"] and sup["insn"] else None
                rows.append(dict(side=side, run=r, total=tot["wall"], setup=sup["wall"],
                                 sim=sim, cpu=tot["cpu"], cores=tot["cores"],
                                 setup_cores=sup["cores"], insn_total=tot["insn"],
                                 insn_setup=sup["insn"], insn_sim=insn_sim, load=ld,
                                 timed=timed_ok, max_mv=float(mx)))
                print("B run %d %-5s total %6.3f s = setup %6.3f s + sim %6.3f s  "
                      "instr sim %s  cores %.2f  load %.2f %s largest gap %.2f mV vs exact"
                      % (r, side, tot["wall"], sup["wall"], sim, mi(insn_sim), tot["cores"],
                         ld, "" if timed_ok else "NOT TIMED", mx), flush=True)
                if not mx <= MAX_GAP_MV:
                    raise InvalidRace(
                        "%s is %.1f mV off the exact response (limit %.0f mV): a model "
                        "this wrong is not the model, so its time is not a timing"
                        % ("the model" if side == "sv" else "SPICE's ladder", mx, MAX_GAP_MV))
    except InvalidRace as e:
        save("invalid: %s" % e)
        print("INVALID RACE: %s" % e, flush=True)
        sys.exit(2)
    save("ok")
    if not all(x["timed"] for x in rows):
        print("NOT TIMED: a run used more than one core")
        return
    m = {s: {k: med(rows, s, k) for k in ("setup", "sim", "total", "insn_setup",
                                          "insn_sim", "insn_total")}
         for s in ("sv", "spice")}
    print()
    print("  wall, median of %d       setup       sim         total       "
          "instr setup  instr sim  instr total" % RUNS)
    for s, name in (("spice", "SPICE (ngspice)"), ("sv", "model (xezim)  ")):
        print("  %s          %-11s %-11s %-11s %-12s %-10s %s" % (
            name, fmt(m[s]["setup"]), fmt(m[s]["sim"]), fmt(m[s]["total"]),
            mi(m[s]["insn_setup"]), mi(m[s]["insn_sim"]), mi(m[s]["insn_total"])))
    q = m["spice"]["sim"] / m["sv"]["sim"]
    qt = m["spice"]["total"] / m["sv"]["total"]
    qi = (m["spice"]["insn_sim"] / m["sv"]["insn_sim"]
          if m["spice"]["insn_sim"] and m["sv"]["insn_sim"] else None)
    print("  SPICE/model: simulation %.2fx (the verdict), totals %.2fx%s"
          % (q, qt, ", instructions on simulation %.2fx" % qi if qi else ""))
    print("  xezim %s (%s); ngspice %s"
          % (info.get("xezim_build"), tilde(XZ), tilde(NG)))
    print("B 30 ns, %d ports, simulation time: model %.3f s, SPICE %.3f s: SPICE/model %.2fx -> %s" % (
        2 * W, m["sv"]["sim"], m["spice"]["sim"], q,
        "model faster (S PASS)" if q >= 1.1 else "SPICE faster (S FAIL)" if q <= 1 / 1.1
        else "too close to call"))


if __name__ == "__main__":
    main()
