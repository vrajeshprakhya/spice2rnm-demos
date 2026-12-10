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
| [`pll_nocosim/`](pll_nocosim/) | the same PLL | the same netlist with **no SPICE in the loop**: bands off the deck and the specification, and the loop closed around the customer's RTL in pure SystemVerilog |
| [`ctle_sparams/`](ctle_sparams/) | CTLE equaliser | **S-parameters**: the differential transmission SDD21 measured from the transistors and from the shipped model, compared — with the port match and the mode conversion measured and reported as *not modelled* |
| [`ctle_sparams_house/`](ctle_sparams_house/) | the CTLE again | the same S-parameter run against the same library: the one-way SDD21 model on the house's `ng_anet` instead of `wreal` — see below |

`ctle_sparams/` is the only case here whose deliverable is a
**measurement rather than a model**, and the only one that states in its
own verdict what it does not cover.

Both sides of its comparison are simulations. SDD21 of the circuit comes
from ngspice's `.sp` analysis with four RF ports on the deck; SDD21 of
the model comes from driving the generated SystemVerilog with a sine at
each frequency and reading its amplitude and phase back out by I/Q
demodulation — never from evaluating the fitted equation, which would
describe the fit rather than the file that ships. The two decks are the
same netlist under the same ports, built by one function, so the
comparison does not rest on two code paths having agreed about what the
terminations were.

What it does not claim is in `verdict.txt` next to what it does: the
input match, the output match and both mode-conversion terms are
measured from the transistors and printed, because an S-parameter port
carries two travelling waves and a real-number net carries one value per
tick, so a reflection coefficient has nowhere to live in it. The bars
cover the whole measured sweep, up to 10 GHz: the model's integration
step is sized from those bars, so ten of its steps fit in every period
it is judged at.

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
uncheckable here. [`run_uvm_ms.sh`](run_uvm_ms.sh) runs all eight and
saves each one's output under [`uvm_ms_runs/`](uvm_ms_runs/), with a
`SUMMARY.txt` per case. All eight reached the simulator's own `$finish`
with **no UVM errors**:

| environment | simulator time | what its own scoreboard said |
|---|--:|---|
| [`pll_cosim/cosim`](uvm_ms_runs/pll_cosim/cosim.log) | 124.5 s | system checks 5, 0 failed, 1 inconclusive, over 116,012 boundary crossings; and 12.7022 ps rms period jitter over 1151 periods, mean 2.500770 ns |
| [`pll_cosim/ro_vco`](uvm_ms_runs/pll_cosim/ro_vco.log) | 325.4 s | 16 breakpoint and 4 held-out checks, 0 failed, worst 0.003%; 10 points outside the measured band reported, worst 5.348% |
| [`pll_cosim/inv1`](uvm_ms_runs/pll_cosim/inv1.log), [`inv2`](uvm_ms_runs/pll_cosim/inv2.log) | 8.7 s, 8.4 s | 54 DC checks each, 0 failed, worst error 1 uV against a 6.6 mV tolerance |
| [`pll_nocosim/rtl_loop`](uvm_ms_runs/pll_nocosim/rtl_loop.log) | 251.8 s | rate, control-window, tuning-curve and finite checks, 3 each, 0 failed -- and its own closing line that no transistors were simulated, so a loop settling plausibly and wrongly passes all of them |
| [`pll_nocosim/ro_vco`](uvm_ms_runs/pll_nocosim/ro_vco.log) | 161.1 s | 15 breakpoint and 5 held-out checks, 0 failed, worst 0.024% |
| [`pll_nocosim/inv1`](uvm_ms_runs/pll_nocosim/inv1.log), [`inv2`](uvm_ms_runs/pll_nocosim/inv2.log) | 4.0 s, 87.1 s | 54 DC checks each, 0 failed |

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
                              both wall-clock times and the ratio
```

### Where each example actually lives

| Looking for | Open |
|---|---|
| a model with **wreal** ports | [`lpf2/rc_lpf2_rnm.sv`](lpf2/rc_lpf2_rnm.sv) — what `--model-ports wreal` emits, and the default here |
| a model with plain **`real`** ports | [`lpf2_house/rc_lpf2_rnm.sv`](lpf2_house/rc_lpf2_rnm.sv) |
| a model with **UDN** ports, on a library's own nettype | [`lpf2_house/rc_lpf2_rnm_ng_anet.sv`](lpf2_house/rc_lpf2_rnm_ng_anet.sv) |
| an **S-parameter** model with **UDN** ports, on a library's own nettype | [`ctle_sparams_house/ctle_sp_ports_rnm_ng_anet.sv`](ctle_sparams_house/ctle_sp_ports_rnm_ng_anet.sv) |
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
the model look faster than it is. The file gives both wall-clock times and
the ratio, says when the result is too close to call, says when the two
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

The CTLE joins the same library the same way.
[`ctle_sparams_house/`](ctle_sparams_house/) is demo 5's S-parameter run
again, with `--style-from house_lib --model-ports house`. Its verdict
is the same as `ctle_sparams/`'s. The core differs only in its ports
(`real` here, `wreal` there), and
`ctle_sp_ports_rnm_ng_anet.sv` presents it on `ng_anet`. The refresh
compiles that boundary against `house_lib/ng_ams_pkg.sv` before
publishing it.

It is still the **one-way SDD21 model**, not the n-port model
`bus12_sparams/` uses, and that is deliberate. A UDN n-port carries
every S-term on summing nets, so energy flows both ways, which is
right for a passive, reciprocal interconnect. The CTLE is an
amplifier. Its file is not reciprocal (|S<sub>ij</sub> − S<sub>ji</sub>|
reaches 0.37) and its ports are not on one reference impedance
(50/50/1000/1000 Ω), so spice2rnm refuses `--touchstone-model nport`
for it. What the house net changes is how the model *connects*, not
what it models: port match and mode conversion are still measured and
reported, not modelled.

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
