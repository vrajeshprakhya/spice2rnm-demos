#!/usr/bin/env python3
"""Race SPICE against the generated model, on the same job, and say how long
each took.

The speed-up is the reason a model exists, so it is measured here every time
the showcase is refreshed instead of being quoted from an old run. Each race
uses a pair the equivalence check already left behind in the run directory:

  * the transistor circuit as an ngspice deck, and
  * the generated model with the testbench that drives it with the SAME
    input, over the same stretch of simulated time,

so both sides do the same job and only the thing doing the computing
differs. Both are run from a scratch copy, so timing never writes over the
evidence the showcase publishes.

The times are wall clock, start to finish as a user would run them: starting
the program, reading the input, simulating, writing the result. When both
sides finish in under REPEAT_BELOW_S seconds the race is run three times and
the median kept with the spread printed; otherwise once, and it says so. The
whole PLL is always run three times.

ONE CORE EACH. ngspice is limited to one thread. Its installed default here
is 8, and on a circuit of two transistors the threads spend their time
waiting for each other: SPICE came out several times slower than it is, and
the model got the credit. The model side runs on one core as it is. The
cores each side really used (CPU time over wall time) are measured on every
run, and a race where either side used more than one is not timed.

    python3 harness/sim_race.py CASE [--runs ~/s2r_runs] [--out DIR]

writes DIR/timing.txt (for a reader) and DIR/timing.json (for a tool).
"""
import argparse
import json
import os
import re
import resource
import shutil
import statistics
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timezone
from pathlib import Path

HOME = Path.home()
NGSPICE = os.environ.get("NGSPICE", str(HOME / "ngspice-install/bin/ngspice"))
XEZIM = os.environ.get("XEZIM", str(HOME / "xezim/target/release/xezim"))
S2R = Path(os.environ.get("S2R", str(HOME / "spice2rnm")))
# THREE RUNS, NOT ONE, below two minutes a side. On this machine the same
# race measured 23 s and then 65 s for SPICE a few minutes apart (and 51 s
# then 93 s for a model), so one run is a sample of the machine as much as
# of the simulators. The two sides take turns inside each run, so a busy
# machine slows both; the median is kept and the spread is printed.
REPEAT_BELOW_S = 120.0
TIMEOUT_S = 3600
# The co-simulation's two libraries, by the names demo_4a_pll_cosim.sh uses.
NGLIB = Path(os.environ.get("NGLIB", str(HOME / "ngspice-46-shared/src/.libs")))
COSIM = Path(os.environ.get("COSIM", str(HOME / "ams-cosim")))
BRIDGE = Path(os.environ.get("BRIDGE", str(COSIM / "ams_bridge.so")))
# ngspice reads .spiceinit from the directory it runs in, after its own
# spinit, so this wins over an installed default. The shared library reads
# it too. OMP_NUM_THREADS would not do: ngspice sets its own count.
NGSPICE_THREADS = 1
# CPU time over wall time. One busy core reads 1.0; timer grain moves it a
# little, and a second working (or spinning) thread moves it well past this.
MAX_CORES = 1.2
SYSTEM_RUNS = 3
# Closer than this, or with the two sides' times overlapping, a ratio is
# the machine's mood and not a result, and the table says so.
CLOSE = 0.10


# ------------------------------------------------------------------ the pairs
def waveform(label, eqdir):
    """The waveform route: spice_tran/transient.cir against the model run by
    tb_equiv.sv. The model's file is read from the command the check itself
    recorded in xezim.log, so the race runs exactly what was compared."""
    return {"kind": "waveform", "label": label, "dir": eqdir}


def rc(label, blockdir):
    """The RC route: rc_tran.cir against tb_rc.sv driving <block>.sv."""
    return {"kind": "rc", "label": label, "dir": blockdir}


CASES = {
    "lpf2": {"run": "lpf2",
             "pairs": [waveform("RC low-pass filter (rc_lpf2)", "equivalence")]},
    "dcc2": {"run": "dcc2",
             "pairs": [waveform("duty-cycle corrector (dcc)", "equivalence")],
             # Printed only while the model is the slower side, so it
             # cannot outlive the problem it explains.
             "slow_why": (
                 "two causes, both in the model rather than the circuit. It "
                 "takes a fixed 1.76 ps step for the whole run, about "
                 "290,000 steps, where ngspice stretches its step whenever "
                 "the signal is quiet. And its $tanh switching curve sits "
                 "inside the step loop, which keeps xezim in its slower "
                 "interpreted mode (its log shows about 150 us per step)")},
    "pi": {"run": "demo3_pi",
           "pairs": [{"kind": "pi", "label": "phase interpolator, all 9 codes"}]},
    "pll_cosim": {
        "run": "demo4_pll",
        "pairs": [waveform("inverter inv1", "inv1/equivalence"),
                  waveform("inverter inv2", "inv2/equivalence"),
                  rc("loop filter lpfilt", "lpfilt")],
        # The whole loop, in both halves of the co-simulation the run
        # already made: same testbench, same RTL, only the analog differs.
        "system": {"label": "whole PLL, co-simulated",
                   "dir": "cosim",
                   "models": ["cosim/analog/netlist_top.sv",
                              "cpump/cpump.sv", "lpfilt/lpfilt.sv",
                              "ro_vco/ro_vco.sv"],
                   "rtl": ["pfd.sv", "divn.sv"],
                   "tb": "tb_pll.sv",
                   "pass": "PLL-OK"},
        "not_raced": {
            "ro_vco": "oscillator: its SPICE side is the characterisation "
                      "sweep, not a deck kept beside the model's run",
            "cpump": "charge pump: the same, its SPICE side is the "
                     "characterisation sweep"}},
    # The same PLL generated with --nets udn: the models' nets come from
    # s2r_nets_pkg, which has to be compiled before anything that uses it.
    "pll_cosim_udn": {
        "run": "demo4_pll_udn",
        "pairs": [waveform("inverter inv1", "inv1/equivalence"),
                  waveform("inverter inv2", "inv2/equivalence"),
                  rc("loop filter lpfilt", "lpfilt")],
        "system": {"label": "whole PLL, co-simulated",
                   "dir": "cosim",
                   "models": ["cosim/analog/s2r_nets_pkg.sv",
                              "cosim/analog/netlist_top.sv",
                              "cpump/cpump.sv", "lpfilt/lpfilt.sv",
                              "ro_vco/ro_vco.sv"],
                   "rtl": ["pfd.sv", "divn.sv"],
                   "tb": "tb_pll.sv",
                   "pass": "PLL-OK"},
        "not_raced": {
            "ro_vco": "oscillator: its SPICE side is the characterisation "
                      "sweep, not a deck kept beside the model's run",
            "cpump": "charge pump: the same, its SPICE side is the "
                     "characterisation sweep"}},
    "pll_nocosim": {
        "run": "demo4b_pll",
        "pairs": [waveform("inverter inv1", "inv1/equivalence"),
                  waveform("inverter inv2", "inv2/equivalence"),
                  rc("loop filter lpfilt", "lpfilt")],
        "not_raced": {
            "ro_vco": "oscillator: its SPICE side is the characterisation "
                      "sweep, not a deck kept beside the model's run",
            "cpump": "charge pump: the same"}},
}

NOT_RACED_CASES = {
    "lpf2_house": (
        "Not raced separately: the same circuit and the same model as lpf2, "
        "generated in the house style. See ../lpf2/timing.txt."),
}


# ------------------------------------------------------------------ helpers
def local_outputs(text):
    """Point every file a deck or testbench WRITES at the current directory,
    so the scratch copy writes into itself and not into the run directory."""
    text = re.sub(r"(?m)^(\s*wrdata\s+)\S*/(\S+)", r"\1\2", text)
    text = re.sub(r'(\$fopen\(\s*")[^"]*/([^"/]+")', r"\1\2", text)
    return text


def copy_rewritten(src, dst):
    dst.write_text(local_outputs(src.read_text()))


def spice_stop_s(deck_text):
    m = re.search(r"(?im)^\s*\.?tran\s+(\S+)\s+(\S+)", deck_text)
    return float(m.group(2)) if m else None


def model_stop_s(stdout, *texts):
    """xezim prints its finish time in the finest precision among the files
    it compiled, which need not be the testbench's own: the PLL's bench is
    1ps/1ps beside models that are 1fs/1fs, and reading the number in the
    bench's unit made 2.9 us into 2.9 ms. So pass every compiled file."""
    m = re.search(r"Simulation finished at time (\d+)", stdout)
    unit = {"fs": 1e-15, "ps": 1e-12, "ns": 1e-9, "us": 1e-6, "ms": 1e-3,
            "s": 1.0}
    steps = [int(n) * unit[u] for t in texts for n, u in re.findall(
        r"(?m)^\s*`timescale\s+\d+\s*[fpnum]?s\s*/\s*(\d+)\s*"
        r"(fs|ps|ns|us|ms|s)\b", t)]
    if not m or not steps:
        return None
    return int(m.group(1)) * min(steps)


def run(cmd, cwd, env=None):
    """Returns (wall seconds, cores used, the finished process)."""
    c0 = resource.getrusage(resource.RUSAGE_CHILDREN)
    t0 = time.perf_counter()
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True,
                       timeout=TIMEOUT_S, env=env)
    dt = time.perf_counter() - t0
    c1 = resource.getrusage(resource.RUSAGE_CHILDREN)
    cpu = (c1.ru_utime - c0.ru_utime) + (c1.ru_stime - c0.ru_stime)
    return dt, cpu / dt, p


def limit_threads(cwd):
    (Path(cwd) / ".spiceinit").write_text(
        "set num_threads=%d\n" % NGSPICE_THREADS)


def core_problems(sp_cores, m_cores):
    return ["%s used %.2f cores, so this was not one core each" % (who, c)
            for who, c in (("SPICE", sp_cores), ("the model", m_cores))
            if c > MAX_CORES]


def verdict_of(spice, model):
    """'faster', 'SLOWER' or 'close', from the two lists of times."""
    r = statistics.median(spice) / statistics.median(model)
    apart = min(spice) > max(model) or min(model) > max(spice)
    if not apart or 1 / (1 + CLOSE) <= r <= 1 + CLOSE:
        return "close"
    return "faster" if r > 1 else "SLOWER"


def fmt_s(s):
    if s is None:
        return "-"
    return "%.3g s" % s if s < 100 else "%.0f s" % s


def fmt_t(s):
    if s is None:
        return "?"
    for unit, k in (("s", 1), ("ms", 1e-3), ("us", 1e-6), ("ns", 1e-9),
                    ("ps", 1e-12)):
        if s >= k:
            return "%.4g %s" % (s / k, unit)
    return "%.3g s" % s


def git_rev(path):
    try:
        return subprocess.run(["git", "-C", str(path), "rev-parse", "--short",
                               "HEAD"], capture_output=True, text=True,
                              check=True).stdout.strip()
    except Exception:
        return "unknown"


# ------------------------------------------------------------------ one race
def prepare(pair, rundir, tmp):
    """Copy one pair into tmp. Returns (spice_jobs, model_job, notes):
    spice_jobs is a list of (cwd, deck-name, stop_s); model_job is
    (cwd, [files], tb_text)."""
    kind = pair["kind"]
    if kind == "waveform":
        eq = rundir / pair["dir"]
        log = (eq / "xezim.log").read_text()
        m = re.search(r"^# command\s*:\s*(.+)$", log, re.M)
        files = m.group(1).split()[1:]
        tb = eq / "tb_equiv.sv"
        # Every source the check compiled ahead of its testbench, in its
        # order: under --nets udn that is s2r_nets_pkg.sv first and then
        # the model, so taking only the first file raced the package alone.
        srcs = [Path(f) for f in files
                if f.endswith(".sv") and Path(f).name != tb.name]
        for f in eq.glob("*.hex"):
            shutil.copy(f, tmp / f.name)
        for f in srcs:
            shutil.copy(f, tmp / f.name)
        copy_rewritten(tb, tmp / tb.name)
        sp = tmp / "spice"
        sp.mkdir()
        deck = eq / "spice_tran" / "transient.cir"
        copy_rewritten(deck, sp / deck.name)
        return ([(sp, deck.name, spice_stop_s(deck.read_text()))],
                (tmp, [f.name for f in srcs] + [tb.name], tb.read_text()))
    if kind == "rc":
        blk = rundir / pair["dir"]
        eq = blk / "equivalence"
        model = blk / (blk.name + ".sv")
        shutil.copy(model, tmp / model.name)
        copy_rewritten(eq / "tb_rc.sv", tmp / "tb_rc.sv")
        sp = tmp / "spice"
        sp.mkdir()
        copy_rewritten(eq / "rc_tran.cir", sp / "rc_tran.cir")
        # Under --nets udn or ee the model's nets come from s2r_nets_pkg,
        # which xezim compiles ahead of the model. The run writes it at its
        # top; ee's model calls the package's functions, so without it the
        # model half does not compile.
        names = [model.name, "tb_rc.sv"]
        for pkg in (blk / "s2r_nets_pkg.sv", rundir / "s2r_nets_pkg.sv"):
            if pkg.is_file():
                shutil.copy(pkg, tmp / pkg.name)
                names.insert(0, pkg.name)
                break
        return ([(sp, "rc_tran.cir",
                  spice_stop_s((eq / "rc_tran.cir").read_text()))],
                (tmp, names,
                 (eq / "tb_rc.sv").read_text()))
    if kind == "pi":
        jobs = []
        for d in sorted((rundir / "code_sweep").glob("code*"),
                        key=lambda p: int(p.name[4:])):
            dd = tmp / "spice" / d.name
            dd.mkdir(parents=True)
            copy_rewritten(d / "code.cir", dd / "code.cir")
            jobs.append((dd, "code.cir",
                         spice_stop_s((d / "code.cir").read_text())))
        tb = rundir / "equivalence" / "tb_phase_equiv.sv"
        model = rundir / "pi_therm_rnm.sv"
        shutil.copy(model, tmp / model.name)
        copy_rewritten(tb, tmp / tb.name)
        return jobs, (tmp, [model.name, tb.name], tb.read_text())
    raise ValueError(kind)


def race_once(spice_jobs, model_job):
    t_sp, sp_cores, problems = 0.0, 0.0, []
    for cwd, deck, _stop in spice_jobs:
        dt, cores, p = run([NGSPICE, "-b", deck], cwd)
        t_sp += dt
        sp_cores = max(sp_cores, cores)
        if p.returncode != 0:
            problems.append("ngspice exit %d on %s" % (p.returncode, deck))
        wrote = [f for f in Path(cwd).iterdir()
                 if f.suffix == ".txt" and f.stat().st_size > 0]
        if not wrote:
            problems.append("ngspice wrote no result for %s" % deck)
    cwd, files, _tb = model_job
    t_m, m_cores, p = run([XEZIM] + files, cwd)
    if p.returncode != 0 or "Simulation finished" not in p.stdout:
        problems.append("xezim did not finish (exit %d)" % p.returncode)
    problems += core_problems(sp_cores, m_cores)
    m_stop = model_stop_s(p.stdout, *[(Path(cwd) / f).read_text()
                                      for f in files])
    xz = re.search(r"^git (\S+)", p.stdout, re.M)
    return (t_sp, t_m, m_stop, (xz.group(1) if xz else None), problems,
            sp_cores, m_cores)


def not_timed(label, why, spice_runs=1):
    return {"label": label, "spice_runs": spice_runs,
            "spice_seconds": None, "model_seconds": None,
            "spice_samples": [], "model_samples": [],
            "spice_cores": [], "model_cores": [],
            "spice_simulated_s": None, "model_simulated_s": None,
            "xezim_build": None, "speedup": None, "verdict": None,
            "problems": [why]}


def stale(name):
    return ("the run directory's %s differs from the published one (re-run "
            "since this case was curated), so timing it would describe a "
            "model not shown here" % name)


def result_row(label, spice_runs, samples, sp_stop):
    problems = sorted({p for s in samples for p in s[4]})
    sp, mo = [s[0] for s in samples], [s[1] for s in samples]
    t_sp, t_m = statistics.median(sp), statistics.median(mo)
    return {
        "label": label,
        "spice_runs": spice_runs,
        "spice_seconds": t_sp,
        "model_seconds": t_m,
        "spice_samples": sp,
        "model_samples": mo,
        "spice_cores": [s[5] for s in samples],
        "model_cores": [s[6] for s in samples],
        "spice_simulated_s": sp_stop,
        "model_simulated_s": samples[-1][2],
        "xezim_build": samples[-1][3],
        "speedup": (t_sp / t_m) if t_m and not problems else None,
        "verdict": verdict_of(sp, mo) if not problems else None,
        "problems": problems,
    }


def race(pair, rundir, outdir):
    with tempfile.TemporaryDirectory(prefix="sim_race_") as tmp:
        tmp = Path(tmp)
        spice_jobs, model_job = prepare(pair, rundir, tmp)
        # THE MODEL RACED MUST BE THE MODEL PUBLISHED. A run directory can
        # be re-run after its case was curated (the PLL's was, a week
        # later), and a time measured on that newer model would sit beside
        # files it says nothing about. In a full refresh the two are always
        # the same file; after --only on another case they may not be.
        cwd, files, _tb = model_job
        shown = outdir / files[0]
        if shown.is_file() and shown.read_bytes() != (cwd / files[0]).read_bytes():
            return not_timed(pair["label"], stale(files[0]), len(spice_jobs))
        for jcwd, _deck, _stop in spice_jobs:
            limit_threads(jcwd)
        samples = []
        while True:
            r = race_once(spice_jobs, model_job)
            samples.append(r)
            if r[4]:
                break
            if len(samples) >= 3 or max(r[0], r[1]) >= REPEAT_BELOW_S:
                break
    stops = [j[2] for j in spice_jobs]
    sp_stop = sum(stops) if all(s is not None for s in stops) else None
    return result_row(pair["label"], len(spice_jobs), samples, sp_stop)


def race_system(cfg, rundir, outdir):
    """The whole loop, both halves run again from scratch copies of the
    testbenches the co-simulation saved. Each run must lock and must log as
    many boundary samples as the saved run (within 1%), so a half that
    stopped early cannot pass for a quick one."""
    label, base = cfg["label"], rundir / cfg["dir"]
    halves = {h: base / h for h in ("golden", "model")}
    models = [rundir / m for m in cfg["models"]]
    # Under --nets udn or ee (ee is spice2rnm's default since its #153, so
    # pll_cosim too) the models' nets come from s2r_nets_pkg, which xezim
    # must compile before them. The run says which form it is: the package
    # sits beside netlist_top.sv only then. Without it the model half exits 1.
    pkg = models[0].parent / "s2r_nets_pkg.sv"
    if pkg.is_file() and pkg not in models:
        models.insert(0, pkg)
    need = [BRIDGE, NGLIB] + models
    for d in halves.values():
        need += [d / cfg["tb"], d / "boundary.log"]
    missing = [p for p in need if not p.exists()]
    if missing:
        return not_timed(label, "missing " + ", ".join(map(str, missing)))
    for m in models:
        shown = outdir / m.name
        if not shown.is_file() or shown.read_bytes() != m.read_bytes():
            return not_timed(label, stale(m.name))
    # The RTL sits beside the deck, and the transistor half names the deck.
    m = re.search(r'd = \{"([^"]+)/", d\}',
                  (halves["golden"] / cfg["tb"]).read_text())
    deckdir = Path(m.group(1)) if m else None
    if not m or not all((deckdir / f).is_file() for f in cfg["rtl"]):
        return not_timed(label, "could not find the deck and its RTL")
    rtl = [str(deckdir / f) for f in cfg["rtl"]]
    env = dict(os.environ)
    env["LD_LIBRARY_PATH"] = "%s:%s" % (NGLIB, env.get("LD_LIBRARY_PATH", ""))
    with tempfile.TemporaryDirectory(prefix="sim_race_") as tmp:
        dirs, saved = {}, {}
        for h, src in halves.items():
            d = dirs[h] = Path(tmp) / h
            d.mkdir()
            (d / cfg["tb"]).write_text(
                (src / cfg["tb"]).read_text().replace(str(src), str(d)))
            with (src / "boundary.log").open() as fh:
                saved[h] = sum(1 for _ in fh)
        limit_threads(dirs["golden"])
        cmds = {"golden": ([XEZIM, "--dpi-lib", str(BRIDGE)] + rtl
                           + [str(dirs["golden"] / cfg["tb"])], env),
                "model": ([XEZIM] + [str(p) for p in models] + rtl
                          + [str(dirs["model"] / cfg["tb"])], None)}
        texts = {h: [Path(a).read_text() for a in c if a.endswith(".sv")]
                 for h, (c, _env) in cmds.items()}
        samples = []
        for _ in range(SYSTEM_RUNS):
            got, problems = {}, []
            for h in ("golden", "model"):
                d = dirs[h]
                for f in ("boundary.log", "golden_analog.raw"):
                    (d / f).unlink(missing_ok=True)
                dt, cores, p = run(cmds[h][0], d, cmds[h][1])
                got[h] = (dt, cores, model_stop_s(p.stdout, *texts[h]),
                          p.stdout)
                side = "SPICE half" if h == "golden" else "model half"
                if p.returncode != 0 or "AMS-FAIL" in p.stdout:
                    problems.append("%s failed (exit %d)"
                                    % (side, p.returncode))
                elif not re.search(r"(?m)^" + re.escape(cfg["pass"]),
                                   p.stdout):
                    problems.append("%s did not report %s"
                                    % (side, cfg["pass"]))
                n = 0
                if (d / "boundary.log").is_file():
                    with (d / "boundary.log").open() as fh:
                        n = sum(1 for _ in fh)
                if abs(n - saved[h]) > 0.01 * saved[h]:
                    problems.append("%s logged %d samples, the saved run %d"
                                    % (side, n, saved[h]))
            g, mo = got["golden"], got["model"]
            problems += core_problems(g[1], mo[1])
            xz = re.search(r"^git (\S+)", mo[3], re.M)
            samples.append((g[0], mo[0], mo[2], xz.group(1) if xz else None,
                            problems, g[1], mo[1]))
            sp_stop = g[2]
            if problems:
                break
    return result_row(label, 1, samples, sp_stop)


# ------------------------------------------------------------------ report
def same_window(r):
    a, b = r["spice_simulated_s"], r["model_simulated_s"]
    return a and b and abs(a - b) <= 0.01 * max(a, b)


def cores_line(rows):
    sp = [c for r in rows for c in r["spice_cores"]]
    mo = [c for r in rows for c in r["model_cores"]]
    if not sp or not mo:
        return "Cores used: nothing was timed."
    return ("Most cores used in any run (CPU time over wall time): SPICE "
            "%.2f, model %.2f." % (max(sp), max(mo)))


def write_report(case, cfg, rows, recorded, outdir, rundir):
    now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%MZ")
    cpu = "unknown CPU"
    try:                                    # Linux
        cpu = re.search(r"model name\s*:\s*(.+)",
                        Path("/proc/cpuinfo").read_text()).group(1).strip()
    except Exception:
        try:                                # macOS
            cpu = subprocess.run(["sysctl", "-n", "machdep.cpu.brand_string"],
                                 capture_output=True, text=True,
                                 check=True).stdout.strip() or cpu
        except Exception:
            pass
    ng = subprocess.run([NGSPICE, "-v"], capture_output=True, text=True).stdout
    ngv = (re.search(r"(ngspice-\S+)", ng) or [None, "ngspice"])[1]
    finished = "not recorded: no result.json at its top"
    for f in ("result.json", "verdict.txt"):
        if (rundir / f).exists():
            finished = datetime.fromtimestamp(
                (rundir / f).stat().st_mtime, timezone.utc
            ).strftime("%Y-%m-%dT%H:%MZ")
            break
    L = ["SPICE against the model, on the same job: %s" % case, ""]
    L += ["Each row is one race. Both sides get the same input and produce the",
          "same output signal. Only the thing doing the computing differs:",
          "ngspice solving the transistor circuit, or xezim running the",
          "generated model. Each side gets one CPU core: ngspice is limited to",
          "%d thread, and the model uses one core as it is."
          % NGSPICE_THREADS, ""]
    w = max([len(r["label"]) for r in rows] + [len("what")])
    L.append("  %-*s  %-14s  %-14s  %-22s  %s"
             % (w, "what", "SPICE", "model", "simulated time", "model is"))
    for r in rows:
        if r["problems"]:
            verdict = "NOT TIMED: " + "; ".join(r["problems"])
        elif r["verdict"] == "close":
            verdict = "too close to call (%.3gx)" % r["speedup"]
        elif r["verdict"] == "faster":
            verdict = "%.3gx faster" % r["speedup"]
        else:
            verdict = "%.3gx SLOWER" % (1.0 / r["speedup"])
        if r["problems"]:
            sim = "-"
        elif same_window(r):
            sim = "%s each" % fmt_t(r["model_simulated_s"])
        else:
            sim = "%s / %s" % (fmt_t(r["spice_simulated_s"]),
                               fmt_t(r["model_simulated_s"]))
        L.append("  %-*s  %-14s  %-14s  %-22s  %s"
                 % (w, r["label"], fmt_s(r["spice_seconds"]),
                    fmt_s(r["model_seconds"]), sim, verdict))
    L.append("")
    notes = []
    for r in rows:
        if len(r["spice_samples"]) > 1:
            notes.append(
                "%s: over %d runs SPICE took %s to %s and the model %s to %s; "
                "the table shows the median of each."
                % (r["label"], len(r["spice_samples"]),
                   fmt_s(min(r["spice_samples"])),
                   fmt_s(max(r["spice_samples"])),
                   fmt_s(min(r["model_samples"])),
                   fmt_s(max(r["model_samples"]))))
        elif r["spice_samples"]:
            notes.append("%s: one run only, because a side took over %g s; "
                         "expect it to vary between refreshes."
                         % (r["label"], REPEAT_BELOW_S))
        if cfg.get("slow_why") and r["verdict"] == "SLOWER":
            notes.append("%s: the model is the SLOWER side here, for %s."
                         % (r["label"], cfg["slow_why"]))
        if r["spice_runs"] > 1:
            notes.append(
                "%s: SPICE is %d runs, one per code, timed together; the "
                "model is one run that steps through the same codes. Both "
                "measure the same delays, but the model's bench settles each "
                "code in less simulated time, so this is a ratio per JOB, not "
                "per simulated nanosecond." % (r["label"], r["spice_runs"]))
        elif r["spice_simulated_s"] and not same_window(r):
            notes.append("%s: the two sides simulated different lengths of "
                         "time (shown as SPICE / model), so the ratio is per "
                         "job." % r["label"])
    if any(r["verdict"] == "close" for r in rows):
        notes.append(
            "too close to call: the two medians are within %.0f%%, or the two "
            "sides' times overlap, so neither side is shown to be faster. The "
            "ratio in brackets is SPICE time over model time." % (100 * CLOSE))
    if cfg.get("system"):
        notes.append(
            "%s: both halves run the design's own testbench and RTL, one with "
            "the transistors in ngspice and one with the generated models. "
            "Each half writes its own log files as part of the job. Every "
            "timed run locked, and logged as many boundary samples as the "
            "saved run, within 1%%." % cfg["system"]["label"]
            if not rows[-1]["problems"] else
            "%s: not timed, see the table." % cfg["system"]["label"])
    if recorded:
        notes.append(
            "%s: result.json also holds the times spice2rnm recorded during "
            "the original run, %s for SPICE and %s for the model. That was "
            "one run with no limit on ngspice's threads, so those two times "
            "are not this race and their ratio should not be quoted."
            % (cfg["system"]["label"], fmt_s(recorded["golden_seconds"]),
               fmt_s(recorded["model_seconds"])))
    for name, why in (cfg.get("not_raced") or {}).items():
        notes.append("%s: not raced, %s." % (name, why))
    if notes:
        L += ["Notes:"] + ["  - " + n for n in notes] + [""]
    L += ["How it was measured: wall clock on this machine, start to finish",
          "as a user would run each side (start the program, read the input,",
          "simulate, write the result), the two sides taking turns. Median",
          "of 3 runs when both finish in under %g s, otherwise one run%s."
          % (REPEAT_BELOW_S, " (the\nwhole PLL is always 3 runs)"
             if cfg.get("system") else ""),
          "Both read the pair the equivalence",
          "check left in the run directory, from a scratch copy.", "",
          "ngspice threads: %d, set in a .spiceinit beside each deck."
          % NGSPICE_THREADS,
          cores_line(rows),
          "Measured %s on %s (%d hardware threads)."
          % (now, cpu, os.cpu_count() or 0),
          "Run directory %s (finished %s)." % (rundir, finished),
          "Simulators: %s; xezim built as %s (its checkout is at %s)."
          % (ngv,
             next((r["xezim_build"] for r in rows if r["xezim_build"]), "?"),
             git_rev(Path(XEZIM).parent.parent.parent)),
          "The model raced is the one in that run directory; STAMP says",
          "which spice2rnm revision made the run."]
    text = "\n".join(L).replace(str(HOME), "~") + "\n"
    outdir.mkdir(parents=True, exist_ok=True)
    (outdir / "timing.txt").write_text(text)
    js = {"case": case, "measured_utc": now, "cpu": cpu,
          "hardware_threads": os.cpu_count(),
          "ngspice_threads": NGSPICE_THREADS, "ngspice": ngv,
          "run_dir": str(rundir).replace(str(HOME), "~"),
          "run_finished_utc": finished, "races": rows,
          "recorded_in_result_json": recorded,
          "not_raced": cfg.get("not_raced") or {}}
    (outdir / "timing.json").write_text(json.dumps(js, indent=2) + "\n")
    return text


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("case", choices=sorted(set(CASES) | set(NOT_RACED_CASES)))
    ap.add_argument("--runs", default=str(HOME / "s2r_runs"))
    ap.add_argument("--out", required=True, help="directory for timing.txt")
    a = ap.parse_args()
    out = Path(a.out)
    if a.case in NOT_RACED_CASES:
        out.mkdir(parents=True, exist_ok=True)
        text = ("SPICE against the model: %s\n\n%s\n"
                % (a.case, NOT_RACED_CASES[a.case]))
        (out / "timing.txt").write_text(text)
        (out / "timing.json").unlink(missing_ok=True)
        print(text, end="")
        return 0
    cfg = CASES[a.case]
    rundir = Path(a.runs) / cfg["run"]
    if not rundir.is_dir():
        print("sim_race: no run directory %s; nothing timed" % rundir)
        return 0
    rows = []
    for pair in cfg["pairs"]:
        print("  racing %s ..." % pair["label"], flush=True)
        rows.append(race(pair, rundir, out))
    recorded = None
    if cfg.get("system"):
        print("  racing %s ..." % cfg["system"]["label"], flush=True)
        rows.append(race_system(cfg["system"], rundir, out))
        # The run's own record, quoted beside the race but never as one.
        # The PUBLISHED copy where there is one, for the reason race()
        # checks the model: the run directory may have moved on since.
        rj = out / "result.json"
        if not rj.is_file():
            rj = rundir / "result.json"
        r = json.loads(rj.read_text())["result"]
        c = r.get("cosim_system_equivalence") or {}
        if c.get("model_seconds") and c.get("golden_seconds"):
            recorded = {"model_seconds": c["model_seconds"],
                        "golden_seconds": c["golden_seconds"]}
    print(write_report(a.case, cfg, rows, recorded, out, rundir), end="")
    return 1 if any(r["problems"] for r in rows) else 0


if __name__ == "__main__":
    sys.exit(main())
