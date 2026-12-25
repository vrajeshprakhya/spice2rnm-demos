# What spice2rnm actually generates

*spice2rnm is a Veylon Systems product.*

This directory holds the **unedited output** of the demo runs: the
SystemVerilog real-number models, the complete UVM-MS verification
environments, and the evidence files, exactly as the tool wrote them. One
command produced each case:

```sh
spice2rnm <netlist> --input-node <in> --output-node <out> --emit-uvm-ms
```

Nothing generated here is hand-edited. `refresh.sh` regenerates the whole
directory (or one case, with `--only`) and writes `STAMP`: one line per
case saying when it was curated, from which run, and at which tool and
simulator revisions, plus the last full run's summary — if these files
and the tool ever disagree, the refresh is the fix, not an edit.

For what each case *shows*, rather than what each file *is*, read
[`../docs/cases/`](../docs/cases/): one page per case, with the results, the
reason the case exists, and links back into this directory. Note that nothing
hand-written can live inside a case directory here, because `refresh.sh`
removes and rebuilds each one; that is why those pages sit under `docs/`.

One directory is deliberately *not* generated: [`house_lib/`](house_lib/)
is a small hand-written model library standing in for a customer's
existing one, so that `lpf2_house/` can demonstrate joining it rather than
merely describing what that would look like. Its own README says so.

| Case | Circuit | What it shows |
|------|---------|---------------|
| [`lpf2/`](lpf2/) | two-pole RC filter | the baseline: DC + AC environment |
| [`dcc2/`](dcc2/) | duty-cycle corrector | level-dependent dynamics; duty checked instead of AC |
| [`pi/`](pi/) | phase interpolator | phase-per-code environment; no DC or AC at all |
| [`lpf2_house/`](lpf2_house/) | the filter again | the same circuit generated against an existing model library — see below |
| [`pll_cosim/`](pll_cosim/) | phase-locked loop | five blocks by four characterisation routes, composed and checked against the transistors in SV–SPICE co-simulation |
| [`pll_cosim_udn/`](pll_cosim_udn/) | the same PLL, `--nets udn` | `pll_cosim` generated on spice2rnm's shared net package `s2r_nets_pkg`: one-way nets on `s2r_v`, the two-way `dra` (measured: 37% injection, 42% loading) as a Norton pair `s2r_g`/`s2r_j`; every result matches `pll_cosim` (see STAMP) at about 17% more model-side simulation time |
| [`pll_nocosim/`](pll_nocosim/) | the same PLL | the same netlist with **no SPICE in the loop**: bands off the deck and the specification, and the loop closed around the customer's RTL in pure SystemVerilog |
| [`bus12_sparams/`](bus12_sparams/) | 6-wire coupled bus, 12-port Touchstone | **S-parameters**: all 144 terms — reflections, throughs and crosstalk — in one SystemVerilog model on summing user-defined-nettype ports, built from the file alone with no netlist; the eight n-port rules pass, and the model is raced against SPICE on the same circuit (`race.log`) |

The two PLL cases are the same circuit answered two ways, and the
difference is what each is for.

`pll_cosim/` has a co-simulation testbench, so a **golden probe** runs the
design's own testbench against the transistors before anything is
characterised. That measures the range each block really operates over,
and the system check then runs that same testbench twice — once with the
models as the analog half, once with the transistors — with only the
bridge functions swapped. It is the only case here whose verdict is
evidence about the circuit.

`pll_nocosim/` has no testbench, no bridge and no `libngspice`, which is
what most designs have. Nothing can measure an operating band with the
loop open, so the bands are *derived* from the deck (a source holding a
node, or a pair of rails) and *declared* by the specification's
operating-conditions table, and every message naming a band says which.
The loop is then closed in SystemVerilog around the customer's own
`pfd.sv` and `divn.sv`, with the wiring followed out from the oscillator's
clock by port direction. Its `loop/rtl_loop_derivation.json` records every
field with the measurement or file it came from, and `.alternate.json` is
the gate pairing it did not need. A loop that settles plausibly and
wrongly still settles, so this is deliberately the weaker claim.

Both carry `equivalence/` with the per-block evidence, and
[`STAMP`](STAMP) records which run and which revisions produced each.

### Running those environments, and the output of doing so

The environments above were published as sources with no run of them
beside the sources, which left every figure the documents quote from one
uncheckable here. [`run_uvm_ms.sh`](run_uvm_ms.sh) runs every published
environment of the three PLL cases -- sixteen: six each in `pll_cosim` and
`pll_cosim_udn`, four in `pll_nocosim` -- and saves each one's output under
[`uvm_ms_runs/`](uvm_ms_runs/), with a `SUMMARY.txt` per case. The eight
below are the ones this page quotes. At the 2026-12-25 refresh (see [`STAMP`](STAMP)) fifteen of the
sixteen reached the simulator's own `$finish` with **no UVM errors**, and
one did not compile:

| environment | simulator time | what its own scoreboard said |
|---|--:|---|
| [`pll_cosim/cosim`](uvm_ms_runs/pll_cosim/cosim.log) | 25.8 s | system checks 5, 0 failed, 1 inconclusive, over 116,012 boundary crossings; and 12.2979 ps rms period jitter over 1151 periods, mean 2.500481 ns |
| [`pll_cosim/ro_vco`](uvm_ms_runs/pll_cosim/ro_vco.log) | 0.84 s | rate 29, off-grid 5, step-sensitivity 4 and range 3 checks, 0 failed; worst frequency error 0.414 MHz against 0.516 MHz |
| [`pll_cosim/inv1`](uvm_ms_runs/pll_cosim/inv1.log), [`inv2`](uvm_ms_runs/pll_cosim/inv2.log) | 1.53 s, 1.48 s | DC 48 and 51, duty, edge, clamp, load-sum, pulse, wiggle, off-grid and range checks, 0 failed; worst DC error 0.4 mV against a 6.6 mV tolerance |
| [`pll_nocosim/rtl_loop`](uvm_ms_runs/pll_nocosim/rtl_loop.log) | -- | **did not compile**: its generated scoreboard has a bare `return;` inside `function automatic real ctrl_for_freq`, which IEEE 1800 does not allow in a function returning a value, and xezim now rejects it (the log has the line). A spice2rnm generator defect (`uvm_ms_rtl_loop_codegen.py`), not a demos one; with that one statement written `return ctrl_for_freq;` the same environment passes its rate, control-window, tuning-curve and finite checks, 3 each, 0 failed, in 14 s |
| [`pll_nocosim/ro_vco`](uvm_ms_runs/pll_nocosim/ro_vco.log) | 0.83 s | rate 25, off-grid 7, step-sensitivity 5 and range 3 checks, 0 failed; worst frequency error 0.468 MHz against 0.525 MHz |
| [`pll_nocosim/inv1`](uvm_ms_runs/pll_nocosim/inv1.log), [`inv2`](uvm_ms_runs/pll_nocosim/inv2.log) | 1.54 s, 1.48 s | DC 48 and 51, then the same edge-form checks as above, 0 failed |

The times are the simulator's own `[PHASE] total` read back out of each
log, not a wall clock, so `--summary-only` reproduces them and a reader
can find the line each came from.

`uvm_ms_runs/` sits *beside* the cases rather than inside them because
`refresh.sh` begins each case with `rm -rf` and rebuilds it from the run
directory -- the same reason the case write-ups live under `docs/`.
These logs are not produced by a demo run at all: they come from running
the published environment, which is the point of them.

Two things the script does that `tee` would not. It **refuses any log
without the simulator's own `$finish` line**, because a run cut short by
`--max-time` or a wall-clock guard exits 0 and prints no scoreboard,
which reads as a pass. And it counts `UVM_ERROR` *event* lines rather
than lines beginning `UVM_ERROR`, because the report summary's own tally
is written `UVM_ERROR :    0` and makes a clean run look like one error
-- while the system environment prints no summary at all, its `$finish`
pre-empting `report_phase`, so an empty tally is not zero either. Those
two traps pull in opposite directions, which is why both are named here.

One thing it needs that the generated scripts do not supply: `UVM_SRC`.
The block-level `run_*.sh` are generated with no default for it, so
running one with the variable unset fails on `/uvm_pkg.sv not found` --
a path beginning with a slash because the variable was empty.

## Every file, and what is in it

The first four cases share one file naming scheme, so a file does the same
job in each. `lpf2/` in full:

```
lpf2/
  rc_lpf2_rnm.sv              THE MODEL. Plain `real` ports, the fitted
                              structure, the measurements that chose that
                              structure in its header, and assertions
                              stating the range it is valid over
  rc_lpf2_rnm_wreal.sv        the same model behind wreal ports, for flows
                              standardised on wreal nets
  rc_lpf2_ms_types_pkg.sv     the generated user-defined nettype the
                              environment's analog nets travel on
  rc_lpf2_dms.sv              net <-> variable wrapper: interconnect ports
                              outside, the model's real ports inside
  rc_lpf2_bridge.sv           MS bridge: the concrete proxy the class-based
                              testbench drives the analog side through
  rc_lpf2_bridge_core.sv      what actually drives and senses the DUT pins,
                              including the settling and AC measurement
  rc_lpf2_proxy_pkg.sv        the abstract proxy: the API between agent and
                              bridge, so either side can be swapped
  rc_lpf2_ms_pkg.sv           the agent -- item, driver, monitor, sequences
                              -- AND THE GOLDEN TABLES measured from ngspice
  rc_lpf2_ms_scoreboard.svh   the checks, and the tolerances, with the
                              reasoning for each tolerance in comments
  rc_lpf2_ms_tb.svh           the environment: agent + scoreboard wiring
  rc_lpf2_ms_test.svh         the UVM test that runs the sequences
  top_rc_lpf2_ms.sv           top level: nets, DUT, bridge, test
  run_rc_lpf2_ms.sh           compiles and runs the whole thing
  result.json                 the run's own record: fit, verdict, warnings
  timing.txt, timing.json     SPICE against the model on the same job:
                              setup and simulation times, and the
                              ratio of the simulation times
```

### Where each example actually lives

| Looking for | Open |
|---|---|
| a model with **wreal** ports | [`lpf2/rc_lpf2_rnm.sv`](lpf2/rc_lpf2_rnm.sv) — what `--model-ports wreal` emits, and the default here |
| a model with plain **`real`** ports | [`lpf2_house/rc_lpf2_rnm.sv`](lpf2_house/rc_lpf2_rnm.sv) |
| a model with **UDN** ports, on a library's own nettype | [`lpf2_house/rc_lpf2_rnm_ng_anet.sv`](lpf2_house/rc_lpf2_rnm_ng_anet.sv) |
| a **UDN declaration** the tool generated | [`lpf2/rc_lpf2_ms_types_pkg.sv`](lpf2/rc_lpf2_ms_types_pkg.sv) |
| a **UDN declaration** a customer already had | [`house_lib/ng_ams_pkg.sv`](house_lib/ng_ams_pkg.sv) |
| an environment on **its own** nettype | [`lpf2/top_rc_lpf2_ms.sv`](lpf2/top_rc_lpf2_ms.sv) |
| an environment on **a library's** nettype | [`lpf2_house/top_rc_lpf2_ms.sv`](lpf2_house/top_rc_lpf2_ms.sv) |
| `interconnect` ports (IEEE 1800-2017 §6.6.8) | [`lpf2/rc_lpf2_dms.sv`](lpf2/rc_lpf2_dms.sv) |
| goldens that are **SPICE measurements** | [`lpf2/rc_lpf2_ms_pkg.sv`](lpf2/rc_lpf2_ms_pkg.sv) (`gold_x`/`gold_y`, `ac_freq`/`ac_mag_db`) |
| a model whose **dynamics move with level** | [`dcc2/dcc_rnm.sv`](dcc2/dcc_rnm.sv) — 33-point rate schedule, measured rise/fall skew |
| **duty** goldens, where AC cannot apply | [`dcc2/dcc_ms_pkg.sv`](dcc2/dcc_ms_pkg.sv) (`duty_freq`/`duty_in`/`duty_gold`/`duty_vth`) |
| why an environment has **no AC section** | [`dcc2/pipeline.txt`](dcc2/pipeline.txt) — the run says it in its own words |
| a **delay-line** model (no transfer function at all) | [`pi/pi_therm_rnm.sv`](pi/pi_therm_rnm.sv) |
| **phase-per-code** goldens | [`pi/pi_therm_ms_pkg.sv`](pi/pi_therm_ms_pkg.sv) |
| a **digital code port** crossing an analog boundary | [`pi/pi_therm_rnm.sv`](pi/pi_therm_rnm.sv) — `input int code` stays `int` beside the wreal ports |
| a model asserting **its own validity range** | [`lpf2/rc_lpf2_rnm.sv`](lpf2/rc_lpf2_rnm.sv) — `a_input_domain`, at the end |
| the same idea for **discrete settings** | [`pi/pi_therm_rnm.sv`](pi/pi_therm_rnm.sv) — `a_code_range`; a delay line has no amplitude domain |
| what a **conformed** run script compiles | [`lpf2_house/run_rc_lpf2_ms.sh`](lpf2_house/run_rc_lpf2_ms.sh) — the house package, not a generated one |
| a model **pin-compatible with its subcircuit** | [`pll_cosim/ro_vco.sv`](pll_cosim/ro_vco.sv) — module `ro_vco`, the `.subckt`'s own pins in its own order, so the netlist's `xvco` card instantiates it unchanged; the squared-up clock is an internal signal and `aout` carries the voltage, swinging to whatever supply the pin is given |
| **boundary work inside the model** | [`pll_cosim/cpump.sv`](pll_cosim/cpump.sv) — carries conductance out beside current, because pump and filter form an algebraic loop, and reads the deck's two gate pins as the control its tables are indexed by |
| an **oscillator** model (a frequency, not a gain) | [`pll_cosim/ro_vco.sv`](pll_cosim/ro_vco.sv) — 15-point measured tuning curve |
| a **switched current** model, per control state | [`pll_cosim/cpump.sv`](pll_cosim/cpump.sv) — one I(V) table per state, high-Z state included |
| an **RC state space** taken from topology, nothing fitted | [`pll_cosim/lpfilt.sv`](pll_cosim/lpfilt.sv) |
| a **composed system** on the design's own testbench | [`pll_cosim/netlist_top.sv`](pll_cosim/netlist_top.sv) with [`pll_cosim/env/cosim/uvm_ms/`](pll_cosim/env/cosim/uvm_ms/) |
| a loop closed in **SystemVerilog only** | [`pll_nocosim/loop/pll_analog_rtl_loop.sv`](pll_nocosim/loop/pll_analog_rtl_loop.sv) |
| that loop **as waveforms**, holding lock | [`pll_nocosim/waveforms/`](pll_nocosim/waveforms/): the loop re-run with a recording, plus its inverters and loop filter drawn against the circuit; zoomable pages, nothing to install |
| how that loop's **wiring was worked out** | [`pll_nocosim/loop/rtl_loop_derivation.json`](pll_nocosim/loop/rtl_loop_derivation.json) — every field with its source; `.alternate.json` is the pairing not used |
| a **system-level UVM-MS** environment with full stimulus | [`pll_nocosim/env/rtl_loop/uvm_ms/`](pll_nocosim/env/rtl_loop/uvm_ms/) — sequence, driver, scoreboard; checks tagged `[SPEC]` or `[MEASURED]` |
| the **specification** a run read, and the customer's RTL | [`pll_nocosim/rtl/`](pll_nocosim/rtl/) — `pll_spec.md`, `pfd.sv`, `divn.sv` |

`dcc2/` and `pi/` differ from the list above only where their block does:
`dcc2/` has no AC section and adds `pipeline.txt`; `pi/` has neither a DC
nor an AC section and no bridge pair, because its environment measures
edges directly. `lpf2_house/` has no `*_ms_types_pkg.sv` — that is the
point of it — and adds the `ng_anet` boundary instead of a wreal one.

## Where to look first

**The model headers.** Open `dcc2/dcc_rnm.sv` and read the first fifteen
lines. Every structural choice in the model carries the *measurement* that
justified it — the 33-point measured rate schedule, the 94.66 ps rise/fall
skew and where it came from. Hand-written models do not ship with their own
evidence; these cannot ship without it.

**The scoreboards.** Open `dcc2/dcc_ms_scoreboard.svh` or
`lpf2/rc_lpf2_ms_scoreboard.svh`. The header states the rule the whole
product is built on: golden values are SPICE measurements of the circuit,
never the fitted equations — a model checked against its own equations
passes unconditionally and means nothing.

**The duty golden table.** In `dcc2/dcc_ms_pkg.sv`, the `duty_freq` /
`duty_in` / `duty_gold` / `duty_vth` functions hold per-point ngspice
measurements of what the circuit does to duty — including the threshold
each point is sliced at, frozen from ngspice's own trace so the model
cannot influence its own pass.

**A different environment when the block needs one.** `pi/` has no DC and
no AC section, because neither describes edge placement. Its scoreboard
holds one measured phase golden per thermometer code, checked to a tenth
of an LSB.

**The wreal boundary.** Each case also carries a `*_wreal.sv` wrapper —
the same core model behind `wreal` ports, for flows standardised on wreal
nets. Ten lines of discipline conversion around an untouched core:
adopting the model never means adopting a net discipline.

**The assertions at the end of each model.** A model clamps outside the
range it was fitted over — deliberately, since extrapolating a fitted
curve is how you get a confident wrong answer — and then keeps returning
a plausible number. These say so, once, the first time it happens:

```systemverilog
a_input_domain: assert (in_val >= DOMAIN_LO - DOMAIN_EPS &&
                        in_val <= DOMAIN_HI + DOMAIN_EPS)
```

They check *use*, not correctness — "this model is being driven outside
where it was verified" — and they are silent on every run in this
directory, which is the only way a check stays switched on. Remove them
with `+define+SPICE2RNM_NO_ASSERT`.

**The evidence.** For a summary of the equivalence check performed and
what it concluded, read `equivalence/verdict.txt` — one line per route:
metric, worst point, bar, verdict — and then `result.json`, the full
record that line was taken from. Each case's `result.json` and
`pipeline.txt` are the tool's own record of the run: the fit, the
equivalence verdict, and every warning it raised on the way — including
the measurements behind choices like omitting the AC section.

**How much faster.** Each case's `timing.txt` races the two sides of its
equivalence check against each other: the transistor circuit in ngspice,
and the generated model in xezim, fed the same input over the same stretch
of simulated time. Each side gets one CPU core: ngspice is limited to one
thread, because extra threads can slow it down on a small circuit and make
the model look faster than it is. The file gives both wall-clock times,
split into setup (SPICE reading and setting up its deck, the model
compiling and elaborating) and simulation, and the ratio of the simulation
times: compile first, then time the run, as a simulator is timed in a
commercial flow. Setup is measured on every run (SPICE: the same deck
stopped after its first step; the model: the same design stopped at time
0) and kept in its own columns, with the totals, but the ratio and the
verdict are simulation time only, for every race. `timing.json` keeps
every run behind each figure: setup, simulation and total for each side.

A race also has to be long enough to mean something. Most pairs race on
the stimulus their equivalence check used; three would not: the PLL's loop
filter (one constant current step, about 8 ms of SPICE, less than xezim
takes to start), the PLL's inverters (10-15 ns) and the duty-cycle
corrector (four clock cycles, 8 ns). The PLL's blocks race on what the
demo itself put through them instead: the signal the transistor PLL
recorded at that block over the whole co-simulated lock (2.9 us) — the
charge pump's output current into the filter, and each inverter's input
node inside the ring oscillator — sampled at events, the same events on
both sides. `pll_nocosim` runs no transistor PLL, so its blocks race on
`pll_cosim`'s recording: the same circuits. `dcc2`'s demo runs no larger
system to record from, so it races on its check's own clock made longer
(1,000 cycles, 2 us), its duty swept across the spec's 35-65% input range
and its edges jittered, as the spec's verification notes ask. (`dcc2`'s
model is regenerated, without LLM calls, by a later spice2rnm, 06bba32,
whose slope-port edge form compiles its input handling; its race is on
that model. Everything else is from the stamped revision: see
[`STAMP`](STAMP).) Each file's
notes say which stimulus each race used and why, and for those races how
closely the model's output edges matched SPICE's on it (edge counts, duty
error, edge timing); `harness/race_stim.py` says how each stimulus is read
or built. Each run also records the instructions each side retired
(`/usr/bin/time -l`), beside the wall times. The file says when the result is too close to call, says when the two
sides did not simulate the same length of time, and names every block it
could not race and why. The figures are measured on every
refresh, on the machine and at the revisions named at the bottom of the
file, so none is quoted here: a speed figure copied into prose goes stale
the same way a model does.

## If you already have an RNM library

`lpf2/` and `dcc2/` and `pi/` show the **default** boundary: each emits its
own types package (`*_ms_types_pkg.sv`) declaring a nettype named after the
block. That is right for a team starting fresh and wrong for a team that
already has a library — generated files importing their own
freshly-invented nettype do not join yours, they sit beside it.

So there is a fourth case. [`house_lib/`](house_lib/) is a small
hand-written library standing in for yours: a package declaring
`nettype real ng_anet`, and two models using it.
[`lpf2_house/`](lpf2_house/) is **the same circuit as `lpf2/`**, generated
against it with `--style-from`. Diff the two directories:

```sh
diff -r lpf2 lpf2_house
```

| | `lpf2/` | `lpf2_house/` |
|---|---|---|
| types package | `rc_lpf2_ms_types_pkg.sv` emitted | **not emitted** — `house_lib` already declares the net |
| nets | `rc_lpf2_wire` | `ng_anet` |
| imports | `rc_lpf2_ms_types_pkg::*` | `ng_ams_pkg::*` |
| run script | compiles the generated package | compiles `../house_lib/ng_ams_pkg.sv` (`HOUSE_NET_SRC` override) |
| model ports | plain `real` | `ng_anet` — and the environment instantiates that module, so what is verified is what ships |

**The model file is byte-identical between the two.** So is the
scoreboard. The computing core never changes; `lpf2_house/` simply adds
`rc_lpf2_rnm_ng_anet.sv`, the boundary presenting the house net, which is
the module its testbench drives. Conformance changes the boundary and
nothing else — and
`lpf2_house/run_rc_lpf2_ms.sh` runs from where it sits, against the
library next door, with the same result the default environment gives:
51 DC and 19 AC checks, 0 failed.

A library that uses `wreal` ports rather than a nettype gets the wreal
wrapper emitted unasked instead; measured separately, a library resolving
its net by averaging rather than summing conforms and passes the same way.

Reading a library's conventions is a judgement call, so it is read and
then verified: which of several declared nettypes is the living standard
is often stated only in a comment, and whatever the tool concludes is
re-checked against the file that supposedly shows it before anything uses
it. A claim the file does not support is refused, and the run says so.

## Running the environments yourself

Each case's `run_*.sh` compiles and runs its environment. The scripts
default to `$HOME`-relative tool paths and take overrides from the
environment:

```sh
cd dcc2
XEZIM=/path/to/xezim UVM_MS_LIB=/path/to/uvm-ms bash run_dcc_ms.sh
```

Each script is a single xezim invocation: it compiles and simulates UVM,
the IEEE 1800-2017 §6.6.7 nettypes and the proxy's out-of-module
references together, so there is no separate elaborate step. You need
xezim and the Accellera UVM-MS library, nothing else.

Expected result, from the stamped run:

```
lpf2         dc checks=49 failed=0 | ac checks=15 failed=0
dcc2         dc checks=46 failed=0 | duty checks=14 failed=0 (worst 0.313 pp of 0.500)
pi           phase checks=9 failed=0 (worst 3.26 ps of 6.25 ps)
lpf2_house   dc checks=49 failed=0 | ac checks=15 failed=0   (on the house net)
```

Two notes on those counts. Each environment ends with a
constrained-random tail, so the totals sit a little above the fixed
golden counts (lpf2: 41 DC + 10 AC goldens) and vary between simulators
and runs; `failed=0` is the part that must hold, not the total. And
`dcc2` takes about 15 minutes -- a duty environment samples a
trapezoidal clock hundreds of times per period over many periods. The
runner allows an hour (`WALL_TIMEOUT`, in seconds); if you shorten it
and it fires, the run is cut off *before* the scoreboard reports, which
looks deceptively like a clean pass.

## What is deliberately not here

The run directories also contain characterisation scratch, compiled
simulator objects and DPI shims. Those are build products, not
deliverables, and `refresh.sh` filters them out — what you see here is
what a user would keep.
