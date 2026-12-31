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

SETUP IS NOT SIMULATION: COMPILE FIRST, THEN TIME THE RUN. That is how a
simulator is timed in a commercial flow, and on a short job the fixed cost
of getting started is much of the time: on the loop filter's own check
stimulus (3.6 us simulated) xezim spent 13 ms of its 22 ms starting,
compiling and elaborating, and ngspice 5 of its 8 ms reading and setting up
the deck. A ratio of the totals is then a ratio of start-up costs. So every
run is paired with a SETUP run of each side, the same job stopped before
any meaningful simulated time (see setup_deck and stop_at_time0), and

    simulation = total - setup        (each side, each run)

The headline ratio, and the verdict, are SPICE simulation over model
simulation, for every race. Setup and the totals are recorded beside it, in
their own columns and in timing.json, and nothing is hidden.

A RACE HAS TO BE LONG ENOUGH TO MEAN SOMETHING. The pairs race on the
stimulus their equivalence check used, except where that is too short to
time: the PLL's loop filter (one constant current step, about 8 ms of
SPICE), the PLL's inverters (10-15 ns) and dcc2 (8 ns, four cycles). The
PLL's blocks race on what the demo itself put through them instead, the
signal the transistor PLL recorded at that block over the whole
co-simulated lock (demo 4b, which runs no transistor PLL, on demo 4a's
recording: the same circuits). dcc2's demo runs no larger system, so it
races on its check's own clock made longer, with the duty swept across the
spec's input range and the edges jittered (check_clock). race_stim.py says
how each is read or built, and sampled. Each row of timing.json says which
stimulus it used and why, and for a waveform pair on such a stimulus, how
closely the model's output edges matched SPICE's on it (accuracy).
--stimulus own races the old short stimulus, kept for comparison.

Each run also records the instructions each side retired (macOS, from
/usr/bin/time -l), split into setup and simulation the same way.

ONE CORE EACH. ngspice is limited to one thread. Its installed default here
is 8, and on a circuit of two transistors the threads spend their time
waiting for each other: SPICE came out several times slower than it is, and
the model got the credit. The model side runs on one core as it is. The
cores each side really used (CPU time over wall time) are measured on every
run, and a race where either side used more than one is not timed.

    python3 harness/sim_race.py CASE [--runs ~/s2r_runs] --out DIR
                                [--stimulus recorded|own] [--no-system]
    python3 harness/sim_race.py direct --run-dir RUN --out DIR

`direct` races any single-block run (run_demo.sh --race): the waveform pair
its equivalence check left in RUN/equivalence, on that check's own stimulus.

writes DIR/timing.txt (for a reader) and DIR/timing.json (for a tool).
"""
import argparse
import json
import os
import re
import resource
import shutil
import statistics
import struct
import subprocess
import sys
import tempfile
import textwrap
import time
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import race_stim  # noqa: E402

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
# Simulation time is a difference of two wall times, so on a tiny job noise
# can make it zero or negative. It is floored here, and the row says so.
SIM_FLOOR_S = 1e-4
# --stimulus, for timing.json.
STIMULUS_MODE = ["recorded"]
CAPTION = (
    "The ratio is SIMULATION time only (SPICE sim over model sim). Setup is "
    "excluded from it and shown in its own columns: SPICE setup is the same "
    "deck stopped after one output step (start ngspice, read the deck, set "
    "up, operating point); model compile is the same xezim command stopped "
    "at time 0 (start xezim, parse, elaborate, time-0 initialisation). "
    "sim = total - setup, per run; each column is the median over the runs.")


# ------------------------------------------------------------------ the pairs
def waveform(label, eqdir, stim=None):
    """The waveform route: spice_tran/transient.cir against the model run by
    tb_equiv.sv. The model's file is read from the command the check itself
    recorded in xezim.log, so the race runs exactly what was compared."""
    return {"kind": "waveform", "label": label, "dir": eqdir, "stim": stim}


def rc(label, blockdir, stim=None):
    """The RC route: rc_tran.cir against tb_rc.sv driving <block>.sv."""
    return {"kind": "rc", "label": label, "dir": blockdir, "stim": stim}


# RECORDED STIMULI, for the pairs whose equivalence stimulus is too short to
# race (see race_stim.py). Each is a signal the transistor PLL recorded AT
# THAT BLOCK during the demo's own whole-PLL co-simulation, over the whole
# run: the job the block really does in the demo, not one made longer to
# suit the race. `run` names another run directory when the case has no
# recording of its own.
GOLDEN_RAW = "cosim/golden/golden_analog.raw"


def recorded_current(inst, run=None, why=""):
    return {"kind": "current", "raw": GOLDEN_RAW, "inst": inst, "run": run,
            "why": why or (
                "the filter's job in the PLL: the charge pump's output "
                "current into it over the whole co-simulated lock, one "
                "up or down pulse per 100 ns reference cycle, as the "
                "transistor PLL recorded it")}


def recorded_voltage(vec, run=None, why=""):
    return {"kind": "voltage", "raw": GOLDEN_RAW, "vec": vec, "run": run,
            "why": why or (
                "what this inverter sees in the PLL: its input node inside "
                "the ring oscillator (%s) over the whole co-simulated lock, "
                "about 1,150 oscillator cycles, as the transistor PLL "
                "recorded it" % vec)}


def check_clock(cycles, duty, jitter_s, why, seed=1):
    """A LONGER RUN OF THE CHECK'S OWN CLOCK, for a clock-path block whose
    demo runs no larger system to record from. The period, edge time and
    swing are measured from the clock the equivalence check drove
    (race_stim.clock_shape, from the deck's PWL), so the block sees the
    edges it was checked on; what changes is the length (`cycles`), the
    duty, swept slowly across `duty` = (lo, hi) and back, and each edge's
    timing, moved by `jitter_s` rms (seeded: the same events every run).
    Both sides get the same events: every corner, and a step on each ramp
    each time it moves 1% of the swing (race_stim.clock_events says why
    not the corners alone), with SPICE's step set by spice2rnm's own rule
    from them, as for a recorded voltage."""
    return {"kind": "clock", "cycles": cycles, "duty": duty,
            "jitter_s": jitter_s, "seed": seed, "run": None, "raw": None,
            "why": why}


NOCOSIM_INV_WHY = (
    "what this inverter sees in the PLL: its input node inside the ring "
    "oscillator (%s) over the whole lock, about 1,150 oscillator cycles. "
    "Demo 4b runs no transistor PLL; the inverter is the same transistor "
    "circuit as demo 4a's (the same PLL netlist and block deck), so this "
    "is demo 4a's recording (the transistor half of its co-simulation). "
    "The model is demo 4b's own, characterised on a 0-3.3 V input; the "
    "recorded node swings from about 0.12 V to 3.36 V")


PLL_PAIRS_RECORDED = [
    waveform("inverter inv1", "inv1/equivalence",
             recorded_voltage("v(xvco.outm1)")),
    waveform("inverter inv2", "inv2/equivalence",
             recorded_voltage("v(xvco.outm2)")),
    rc("loop filter lpfilt", "lpfilt", recorded_current("xlf"))]


CASES = {
    "lpf2": {"run": "lpf2",
             "pairs": [waveform("RC low-pass filter (rc_lpf2)", "equivalence")]},
    "dcc2": {"run": "dcc2",
             # The check drives 4 cycles (8 ns): 3-5 ms of model
             # simulation, at the timing floor. Demo 2 runs no larger
             # system, so there is nothing recorded to race on; the race
             # runs the check's own clock for longer instead, doing what
             # the spec says this block is for.
             "pairs": [waveform("duty-cycle corrector (dcc)", "equivalence",
                                check_clock(1000, (0.35, 0.65), 2e-12, why=(
                 "the DCC's job (specs/dcc_spec.md): a clock arriving with "
                 "its duty degraded upstream, anywhere in the stated 35-65% "
                 "input range, behind a PLL whose edges jitter. So the "
                 "check's own clock (its period, edges and rail-to-rail "
                 "swing) over 1,000 cycles, its duty swept slowly from 35% "
                 "to 65% and back, each edge jittered 2 ps rms; the spec's "
                 "verification notes ask for clocks at several input "
                 "duties across that range, with the output duty "
                 "measured")))],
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
        "pairs": PLL_PAIRS_RECORDED,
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
        "pairs": PLL_PAIRS_RECORDED,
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
        # Demo 4b runs no transistor PLL, so nothing of its own is
        # recorded. Its inverters are the same transistor circuit as demo
        # 4a's (the same PLL netlist, the same per-block deck), so they
        # race on demo 4a's recording of their input nodes, as its filter
        # (the same circuit and the same generated model) does. Their
        # models are not demo 4a's: demo 4b characterises them without the
        # PLL's waveforms, on a 0-3.3 V input, and the ring's nodes swing
        # from about 0.12 V to 3.36 V, so the race is also a test of the
        # model on what it will really see. (The check's own stimulus, 10-15 ns since
        # spice2rnm #167, is too short to time: 3-5 ms of model simulation.)
        "pairs": [waveform("inverter inv1", "inv1/equivalence",
                           recorded_voltage("v(xvco.outm1)", run="demo4_pll",
                                            why=NOCOSIM_INV_WHY % "v(xvco.outm1)")),
                  waveform("inverter inv2", "inv2/equivalence",
                           recorded_voltage("v(xvco.outm2)", run="demo4_pll",
                                            why=NOCOSIM_INV_WHY % "v(xvco.outm2)")),
                  rc("loop filter lpfilt", "lpfilt", recorded_current(
                      "xlf", run="demo4_pll", why=(
                          "the filter's job in the PLL: the charge pump's "
                          "output current into it over the whole lock. "
                          "Demo 4b runs no transistor PLL; its filter is "
                          "the same circuit and the same generated model "
                          "as demo 4a's, so this is demo 4a's recording "
                          "(the transistor half of its co-simulation)")))],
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


SETUP_PREFIX = "setup_"


def setup_deck(deck_text):
    """The SPICE half of a setup run: the same deck with its transient cut to
    ONE output step (stop = tstep), so ngspice still starts, reads and parses
    the deck, builds the circuit, takes its operating point (or the uic
    initial solution) and writes a result, but simulates no meaningful
    stretch of time. tstep is the smallest stop that is the deck's own
    number and that every ngspice accepts. A tstart (or tmax) is dropped:
    stopping before tstart would be an error, and tmax cannot bound a step
    that is already at most tstep. Its wrdata files get a setup_ prefix so
    the setup run never overwrites the real result. Returns (text, stop_s),
    or (None, None) when there is no tran line to cut."""
    m = re.search(r"(?im)^([ \t]*\.?tran)[ \t]+(\S+)[ \t]+\S+(.*)$", deck_text)
    if not m:
        return None, None
    uic = " uic" if re.search(r"(?i)\buic\b", m.group(3)) else ""
    text = (deck_text[:m.start()] + "%s %s %s%s" % (m.group(1), m.group(2),
                                                    m.group(2), uic)
            + deck_text[m.end():])
    text = re.sub(r"(?m)^(\s*wrdata\s+)(\S+)", r"\g<1>%s\2" % SETUP_PREFIX,
                  text)
    try:
        return text, float(m.group(2))
    except ValueError:
        return text, None


def stop_at_time0(tb_text):
    """The model half of a setup run: the same testbench with one line added,
    `initial #0 $finish;`, in its last module. xezim then starts, parses and
    elaborates exactly the files the race compiles, runs the time-0 part of
    every process (the model's initial state, the bench's $fopen and
    $readmemh: the counterpart of SPICE's operating point) and stops at
    time 0, before any simulated time. The #0 puts the $finish after the
    other time-0 initial blocks have run up to their first delay.

    Not the other two ways in: xezim's --max-time is tracked in whole
    nanoseconds (1 ns is a tenth of the inverter races' 10 ns job), and
    --compile stops before the simulator is built and time 0 is evaluated,
    which on lpfilt leaves about 5 ms of start-up inside 'simulation'. The
    one extra process this adds to compile is a single statement."""
    i = tb_text.rindex("endmodule")
    return tb_text[:i] + "  initial #0 $finish;\n" + tb_text[i:]


def setup_name(name):
    return Path(name).stem + "_t0" + Path(name).suffix


def data_rows(stdout):
    """ngspice -b prints 'No. of Data Rows : N' after each analysis."""
    return [int(n) for n in re.findall(r"No\. of Data Rows\s*:\s*(\d+)",
                                       stdout)]


def xezim_phases(stdout):
    """xezim --profile's own split: [PHASE] compilation / simulation / total,
    in ms, plus its simulation loop line."""
    scale = {"ms": 1.0, "s": 1e3, "us": 1e-3, "µs": 1e-3}
    ph = {k: float(v) * scale[u] for k, v, u in re.findall(
        r"\[PHASE\]\s+(\w+):\s*([\d.]+)\s*(ms|s|us|µs)\b", stdout)}
    loop = re.search(r"\[PROF\] (simulation_loop=.*)", stdout)
    return {"phase_ms": ph, "simulation_loop": loop.group(1) if loop else None}


class Portable:
    """Makes a command or a banner safe to publish: the scratch directory,
    the run directory and the tools' install paths become names, and any
    home directory left becomes ~."""
    def __init__(self, **paths):
        self.subs = sorted(((str(v), "$" + k.upper()) for k, v in paths.items()
                            if v), key=lambda kv: -len(kv[0]))

    def __call__(self, s):
        if isinstance(s, (list, tuple)):
            return [self(x) for x in s]
        for a, b in self.subs:
            s = s.replace(a, b)
        s = s.replace(str(HOME), "~")
        return re.sub(r"(?<![\w.~/-])/(Users|home)/[^/\s]+", "~", s)


def portable_base(**more):
    paths = dict(xezim=XEZIM, ngspice=NGSPICE, bridge=BRIDGE, nglib=NGLIB)
    paths.update(more)
    return Portable(**paths)


def cosim_libs(rundir):
    """The DPI bridge and shared libngspice for the whole-loop race.

    BRIDGE / NGLIB, when set, win. Otherwise the ones the demo itself ran
    with, read from the run's manifest.json (the spice2rnm command line,
    --ams-bridge and --ngspice-lib), so the race runs the co-simulation the
    demo ran: a demo given BRIDGE=... (the binary bundle's bridge, or one
    built elsewhere) used to leave the race looking in $COSIM and the whole
    PLL NOT TIMED. The $COSIM / $HOME defaults are the last resort. Returns
    (bridge, nglib, where each came from)."""
    found = {}
    try:
        argv = json.loads((rundir / "manifest.json").read_text()).get("argv", [])
        for flag, key in (("--ams-bridge", "bridge"), ("--ngspice-lib", "nglib")):
            if flag in argv[:-1]:
                # The manifest writes paths under $HOME as ~ (it is published).
                found[key] = Path(argv[argv.index(flag) + 1]).expanduser()
    except (OSError, ValueError, AttributeError):
        pass
    out, why = {}, {}
    for key, env, dflt in (("bridge", "BRIDGE", BRIDGE), ("nglib", "NGLIB", NGLIB)):
        if os.environ.get(env):
            out[key], why[key] = Path(os.environ[env]), "$%s" % env
        elif key in found:
            out[key], why[key] = found[key], "the run's manifest.json"
        else:
            out[key], why[key] = dflt, "default"
    return out["bridge"], out["nglib"], why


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


# INSTRUCTIONS AS WELL AS WALL TIME, where the system can count them: on
# macOS /usr/bin/time -l reports the instructions the process retired, as
# harness/race_w.py already uses. Wall time on a shared machine moves with
# the load; the instruction count barely does, so it is the steadier of the
# two figures. Both are recorded; the headline ratio stays wall time.
TIME_L = sys.platform == "darwin" and os.access("/usr/bin/time", os.X_OK)


def run(cmd, cwd, env=None):
    """Returns (wall seconds, cores used, the finished process). The
    process carries .instructions: retired, from /usr/bin/time -l, or
    None where that is not available."""
    pre = ["/usr/bin/time", "-l"] if TIME_L else []
    c0 = resource.getrusage(resource.RUSAGE_CHILDREN)
    t0 = time.perf_counter()
    p = subprocess.run(pre + cmd, cwd=cwd, capture_output=True, text=True,
                       timeout=TIMEOUT_S, env=env)
    dt = time.perf_counter() - t0
    c1 = resource.getrusage(resource.RUSAGE_CHILDREN)
    cpu = (c1.ru_utime - c0.ru_utime) + (c1.ru_stime - c0.ru_stime)
    m = re.search(r"(\d+)\s+instructions retired", p.stderr or "")
    p.instructions = int(m.group(1)) if m else None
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


def fmt_i(n):
    """An instruction count, in M or G."""
    if n is None:
        return "-"
    return "%.3g G" % (n / 1e9) if n >= 1e9 else "%.3g M" % (n / 1e6)


def fmt_t(s):
    if s is None:
        return "?"
    for unit, k in (("s", 1), ("ms", 1e-3), ("us", 1e-6), ("ns", 1e-9),
                    ("ps", 1e-12)):
        if s >= k:
            return "%.4g %s" % (s / k, unit)
    return "%.3g s" % s


def tool_out(cmd, timeout=30):
    """stdout of a short informational command (a version banner, a git
    revision), or "" if it fails or hangs: the report never waits on one."""
    try:
        return subprocess.run(cmd, capture_output=True, text=True,
                              timeout=timeout).stdout
    except Exception:
        return ""


def git_rev(path):
    return tool_out(["git", "-C", str(path), "rev-parse", "--short",
                     "HEAD"]).strip() or "unknown"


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
        # model half does not compile. An RC network in the shared-package
        # form also imports s2r_ee_pkg and s2r_rc_pkg, written beside the
        # nets package and compiled right after it, in this order.
        names = [model.name, "tb_rc.sv"]
        for pkg in (blk / "s2r_nets_pkg.sv", rundir / "s2r_nets_pkg.sv"):
            if pkg.is_file():
                at = 0
                for f in [pkg] + [pkg.parent / n for n in
                                  ("s2r_ee_pkg.sv", "s2r_pwl_pkg.sv", "s2r_rc_pkg.sv")]:
                    if f.is_file():
                        shutil.copy(f, tmp / f.name)
                        names.insert(at, f.name)
                        at += 1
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


# The RC bench's stimulus, replayed from data like the waveform benches':
# at each event, log the output, then apply the next current.
RC_REPLAY = """initial begin
    fd = $fopen("%(log)s", "w");
    begin : replay_i
      reg [63:0] I_DT [0:%(last)d];
      reg [63:0] I_A  [0:%(last)d];
      $readmemh("i_dt.hex", I_DT);
      $readmemh("i_a.hex", I_A);
      for (k = 0; k < %(n)d; k = k + 1) begin
        if ($bitstoreal(I_DT[k]) >= 0.0) #($bitstoreal(I_DT[k]));
        $fwrite(fd, "%%0.9e %%0.9e\\n", $realtime * 1.0e-15, %(out)s);
        %(drv)s = $bitstoreal(I_A[k]);
      end
    end
    $fclose(fd);
    $finish;
  end
endmodule
"""


# THE BENCHES spice2rnm WRITES SINCE ITS #163-#167, which the replays above
# predate:
#   - the waveform bench (#167, "cheaper generated benches") no longer reads
#     its delays from in_dt.hex in a loop: equivalence._replay_lines writes
#     them into the bench as `repeat` runs around literal delays, so a new
#     stimulus means new replay lines, not a longer array;
#   - the RC bench (#163, event-driven) logs its output ON CHANGE from an
#     always block, "t v dv", and drives one current step from its initial
#     block.
# Each is rewritten here the way spice2rnm itself would write it for the
# recorded stimulus: the replay lines come from spice2rnm's own
# _replay_lines (the bench's own generator, as used for the published run),
# and the RC bench keeps its on-change log and only replays the current.
NEW_WAVE_REPLAY = "THE STIMULUS REPLAY (spice2rnm equivalence._replay_lines)"
NEW_RC_LOG = re.compile(r"always @\(s2r_v or s2r_dv\)")

RC_REPLAY_ON_CHANGE = """  integer k;
  reg [63:0] I_DT [0:%(last)d];
  reg [63:0] I_A  [0:%(last)d];
  initial begin
    $readmemh("i_dt.hex", I_DT);
    $readmemh("i_a.hex", I_A);
%(open)s    for (k = 0; k < %(n)d; k = k + 1) begin
      if ($bitstoreal(I_DT[k]) >= 0.0) #($bitstoreal(I_DT[k]));
      %(drv)s = $bitstoreal(I_A[k]);
    end
    $fclose(fd);
    fd = 0;
    $finish;
  end
endmodule
"""


def s2r_equivalence():
    """spice2rnm's equivalence module, from the tree S2R names -- or, when
    the demos run the compiled binary (harness/s2r_cmd.sh), from S2R_SRC,
    which the helper exports as S2R_INTERNALS. A binary cannot serve it, so
    without a source tree this raises, and the race that needed it is
    written down as NOT TIMED with this reason rather than run against
    whatever checkout happens to sit at ~/spice2rnm."""
    tree = os.environ.get("S2R_INTERNALS")
    if os.environ.get("S2R_MODE") == "binary" and not tree:
        raise ValueError(
            "this race regenerates the bench with spice2rnm's own "
            "equivalence._replay_lines, which a compiled binary cannot "
            "serve; set S2R_SRC to a source tree of the binary's revision")
    root = str(Path(tree)) if tree else str(S2R)
    if root not in sys.path:
        sys.path.insert(0, root)
    from spice2rnm import equivalence
    return equivalence


def hex_doubles(text):
    return [struct.unpack(">d", bytes.fromhex(h))[0] for h in text.split()]


def rewrite_rc_on_change(tb, drv, n_events):
    """The #163 RC bench, its single current step replaced by the recorded
    events; its on-change logger (the always block) is left as it is."""
    m = re.search(r'(?s)  initial begin\n(    fd = \$fopen\("[^"]+", "w"\);\n'
                  r'    \$fwrite\(fd, [^\n]*\n)(.*?)\n  end\nendmodule\s*$', tb)
    if not m:
        raise ValueError("the on-change RC bench's initial block is not in "
                         "the shape this rewrites")
    return tb[:m.start()] + RC_REPLAY_ON_CHANGE % {
        "last": n_events - 1, "n": n_events, "drv": drv, "open": m.group(1)}


def rewrite_wave_replay(tb, cwd, dts_hex):
    """The #167 waveform bench, its replay regenerated for the recorded
    events by spice2rnm's own _replay_lines (which also writes in_run.hex
    beside it when the runs are too many to write inline)."""
    head = tb.find("  // " + NEW_WAVE_REPLAY)
    m = re.search(r'(?s)  initial begin\n    logfile = \$fopen\("([^"]+)", "w"\);\n'
                  r'(.*?)\n    \$fclose\(logfile\);\n    \$finish;\n  end\n', tb)
    if head < 0 or not m or head > m.start() or re.search(
            r"(?m)^\s*(initial|always)\b", tb[head:m.start()]):
        raise ValueError("the replay bench is not in the shape this rewrites")
    body = m.group(2)
    target = re.search(r"(\w+) = \$bitstoreal\(S2R_IN_V\[s2r_in_k\]\);", body)
    log_line = re.search(r"(\$fwrite\(logfile[^\n]*\);)", body)
    if not target or not log_line:
        raise ValueError("no replayed input or no log line in the replay bench")
    eq = s2r_equivalence()
    mod, ini, plan = eq._replay_lines(cwd, "in", hex_doubles(dts_hex),
                                      target.group(1), log_line.group(1),
                                      ["$fclose(logfile);", "$finish;"])
    new = mod + ["  initial begin",
                 '    logfile = $fopen("%s", "w");' % m.group(1)] + ini + ["  end"]
    return tb[:head] + "\n".join(new) + "\n" + tb[m.end():], plan


SYNTHESIZED = "synthesized"


def stimulus_source(stim, rundir):
    """The recording a stimulus is read from, or None if it is absent.
    A stimulus built here rather than read (a clock) needs none."""
    if stim["kind"] == "clock":
        return SYNTHESIZED
    run = rundir.parent / stim["run"] if stim.get("run") else rundir
    raw = run / stim["raw"]
    return raw if raw.is_file() else None


def apply_recorded(pair, raw, spice_jobs, model_job):
    """Rewrite the scratch copy of a pair to run its race stimulus (a
    recording, or a clock built from the check's) instead of the check's
    own, on BOTH sides: the SPICE deck's source and
    stop time, and the bench's replay. Nothing else in either file changes.
    Returns (spice_jobs, a record of the stimulus for timing.json)."""
    stim = pair["stim"]
    (sp, deck_name, _stop), = spice_jobs
    cwd, files, _tb = model_job
    deck_p, tb_p = Path(sp) / deck_name, cwd / files[-1]
    deck, tb = deck_p.read_text(), tb_p.read_text()
    if not re.match(r"\s*`timescale\s+1\s*fs\s*/", tb):
        raise ValueError("%s is not 1fs/1fs; the replay is in fs" % tb_p.name)
    if stim["kind"] == "current":
        m = re.search(r"(?im)^(\s*I\S*\s+0\s+(\S+)\s+)DC\s+\S+\s*$", deck)
        if not m:
            raise ValueError("no current source into a node in %s" % deck_name)
        t, x, extra = race_stim.injected_current(raw, deck, m.group(2),
                                                 stim["inst"])
        tol = race_stim.tol_of(x)
        segs, t_end = race_stim.charge_segments(t, x, tol)
        deck = (deck[:m.start()] + m.group(1)
                + race_stim.pwl_card(race_stim.step_pwl(segs, t_end))
                + deck[m.end():])
        # Keep the deck's own output step (the model's DT): only the stop
        # moves.
        deck, n = re.subn(r"(?im)^(\s*\.tran\s+\S+\s+)\S+",
                          lambda mm: mm.group(1) + "%.15g"
                          % (t_end * race_stim.QUANTUM_S), deck, count=1)
        events = segs + [(t_end, segs[-1][1])]
        dts, vs = race_stim.replay_hex(events)
        (cwd / "i_dt.hex").write_text(dts)
        (cwd / "i_a.hex").write_text(vs)
        log = re.search(r'\$fopen\("([^"]+)"', tb)
        drv = re.search(r"(?m)^\s*real\s+(\w+)\s*=\s*0\.0\s*;", tb)
        if not log or not drv or n != 1:
            raise ValueError("%s or %s is not in the shape this rewrites"
                             % (deck_name, tb_p.name))
        if NEW_RC_LOG.search(tb):
            tb = rewrite_rc_on_change(tb, drv.group(1), len(events))
        else:
            i0 = tb.index("initial begin")
            out = re.search(r"\$realtime\s*\*\s*1\.0e-15\s*,\s*(\w+)\s*\)", tb)
            if not out:
                raise ValueError("no output logged in %s" % tb_p.name)
            tb = tb[:i0] + RC_REPLAY % {
                "log": log.group(1), "last": len(events) - 1, "n": len(events),
                "drv": drv.group(1), "out": out.group(1)}
        n_events = len(segs)
        spice_src = ("a PWL current source, each step a 0.2 ps ramp "
                     "centred on the bench's instant (its breakpoints make "
                     "ngspice land on every step)")
    else:
        pwl = [i for i, l in enumerate(deck.splitlines()) if "PWL(" in l]
        if stim["kind"] == "clock":
            if len(pwl) != 1:
                raise ValueError("%s has no single PWL clock to measure"
                                 % deck_name)
            shape = race_stim.clock_shape(
                race_stim.pwl_points(deck.splitlines()[pwl[0]]))
            lo, hi = stim["duty"]
            corners = race_stim.clock_corners(
                shape["period_s"], shape["edge_s"], shape["v_lo"],
                shape["v_hi"], race_stim.duty_sweep(stim["cycles"], lo, hi),
                stim["jitter_s"], stim["seed"])
            events = race_stim.clock_events(corners)
            t = [e[0] * race_stim.QUANTUM_S for e in events]
            x = [e[1] for e in events]
            tol = race_stim.tol_of(x)
            extra = {"vector": "the check's clock, %d cycles" % stim["cycles"],
                     "corners": len(corners),
                     "check_clock": shape, "cycles": stim["cycles"],
                     "duty_sweep": [lo, hi], "jitter_rms_s": stim["jitter_s"],
                     "seed": stim["seed"]}
        else:
            t, x, extra = race_stim.node_voltage(raw, stim["vec"])
            tol = race_stim.tol_of(x)
            events = race_stim.level_events(t, x, tol)
        t_end = events[-1][0]
        dts, vs = race_stim.replay_hex(events)
        lines = deck.splitlines(keepends=True)
        if len(pwl) != 1 or (
                pwl[0] + 1 < len(lines) and lines[pwl[0] + 1].startswith("+")):
            raise ValueError("%s is not in the shape this rewrites" % deck_name)
        if NEW_WAVE_REPLAY in tb:
            (cwd / "in_run.hex").unlink(missing_ok=True)
            tb, plan = rewrite_wave_replay(tb, cwd, dts)
            (cwd / "in_replay.json").write_text(json.dumps(plan, indent=1) + "\n")
        else:
            n_old = len((cwd / "in_v.hex").read_text().split())
            new_tb, a = re.subn(r"\[0:%d\]" % (n_old - 1),
                                "[0:%d]" % (len(events) - 1), tb)
            new_tb, b = re.subn(r"\bk < %d\b" % n_old, "k < %d" % len(events),
                                new_tb)
            if a < 2 or b < 1:
                raise ValueError("%s or %s is not in the shape this rewrites"
                                 % (deck_name, tb_p.name))
            tb = new_tb
        (cwd / "in_dt.hex").write_text(dts)
        (cwd / "in_v.hex").write_text(vs)
        # NOT a PWL source at this length. ngspice finds a PWL's current
        # segment by scanning from its first point at every evaluation, so
        # the cost grows with the square of the points: inv1's 149,218
        # took 48.9 s, against 2.07 s for the same events read in order by
        # XSPICE's filesource (outputs within 2.8 mV of each other). The
        # deck's output step (below) already resolves every sample, so the
        # PWL's breakpoints are not needed.
        src = re.match(r"\s*(\S+)\s+(\S+)\s+(\S+)\s+PWL\(", lines[pwl[0]])
        if not src:
            raise ValueError("%s: the PWL source is not V name n+ n- PWL("
                             % deck_name)
        (Path(sp) / race_stim.WAVE_FILE).write_text(
            race_stim.wave_file(events))
        lines[pwl[0]] = race_stim.filesource_card(
            src.group(2), src.group(3), race_stim.WAVE_FILE)
        deck = "".join(lines)
        stop = t_end * race_stim.QUANTUM_S
        tran = re.search(r"(?im)^\s*tran\s+(\S+)\s+\S+", deck)
        if not tran:
            raise ValueError("no tran line in %s" % deck_name)
        # spice2rnm's own rule for this deck: an output step a quarter of
        # the mean spacing of the input's samples.
        tstep = "%.6g" % (stop / (4 * len(events)))
        step_why = ("spice2rnm's rule for this deck, a quarter of the "
                    "events' mean spacing: %s s" % tstep)
        deck, n = re.subn(r"(?im)^(\s*tran)\s+\S+\s+\S+",
                          lambda mm: "%s %s %.15g" % (mm.group(1), tstep, stop),
                          deck, count=1)
        n_events = len(events)
        spice_src = ("XSPICE filesource reading the events in order, "
                     "linear between them like a PWL (a PWL this long costs "
                     "ngspice a scan from its first point at every "
                     "evaluation: 48.9 s against 2.07 s on inv1); step: %s"
                     % step_why)
    deck_p.write_text(deck)
    tb_p.write_text(tb)
    rec = race_stim.summary(t, x, events, tol, extra)
    rec.update({"kind": ("synthesized clock" if stim["kind"] == "clock"
                         else "recorded " + stim["kind"]),
                "events": n_events,
                "source": str(raw), "why": stim["why"],
                "spice_source": spice_src,
                "simulated_s": t_end * race_stim.QUANTUM_S})
    stop = t_end * race_stim.QUANTUM_S
    return [(sp, deck_name, stop)], rec


def outputs(cwd, inputs):
    """What one run left in cwd: every file that is not an input, with its
    size and line count, so a run that wrote less than it should shows."""
    out = {}
    for f in sorted(Path(cwd).iterdir()):
        if f.is_file() and f.name not in inputs:
            data = f.read_bytes()
            out[f.name] = {"bytes": len(data), "lines": len(data.splitlines())}
    return out


def clear_outputs(cwd, inputs):
    """Every run starts from its inputs alone, so what it wrote is counted
    fresh and a file left by an earlier run cannot pass for a result."""
    for f in Path(cwd).iterdir():
        if f.is_file() and f.name not in inputs:
            f.unlink()


def run_spice(jobs, setup):
    """Each ngspice job once, its real deck or (setup) its setup deck.
    Returns (seconds, most cores, per-job records, problems)."""
    t, cores, recs, problems = 0.0, 0.0, [], []
    for j in jobs:
        deck = j["setup_deck"] if setup else j["deck"]
        clear_outputs(j["cwd"], j["inputs"])
        dt, c, p = run([NGSPICE, "-b", deck], j["cwd"])
        t += dt
        cores = max(cores, c)
        out = outputs(j["cwd"], j["inputs"])
        recs.append({"deck": deck, "seconds": dt, "cores": c,
                     "instructions": p.instructions,
                     "exit": p.returncode,
                     "simulated_s": j["setup_stop_s" if setup else "stop_s"],
                     "data_rows": data_rows(p.stdout + p.stderr),
                     "outputs": out})
        what = "the setup run of " if setup else ""
        if p.returncode != 0:
            problems.append("ngspice exit %d on %s%s"
                            % (p.returncode, what, j["deck"]))
        if not any(o["bytes"] for o in out.values()):
            problems.append("ngspice wrote no result for %s%s"
                            % (what, j["deck"]))
    return t, cores, recs, problems


def run_model(job, setup):
    """One xezim run, the real command or (setup) the one stopped at time 0.
    Returns (record, the finished process)."""
    clear_outputs(job["cwd"], job["inputs"])
    dt, c, p = run(job["setup_cmd" if setup else "cmd"], job["cwd"],
                   job.get("env"))
    xz = re.search(r"^git (\S+)", p.stdout, re.M)
    return ({"seconds": dt, "cores": c, "exit": p.returncode,
             "instructions": p.instructions,
             "finished": "Simulation finished" in p.stdout,
             "simulated_s": model_stop_s(p.stdout, *job["texts"]),
             "xezim_build": xz.group(1) if xz else None,
             "outputs": outputs(job["cwd"], job["inputs"])}, p)


def setup_problems(who, rec):
    if rec["exit"] == 0 and rec["simulated_s"] == 0:
        return []
    return ["%s setup run did not stop cleanly at time 0 (exit %d, stopped "
            "at %s)" % (who, rec["exit"], fmt_t(rec["simulated_s"])
                        if rec["simulated_s"] else "?")]


def insn_sum(recs):
    """Instructions over several run records, None if any is unknown."""
    xs = [r.get("instructions") for r in recs]
    return None if not xs or None in xs else sum(xs)


def sample(spice, model, problems):
    """One run of the race, both sides, as a record. spice and model are
    dicts with total_s, setup_s, cores, setup_cores and the run records,
    and optionally instructions and setup_instructions (the same split as
    the times: sim_instructions = instructions - setup_instructions)."""
    flags = []
    for s in (spice, model):
        a, b = s.get("instructions"), s.get("setup_instructions")
        s["sim_instructions"] = a - b if a is not None and b is not None \
            else None
    for who, s in (("SPICE", spice), ("the model", model)):
        sim = s["total_s"] - s["setup_s"]
        if sim < SIM_FLOOR_S:
            flags.append("%s simulation came out at %s (total %s minus setup "
                         "%s), so it is floored at %s"
                         % (who, fmt_s(sim), fmt_s(s["total_s"]),
                            fmt_s(s["setup_s"]), fmt_s(SIM_FLOOR_S)))
            sim = SIM_FLOOR_S
        s["sim_s"] = sim
    return {"spice": spice, "model": model, "problems": problems,
            "flags": flags}


def race_once(spice_jobs, model_job):
    """One run: SPICE's real decks, their setup decks, the model's real run,
    its setup run, in that order."""
    sp_t, sp_c, sp_recs, problems = run_spice(spice_jobs, False)
    su_t, su_c, su_recs, pr = run_spice(spice_jobs, True)
    problems += pr
    m_rec, p = run_model(model_job, False)
    if p.returncode != 0 or not m_rec["finished"]:
        problems.append("xezim did not finish (exit %d)" % p.returncode)
    ms_rec, _ = run_model(model_job, True)
    problems += setup_problems("the model's", ms_rec)
    problems += core_problems(sp_c, m_rec["cores"])
    return sample({"total_s": sp_t, "setup_s": su_t, "cores": sp_c,
                   "setup_cores": su_c, "jobs": sp_recs,
                   "setup_jobs": su_recs,
                   "instructions": insn_sum(sp_recs),
                   "setup_instructions": insn_sum(su_recs)},
                  {"total_s": m_rec["seconds"], "setup_s": ms_rec["seconds"],
                   "cores": m_rec["cores"], "setup_cores": ms_rec["cores"],
                   "run": m_rec, "setup_run": ms_rec,
                   "instructions": m_rec["instructions"],
                   "setup_instructions": ms_rec["instructions"]},
                  problems)


def profile_model(job):
    """One extra, UNTIMED run of the model with --profile, for xezim's own
    split of compilation and simulation: a cross-check of the setup run,
    never a time in the table (profiling adds overhead)."""
    clear_outputs(job["cwd"], job["inputs"])
    cmd = job["cmd"][:1] + ["--profile"] + job["cmd"][1:]
    p = subprocess.run(cmd, cwd=job["cwd"], capture_output=True, text=True,
                       timeout=TIMEOUT_S, env=job.get("env"))
    return dict(xezim_phases(p.stdout + p.stderr), exit=p.returncode)


# The accuracy run's logger: the bench's own log writes the output once per
# input event, and on dcc2's clock the events are on the input's ramps while
# the output switches a few hundred ps later, in the flat after them, so
# that log misses every output edge. This writes it at every change.
ACC_LOG = "acc_out.txt"
ACC_LOGGER = """  // sim_race ACCURACY RUN ONLY (untimed): the output at every change.
  int s2r_acc_fd = 0;
  always @(%(out)s) begin
    if (s2r_acc_fd == 0) s2r_acc_fd = $fopen("%(log)s", "w");
    $fwrite(s2r_acc_fd, "%%.15e %%.12g\\n", $realtime/1.0e15, %(out)s);
  end
"""


def read_columns(path):
    """(t, v): the first and last number of every all-numeric line."""
    t, v = [], []
    with open(path) as fh:
        for line in fh:
            f = line.split()
            if len(f) >= 2:
                try:
                    a, b = float(f[0]), float(f[-1])
                except ValueError:
                    continue
                t.append(a)
                v.append(b)
    return t, v


def accuracy(spice_job, mjob, files):
    """Edge timing of the model against SPICE on the race's own stimulus,
    from one more UNTIMED run of each side: SPICE's real deck, and the
    model with ACC_LOGGER added to its bench. Scored by spice2rnm's own
    equivalence._timing_compare (threshold at SPICE's mid level, edges
    paired by direction, duty error = mean model duty - mean SPICE duty),
    on SPICE's timepoints, the model's output taken as it holds between
    its changes. Also the worst single cycle's duty difference, when both
    sides have the same cycles. None when the output has no edges."""
    import bisect
    deck_text = (spice_job["cwd"] / spice_job["deck"]).read_text()
    wr = re.search(r"(?m)^\s*wrdata\s+(\S+)", deck_text)
    tb_name = files[-1]
    tb = (mjob["cwd"] / tb_name).read_text()
    out = re.search(r"\$fwrite\(logfile,[^;]*,\s*(\w+)\);", tb)
    if not wr or not out:
        return {"note": "no SPICE wrdata or no logged model output to compare"}
    clear_outputs(spice_job["cwd"], spice_job["inputs"])
    subprocess.run([NGSPICE, "-b", spice_job["deck"]], cwd=spice_job["cwd"],
                   capture_output=True, timeout=TIMEOUT_S)
    acc_tb = Path(tb_name).stem + "_acc.sv"
    i = tb.rindex("endmodule")
    (mjob["cwd"] / acc_tb).write_text(
        tb[:i] + ACC_LOGGER % {"out": out.group(1), "log": ACC_LOG} + tb[i:])
    clear_outputs(mjob["cwd"], mjob["inputs"] | {acc_tb})
    subprocess.run([XEZIM] + files[:-1] + [acc_tb], cwd=mjob["cwd"],
                   capture_output=True, timeout=TIMEOUT_S, env=mjob.get("env"))
    ts, vs = read_columns(spice_job["cwd"] / wr.group(1))
    tm, vm = read_columns(mjob["cwd"] / ACC_LOG)
    if not ts or not tm:
        return {"note": "a side wrote no output (SPICE %d rows, model %d)"
                % (len(ts), len(tm))}
    held = []
    for t in ts:
        k = bisect.bisect_right(tm, t) - 1
        held.append(vm[k] if k >= 0 else vm[0])
    eq = s2r_equivalence()
    tc = eq._timing_compare(ts, held, vs)
    if not tc:
        return None
    rec = {k: tc[k] for k in (
        "ref_edges", "model_edges", "edges_compared", "edges_unmatched",
        "ref_duty", "model_duty", "duty_error_pp", "duty_cycles_compared",
        "edge_skew_s", "edge_jitter_s", "edge_worst_s", "edge_mean_rise_s",
        "edge_mean_fall_s", "model_edges_before_window") if k in tc}
    cs = eq.threshold_crossings(ts, vs, tc["threshold_v"])
    cm = [c for c in eq.threshold_crossings(ts, held, tc["threshold_v"])
          if c[0] >= cs[0][0]]
    ds, dm = eq.duty_cycles(cs), eq.duty_cycles(cm)
    if ds and len(ds) == len(dm):
        rec["duty_worst_cycle_pp"] = 100.0 * max(
            abs(a - b) for a, b in zip(ds, dm))
    rec.update({"spice_rows": len(ts), "model_changes": len(tm),
                "method": "spice2rnm equivalence._timing_compare on SPICE's "
                          "timepoints, the model held between its changes; "
                          "one untimed run of each side, the model's bench "
                          "logging its output at every change"})
    return rec


def accuracy_line(a):
    if not a or "ref_edges" not in a:
        return (a or {}).get("note") or "no edges to compare"
    s = ("%d SPICE output edges, %d model (%d paired, %d unmatched); duty "
         "error %+.3f pp (SPICE %.2f%%, model %.2f%%, mean over %d cycles)"
         % (a["ref_edges"], a["model_edges"], a.get("edges_compared", 0),
            a.get("edges_unmatched", 0), a.get("duty_error_pp", float("nan")),
            100 * a.get("ref_duty", float("nan")),
            100 * a.get("model_duty", float("nan")),
            a.get("duty_cycles_compared", 0)))
    if "duty_worst_cycle_pp" in a:
        s += ", worst single cycle %.3f pp" % a["duty_worst_cycle_pp"]
    if "edge_worst_s" in a:
        s += "; edge timing skew %+.1f ps, worst %.1f ps" % (
            1e12 * a.get("edge_skew_s", 0.0), 1e12 * a["edge_worst_s"])
    return s


def not_timed(label, why, spice_runs=1):
    row = {"label": label, "spice_runs": spice_runs,
           "spice_simulated_s": None, "model_simulated_s": None,
           "xezim_build": None, "speedup": None, "speedup_total": None,
           "speedup_instructions": None,
           "verdict": None, "verdict_total": None,
           "flags": [], "problems": [why], "commands": None,
           "xezim_profile": None, "runs": [], "stimulus": None,
           "accuracy": None}
    for side in ("spice", "model"):
        for k in ("seconds", "setup_seconds", "sim_seconds", "instructions",
                  "setup_instructions", "sim_instructions"):
            row["%s_%s" % (side, k)] = None
        for k in ("samples", "setup_samples", "sim_samples", "cores",
                  "setup_cores"):
            row["%s_%s" % (side, k)] = []
    return row


def stale(name):
    return ("the run directory's %s differs from the published one (re-run "
            "since this case was curated), so timing it would describe a "
            "model not shown here" % name)


def result_row(label, spice_runs, samples, sp_stop, commands=None,
               profile=None):
    """Medians and every run behind them. speedup is the SIMULATION ratio;
    speedup_total, the ratio of the totals, is kept beside it."""
    problems = sorted({p for s in samples for p in s["problems"]})
    flags = sorted({f for s in samples for f in s["flags"]})
    row = {"label": label, "spice_runs": spice_runs}
    for side in ("spice", "model"):
        for key, name in (("total_s", ""), ("setup_s", "setup_"),
                          ("sim_s", "sim_")):
            xs = [s[side][key] for s in samples]
            row["%s_%sseconds" % (side, name)] = statistics.median(xs)
            row["%s_%ssamples" % (side, name)] = xs
        for key, name in (("instructions", ""), ("setup_instructions",
                                                  "setup_"),
                          ("sim_instructions", "sim_")):
            xs = [s[side].get(key) for s in samples]
            row["%s_%sinstructions" % (side, name)] = (
                statistics.median(xs) if xs and None not in xs else None)
        row["%s_cores" % side] = [s[side]["cores"] for s in samples]
        row["%s_setup_cores" % side] = [s[side]["setup_cores"]
                                        for s in samples]
    ok = not problems
    row.update({
        "spice_simulated_s": sp_stop,
        "model_simulated_s": samples[-1]["model"]["run"]["simulated_s"],
        "xezim_build": samples[-1]["model"]["run"]["xezim_build"],
        "speedup": (row["spice_sim_seconds"] / row["model_sim_seconds"])
        if ok else None,
        "speedup_basis": "simulation time: total minus setup, each side",
        "speedup_total": (row["spice_seconds"] / row["model_seconds"])
        if ok and row["model_seconds"] else None,
        "speedup_instructions": (
            row["spice_sim_instructions"] / row["model_sim_instructions"])
        if ok and row["spice_sim_instructions"]
        and row["model_sim_instructions"] else None,
        "verdict": verdict_of(row["spice_sim_samples"],
                              row["model_sim_samples"]) if ok else None,
        "verdict_total": verdict_of(row["spice_samples"],
                                    row["model_samples"]) if ok else None,
        "flags": flags,
        "problems": problems,
        "commands": commands,
        "xezim_profile": profile,
        "runs": samples,
    })
    return row


def race(pair, rundir, outdir, stimulus="recorded"):
    label = pair["label"]
    with tempfile.TemporaryDirectory(prefix="sim_race_") as tmp:
        tmp = Path(tmp)
        spice_jobs, model_job = prepare(pair, rundir, tmp)
        stim = {"kind": "the equivalence check's own"}
        if pair.get("stim") and stimulus == "recorded":
            raw = stimulus_source(pair["stim"], rundir)
            if raw is None:
                stim["note"] = ("the recorded stimulus was not found (%s), "
                                "so this is the check's own, too short to "
                                "mean much" % pair["stim"]["raw"])
            else:
                try:
                    spice_jobs, stim = apply_recorded(pair, raw, spice_jobs,
                                                      model_job)
                except (ValueError, KeyError) as exc:
                    return not_timed(label, "could not set up the recorded "
                                     "stimulus: %s" % exc, len(spice_jobs))
        elif pair.get("stim"):
            stim["note"] = ("raced with --stimulus own: the short check "
                            "stimulus, kept for comparison")
        # THE MODEL RACED MUST BE THE MODEL PUBLISHED. A run directory can
        # be re-run after its case was curated (the PLL's was, a week
        # later), and a time measured on that newer model would sit beside
        # files it says nothing about. In a full refresh the two are always
        # the same file; after --only on another case they may not be.
        cwd, files, _tb = model_job
        # Every model source, not files[0] alone: under --nets udn that is
        # s2r_nets_pkg.sv, and the model itself went unchecked.
        for f in files[:-1]:
            shown = outdir / f
            if (f not in ("s2r_nets_pkg.sv", "s2r_ee_pkg.sv", "s2r_pwl_pkg.sv", "s2r_rc_pkg.sv") and shown.is_file()
                    and shown.read_bytes() != (cwd / f).read_bytes()):
                return not_timed(label, stale(f), len(spice_jobs))
        jobs = []
        for jcwd, deck, stop in spice_jobs:
            jcwd = Path(jcwd)
            limit_threads(jcwd)
            text, sstop = setup_deck((jcwd / deck).read_text())
            if text is None:
                return not_timed(label, "no tran line in %s to cut short for "
                                 "the setup run" % deck, len(spice_jobs))
            sdeck = SETUP_PREFIX + deck
            (jcwd / sdeck).write_text(text)
            # Every file the deck reads (a recorded stimulus's data file as
            # well as the deck itself) is an input, kept between runs.
            jobs.append({"cwd": jcwd, "deck": deck, "stop_s": stop,
                         "setup_deck": sdeck, "setup_stop_s": sstop,
                         "inputs": {f.name for f in jcwd.iterdir()
                                    if f.is_file()}})
        # The testbench is the last file compiled, in every kind of pair.
        tb0 = setup_name(files[-1])
        (cwd / tb0).write_text(stop_at_time0((cwd / files[-1]).read_text()))
        mjob = {"cwd": cwd, "cmd": [XEZIM] + files,
                "setup_cmd": [XEZIM] + files[:-1] + [tb0],
                "inputs": {f.name for f in cwd.iterdir() if f.is_file()},
                "texts": [(cwd / f).read_text() for f in files]}
        samples = []
        while True:
            r = race_once(jobs, mjob)
            samples.append(r)
            if r["problems"]:
                break
            if len(samples) >= 3 or max(r["spice"]["total_s"],
                                        r["model"]["total_s"]) >= REPEAT_BELOW_S:
                break
        profile = None if r["problems"] else profile_model(mjob)
        # Accuracy on the race's own stimulus, where the check's figures
        # say nothing about it: a waveform pair raced on a longer stimulus.
        acc = None
        if (stim.get("events") and pair["kind"] == "waveform"
                and not r["problems"]):
            try:
                acc = accuracy(jobs[0], mjob, files)
            except Exception as exc:  # a report, never a stopped race
                acc = {"note": "accuracy not measured: %s: %s"
                       % (type(exc).__name__, exc)}
        port = portable_base(scratch=tmp, runs=rundir.parent)
        commands = {
            "spice": [{"cwd": port(str(j["cwd"])),
                       "total": port([NGSPICE, "-b", j["deck"]]),
                       "setup": port([NGSPICE, "-b", j["setup_deck"]])}
                      for j in jobs],
            "model": {"cwd": port(str(cwd)), "total": port(mjob["cmd"]),
                      "setup": port(mjob["setup_cmd"])}}
    stops = [j["stop_s"] for j in jobs]
    sp_stop = sum(stops) if all(s is not None for s in stops) else None
    row = result_row(label, len(spice_jobs), samples, sp_stop, commands,
                     profile)
    row["stimulus"] = stim
    row["accuracy"] = acc
    return row


def race_system(cfg, rundir, outdir):
    """The whole loop, both halves run again from scratch copies of the
    testbenches the co-simulation saved. Each run must lock and must log as
    many boundary samples as the saved run (within 1%), so a half that
    stopped early cannot pass for a quick one.

    The setup split fits as it does for the pairs: each half's setup run is
    its own command with the bench stopped at time 0 (stop_at_time0). For
    the model half that is xezim compiling models, RTL and bench. For the
    SPICE half it is xezim compiling the RTL and bench, plus, at time 0,
    loading libngspice, sourcing the deck and issuing bg_tran; ngspice
    takes its operating point on its own thread after that, so the setup
    run may stop before the operating point is done and that part of setup
    is then counted as the half's simulation."""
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
    # A measured-curve driver imports s2r_ee_pkg and s2r_pwl_pkg, and an RC
    # network s2r_ee_pkg and s2r_rc_pkg (spice2rnm writes them beside the
    # nets package under --nets ee); they compile right after it, s2r_ee_pkg
    # first. Absent in older runs: nothing added.
    if pkg in models:
        at = models.index(pkg) + 1
        for name in ("s2r_ee_pkg.sv", "s2r_pwl_pkg.sv", "s2r_rc_pkg.sv"):
            extra = pkg.parent / name
            if extra.is_file() and extra not in models:
                models.insert(at, extra)
                at += 1
    bridge, nglib, why = cosim_libs(rundir)
    print("  co-simulation bridge %s (%s), libngspice %s (%s)"
          % (portable_base()(str(bridge)), why["bridge"],
             portable_base()(str(nglib)), why["nglib"]))
    need = [bridge, nglib] + models
    for d in halves.values():
        need += [d / cfg["tb"], d / "boundary.log"]
    missing = [p for p in need if not p.exists()]
    if missing:
        hint = ("; pass BRIDGE=... (and NGLIB=...) as given to the demo"
                if bridge in missing or nglib in missing else "")
        return not_timed(label, "missing " + ", ".join(map(str, missing)) + hint)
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
    env["LD_LIBRARY_PATH"] = "%s:%s" % (nglib, env.get("LD_LIBRARY_PATH", ""))
    tb0 = setup_name(cfg["tb"])
    with tempfile.TemporaryDirectory(prefix="sim_race_") as tmp:
        jobs, saved = {}, {}
        for h, src in halves.items():
            d = Path(tmp) / h
            d.mkdir()
            text = (src / cfg["tb"]).read_text().replace(str(src), str(d))
            (d / cfg["tb"]).write_text(text)
            (d / tb0).write_text(stop_at_time0(text))
            with (src / "boundary.log").open() as fh:
                saved[h] = sum(1 for _ in fh)
            if h == "golden":
                limit_threads(d)
                head = [XEZIM, "--dpi-lib", str(bridge)] + rtl
            else:
                head = [XEZIM] + [str(p) for p in models] + rtl
            cmd = head + [str(d / cfg["tb"])]
            jobs[h] = {"cwd": d, "cmd": cmd, "setup_cmd": head + [str(d / tb0)],
                       "env": env if h == "golden" else None,
                       "inputs": {f.name for f in d.iterdir() if f.is_file()},
                       "texts": [Path(a).read_text() for a in cmd
                                 if a.endswith(".sv")]}
        samples = []
        for _ in range(SYSTEM_RUNS):
            recs, problems = {}, []
            for h in ("golden", "model"):
                side = "SPICE half" if h == "golden" else "model half"
                rec, p = run_model(jobs[h], False)
                if p.returncode != 0 or "AMS-FAIL" in p.stdout:
                    problems.append("%s failed (exit %d)"
                                    % (side, p.returncode))
                elif not re.search(r"(?m)^" + re.escape(cfg["pass"]),
                                   p.stdout):
                    problems.append("%s did not report %s"
                                    % (side, cfg["pass"]))
                n = rec["outputs"].get("boundary.log", {}).get("lines", 0)
                rec["boundary_samples"] = n
                rec["saved_boundary_samples"] = saved[h]
                if abs(n - saved[h]) > 0.01 * saved[h]:
                    problems.append("%s logged %d samples, the saved run %d"
                                    % (side, n, saved[h]))
                srec, sp = run_model(jobs[h], True)
                problems += setup_problems("the %s's" % side, srec)
                if "AMS-FAIL" in sp.stdout:
                    problems.append("the %s's setup run reported AMS-FAIL"
                                    % side)
                recs[h] = (rec, srec)
            (g, gs), (mo, ms) = recs["golden"], recs["model"]
            problems += core_problems(g["cores"], mo["cores"])
            samples.append(sample(
                {"total_s": g["seconds"], "setup_s": gs["seconds"],
                 "cores": g["cores"], "setup_cores": gs["cores"],
                 "jobs": [g], "setup_jobs": [gs],
                 "instructions": g["instructions"],
                 "setup_instructions": gs["instructions"]},
                {"total_s": mo["seconds"], "setup_s": ms["seconds"],
                 "cores": mo["cores"], "setup_cores": ms["cores"],
                 "run": mo, "setup_run": ms,
                 "instructions": mo["instructions"],
                 "setup_instructions": ms["instructions"]},
                problems))
            sp_stop = g["simulated_s"]
            if problems:
                break
        profile = None if problems else profile_model(jobs["model"])
        port = portable_base(scratch=tmp, runs=rundir.parent, bridge=bridge,
                             nglib=nglib)
        cmds = {h: {"cwd": port(str(j["cwd"])), "total": port(j["cmd"]),
                    "setup": port(j["setup_cmd"])}
                for h, j in jobs.items()}
        commands = {"spice": [cmds["golden"]], "model": cmds["model"],
                    "spice_env": port("LD_LIBRARY_PATH=%s:..." % nglib),
                    "cosim_libs_from": why}
    return result_row(label, 1, samples, sp_stop, commands, profile)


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


def span(xs):
    lo, hi = min(xs), max(xs)
    return fmt_s(lo) if lo == hi else "%s to %s" % (fmt_s(lo), fmt_s(hi))


def banner(text):
    """A tool's version text, without its decoration."""
    return [l.strip("* ").strip() for l in text.splitlines()
            if l.strip("* ").strip()]


def race_stim_name(source):
    """A recording's path from its run directory's name down."""
    p = Path(source).parts
    i = next((k for k in range(len(p) - 1, -1, -1) if p[k] == "cosim"), 0)
    return "/".join(p[max(i - 1, 0):])


def records_line(r):
    """What the last run of each side reported and wrote, and its setup run."""
    last = r["runs"][-1]
    sp, mo = last["spice"], last["model"]
    parts = []
    rows = sum(sum(j.get("data_rows") or []) for j in sp["jobs"])
    srows = sum(sum(j.get("data_rows") or []) for j in sp["setup_jobs"])
    if rows:
        parts.append("ngspice %d data rows (setup run %d)" % (rows, srows))
    for who, j in (("SPICE half", sp["jobs"][0]), ("model half", mo["run"])):
        if "boundary_samples" in j:
            parts.append("%s %d boundary samples (saved run %d)"
                         % (who, j["boundary_samples"],
                            j["saved_boundary_samples"]))

    def wrote(rec):
        return ", ".join("%s %d lines" % (n, o["lines"])
                         for n, o in rec["outputs"].items()) or "nothing"
    parts.append("model wrote %s (setup run: %s)"
                 % (wrote(mo["run"]), wrote(mo["setup_run"])))
    return "; ".join(parts)


def commands_lines(r):
    c = r["commands"]
    sp = c["spice"]
    out = ["%s:" % r["label"],
           "  SPICE  (in %s) %s" % (sp[0]["cwd"], " ".join(sp[0]["total"]))]
    if len(sp) > 1:
        out.append("         and %d more like it, one per deck" % (len(sp) - 1))
    out.append("         setup: %s" % sp[0]["setup"][-1])
    out.append("  model  (in %s) %s" % (c["model"]["cwd"],
                                       " ".join(c["model"]["total"])))
    out.append("         setup: %s" % c["model"]["setup"][-1])
    return out


def write_report(case, cfg, rows, recorded, outdir, rundir):
    now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%MZ")
    cpu = "unknown CPU"
    try:                                    # Linux
        cpu = re.search(r"model name\s*:\s*(.+)",
                        Path("/proc/cpuinfo").read_text()).group(1).strip()
    except Exception:
        try:                                # macOS
            cpu = tool_out(["sysctl", "-n", "machdep.cpu.brand_string"]).strip() or cpu
        except Exception:
            pass
    ng = tool_out([NGSPICE, "-v"])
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
    row_fmt = "  %-*s  %-10s %-10s %-10s  %-10s %-10s %-10s  %-16s  %s"
    L.append("  %-*s  %-32s  %-32s" % (w, "", " SPICE (ngspice) ".center(32, "-"),
                                       " model (xezim) ".center(32, "-")))
    L.append(row_fmt % (w, "what", "setup", "sim", "total", "compile", "sim",
                        "total", "simulated time", "model is (sim only)"))
    for r in rows:
        if r["problems"]:
            verdict = "NOT TIMED: " + "; ".join(r["problems"])
        elif r["verdict"] == "close":
            verdict = "too close to call (%.3gx)" % r["speedup"]
        elif r["verdict"] == "faster":
            verdict = "%.3gx faster" % r["speedup"]
        else:
            verdict = "%.3gx SLOWER" % (1.0 / r["speedup"])
        if r["flags"] and not r["problems"]:
            verdict += " (sim floored, see notes)"
        if r["problems"]:
            sim = "-"
        elif same_window(r):
            sim = "%s each" % fmt_t(r["model_simulated_s"])
        else:
            sim = "%s / %s" % (fmt_t(r["spice_simulated_s"]),
                               fmt_t(r["model_simulated_s"]))
        L.append(row_fmt
                 % (w, r["label"], fmt_s(r["spice_setup_seconds"]),
                    fmt_s(r["spice_sim_seconds"]), fmt_s(r["spice_seconds"]),
                    fmt_s(r["model_setup_seconds"]),
                    fmt_s(r["model_sim_seconds"]), fmt_s(r["model_seconds"]),
                    sim, verdict))
    L.append("")
    L += textwrap.wrap(CAPTION, 74, initial_indent="  ",
                       subsequent_indent="  ") + [""]
    notes = []
    for r in rows:
        if len(r["spice_samples"]) > 1:
            notes.append(
                "%s: over %d runs, SPICE took %s (setup %s, sim %s) and the "
                "model %s (compile %s, sim %s); the table shows the median of "
                "each. Ratio of the totals, SPICE over model: %s."
                % (r["label"], len(r["spice_samples"]),
                   span(r["spice_samples"]), span(r["spice_setup_samples"]),
                   span(r["spice_sim_samples"]), span(r["model_samples"]),
                   span(r["model_setup_samples"]),
                   span(r["model_sim_samples"]),
                   "%.3g" % r["speedup_total"] if r["speedup_total"] else "-"))
        elif r["spice_samples"]:
            notes.append("%s: one run only, because a side took over %g s; "
                         "expect it to vary between refreshes. Ratio of the "
                         "totals, SPICE over model: %s."
                         % (r["label"], REPEAT_BELOW_S,
                            "%.3g" % r["speedup_total"]
                            if r["speedup_total"] else "-"))
        if r.get("speedup_instructions"):
            notes.append(
                "%s: instructions retired (/usr/bin/time -l), median: SPICE "
                "setup %s, sim %s; model compile %s, sim %s; simulation "
                "ratio, SPICE over model, %.3gx."
                % (r["label"], fmt_i(r["spice_setup_instructions"]),
                   fmt_i(r["spice_sim_instructions"]),
                   fmt_i(r["model_setup_instructions"]),
                   fmt_i(r["model_sim_instructions"]),
                   r["speedup_instructions"]))
        st = r.get("stimulus") or {}
        if st.get("kind") == "synthesized clock":
            cc = st["check_clock"]
            notes.append(
                "%s: stimulus is the equivalence check's own clock (%s "
                "period, %s edges 0-100%%, %.3g-%.3g V, %.0f%% duty), made "
                "longer: %d cycles (%s), the duty swept from %.0f%% to %.0f%% "
                "and back, each edge jittered %s rms (seed %d); %d events, "
                "its %d corners and a step each time a ramp moves %.3g V "
                "(1%% of its swing), the same on both sides; SPICE takes "
                "them as %s. Why this one: %s."
                % (r["label"], fmt_t(cc["period_s"]), fmt_t(cc["edge_s"]),
                   cc["v_lo"], cc["v_hi"], 100 * cc["duty"], st["cycles"],
                   fmt_t(st["simulated_s"]), 100 * st["duty_sweep"][0],
                   100 * st["duty_sweep"][1], fmt_t(st["jitter_rms_s"]),
                   st["seed"], st["events"], st["corners"], st["tolerance"],
                   st["spice_source"], st["why"]))
        elif st.get("events"):
            notes.append(
                "%s: stimulus recorded in the transistor PLL, %s over %s "
                "(%s, %d recorded points), sampled at events: %d, one each "
                "time it moved by more than %.3g %s (1%% of its range); "
                "both sides get the same events; SPICE takes them as %s. "
                "Why this one: %s."
                % (r["label"], st["vector"], fmt_t(st["window_s"]),
                   race_stim_name(st["source"]), st["recorded_points"],
                   st["events"], st["tolerance"],
                   "A" if st["kind"].endswith("current") else "V",
                   st["spice_source"], st["why"]))
        elif st.get("note"):
            notes.append("%s: stimulus is %s: %s." % (r["label"], st["kind"],
                                                     st["note"]))
        if r.get("accuracy") is not None:
            notes.append("%s: accuracy on this stimulus (one more, untimed, "
                         "run of each side; the model's bench logging its "
                         "output at every change; spice2rnm's own timing "
                         "comparison): %s." % (r["label"],
                                              accuracy_line(r.get("accuracy"))))
        if r["runs"]:
            notes.append("%s: records, last run: %s." % (r["label"],
                                                       records_line(r)))
        prof = r.get("xezim_profile") or {}
        if prof.get("phase_ms"):
            notes.append(
                "%s: xezim's own --profile split, from one extra untimed run "
                "(profiling adds overhead, so this is a cross-check of the "
                "setup run, not a time in the table): %s."
                % (r["label"], ", ".join("%s %.1f ms" % kv for kv in
                                         prof["phase_ms"].items())))
        for fl in r["flags"]:
            notes.append("%s: %s." % (r["label"], fl))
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
            "ratio in brackets is SPICE simulation time over model "
            "simulation time." % (100 * CLOSE))
    if cfg.get("system"):
        notes.append(
            "%s: both halves run the design's own testbench and RTL, one with "
            "the transistors in ngspice and one with the generated models. "
            "Each half writes its own log files as part of the job. Every "
            "timed run locked, and logged as many boundary samples as the "
            "saved run, within 1%%." % cfg["system"]["label"]
            if not rows[-1]["problems"] else
            "%s: not timed, see the table." % cfg["system"]["label"])
        notes.append(
            "%s: setup is split the same way, each half's own command with "
            "the bench stopped at time 0. Both halves compile the same RTL "
            "and bench, so SPICE setup here is that compile plus loading "
            "ngspice and reading the deck; ngspice takes its operating point "
            "on its own thread once started, and the setup run may stop "
            "before that is done, so that part can land in SPICE sim."
            % cfg["system"]["label"])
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
    L += ["Commands (each run from a scratch copy, $SCRATCH; the setup",
          "runs differ only in the file shown):"]
    for r in rows:
        if r["commands"]:
            L += ["  " + line for line in commands_lines(r)]
    L += ["",
          "How it was measured: wall clock on this machine, start to finish",
          "as a user would run each side (start the program, read the input,",
          "simulate, write the result), the two sides taking turns. Each run",
          "of a side is followed by its setup run (SPICE: the deck stopped",
          "after one output step; model: the bench stopped at time 0), and",
          "simulation is total minus setup within that run. Median",
          "of 3 runs when both finish in under %g s, otherwise one run%s."
          % (REPEAT_BELOW_S, " (the\nwhole PLL is always 3 runs)"
             if cfg.get("system") else ""),
          "Both read the pair the equivalence",
          "check left in the run directory, from a scratch copy; a race on",
          "a recorded stimulus changes only the input (and stop time) of",
          "both, as its note says.", "",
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
    text = Portable()("\n".join(L)) + "\n"
    outdir.mkdir(parents=True, exist_ok=True)
    (outdir / "timing.txt").write_text(text)
    js = {"case": case, "measured_utc": now, "cpu": cpu,
          "hardware_threads": os.cpu_count(),
          "ngspice_threads": NGSPICE_THREADS, "ngspice": ngv,
          "run_dir": str(rundir).replace(str(HOME), "~"),
          "run_finished_utc": finished,
          "tools": {"ngspice_banner": banner(ng),
                    "xezim_version": banner(tool_out([XEZIM, "-V"]))},
          "note": CAPTION,
          "setup_method": {
              "spice": "the same deck with its tran stop cut to one output "
                       "step (stop = tstep, tstart dropped), wrdata renamed "
                       "setup_*",
              "model": "the same xezim command with the testbench's last "
                       "module given `initial #0 $finish;`, so it stops at "
                       "time 0"},
          "speedup_basis": "simulation time: total minus setup, each side, "
                           "each run; median over runs",
          "stimulus_mode": STIMULUS_MODE[0],
          "instructions": ("retired, from /usr/bin/time -l, each run and "
                           "its setup run; sim = total - setup"
                           if TIME_L else None),
          "sim_floor_s": SIM_FLOOR_S,
          "races": rows,
          "recorded_in_result_json": recorded,
          "not_raced": cfg.get("not_raced") or {}}
    (outdir / "timing.json").write_text(
        Portable()(json.dumps(js, indent=2)) + "\n")
    return text


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("case", choices=sorted(set(CASES) | set(NOT_RACED_CASES)
                                           | {"direct"}))
    ap.add_argument("--run-dir", default=None,
                    help="direct: the run directory (its equivalence/ pair is raced)")
    ap.add_argument("--runs", default=str(HOME / "s2r_runs"))
    ap.add_argument("--out", required=True, help="directory for timing.txt")
    ap.add_argument("--stimulus", choices=("recorded", "own"),
                    default="recorded",
                    help="race the pairs whose check stimulus is too short "
                    "on their longer race stimulus (default: the PLL's "
                    "blocks on the signal the transistor PLL recorded at "
                    "them, dcc2 on its check's clock made longer; the name "
                    "is historical), or on the equivalence check's own "
                    "short stimulus, as before")
    ap.add_argument("--no-system", action="store_true",
                    help="skip the whole-PLL race (the pairs only)")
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
    STIMULUS_MODE[0] = a.stimulus
    if a.case == "direct":
        if not a.run_dir:
            ap.error("direct needs --run-dir")
        rd = Path(a.run_dir).resolve()
        eq = rd / "equivalence"
        if not ((eq / "xezim.log").is_file() and (eq / "tb_equiv.sv").is_file()
                and (eq / "spice_tran" / "transient.cir").is_file()):
            out.mkdir(parents=True, exist_ok=True)
            text = ("SPICE against the model: %s\n\nNot raced: %s has no waveform "
                    "pair (equivalence/xezim.log, tb_equiv.sv and "
                    "spice_tran/transient.cir); only a single-block run on the "
                    "waveform route leaves one.\n" % (rd.name, rd))
            (out / "timing.txt").write_text(text)
            print(text, end="")
            return 0
        a.runs = str(rd.parent)
        cfg = {"run": rd.name, "pairs": [waveform(
            "%s (direct input)" % rd.name, "equivalence")]}
    else:
        cfg = CASES[a.case]
    if a.no_system:
        cfg = dict(cfg, system=None)
    rundir = Path(a.runs) / cfg["run"]
    if not rundir.is_dir():
        print("sim_race: no run directory %s; nothing timed" % rundir)
        return 0
    rows = []
    for pair in cfg["pairs"]:
        print("  racing %s ..." % pair["label"], flush=True)
        rows.append(race(pair, rundir, out, a.stimulus))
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
