# spice2rnm demos

Six walkthroughs of **spice2rnm**, Veylon Systems' netlist-to-verified-model
pipeline for mixed-signal verification -- each built around one circuit and
one question.

| | circuit | what it shows |
|---|---|---|
| `demo_1_lpf.sh` | two-pole RC low-pass | the baseline: verified model in under a minute, holding up on binary data, with a running UVM-MS environment |
| `demo_2_dcc.sh` | duty-cycle corrector | level-dependent dynamics: a block that defeats fixed-response modelling, verified by what it does to duty |
| `demo_3_pi.sh` | phase interpolator | a block with no amplitude transfer at all, verified by phase per code |
| `demo_4a_pll_cosim.sh` | phase-locked loop | three characterisation problems in one netlist, composed and checked against the transistors on the design's own co-simulation testbench |
| `demo_4b_pll_nocosim.sh` | the same PLL | the same circuit with no co-simulation anywhere: operating bands read off the deck and the specification instead of probed, and the loop closed around the customer's RTL in pure SystemVerilog |
| `demo_4c_pll_knob_noise.sh` | the same PLL, noise on the knob | demo 4a with the shake moved from the supply to the loop filter's resistors: the filter model carries that noise, each source is replay-checked, and the loop is checked against the transistors again |
| `demo_7_sparams_bus12.sh` | 6-wire coupled bus, 12-port Touchstone | every one of the 144 S-parameter terms in one SystemVerilog model: the eight n-port rules passed, and the model raced against SPICE on the same circuit |
| `demo_8_load_nets.sh` | one inverter at two fan-outs | load nets (`--nets udn`): each receiver publishes its pin capacitance, the composition the rest, and both instances of the one driver model track ngspice -- needs spice2rnm with load nets (branch `load-sum`) |

Demos 4a and 4b are the same circuit from opposite ends. Demo 4a starts from a
co-simulation that already runs and uses it as the reference. Demo 4b starts
where most designs actually are -- an analog netlist, some RTL, a
specification in English, and nothing wiring them together -- and needs no
bridge, no shared libngspice and no testbench spanning the two halves.

The generated artifacts themselves — models, environments, evidence — are
committed under [`showcase/`](showcase/), and the whitepaper under
[`whitepaper/`](whitepaper/).

## Documentation

[`docs/`](docs/) is the whitepaper split into pages you can read one at a
time, each sitting next to the files it describes. Start with
[`docs/the-problem.md`](docs/the-problem.md) for what this is and what one
command gives you, [`docs/cases/`](docs/cases/) for the five circuits and
their results, or [`docs/README.md`](docs/README.md) for the full index. The
same material as one document is
[`whitepaper/spice2rnm-demos.pdf`](whitepaper/spice2rnm-demos.pdf), 35 pages.

Run one:

```sh
./demo_1_lpf.sh
DEMO_PAUSE=1 ./demo_2_dcc.sh    # pause between acts, for presenting live
```

`DEMO_PAUSE=1` waits for Enter between acts. Everything else runs unattended.

## Demo 7: a 12-port bus from its S-parameters

Demo 7 starts from a Touchstone file alone, with no netlist: a 6-wire
coupled bus measured at both ends, 12 ports, 10 MHz to 50 GHz. One
command fits all 144 terms, makes the model passive, judges it against the
eight n-port rules, and simulates the generated SystemVerilog in xezim
against the exact response. The demo then races that model against SPICE
on the same circuit: a 50-cell coupled RLGC ladder of the same bus in
ngspice, one thread, CPU time of each simulator only, median of three runs
per side.

The bus is **synthetic** (made by `harness/make_bus.py`, constant R, no
G), so the exact answer is known; it is not a measured part. The timings
are the machine's the demo runs on, and the demo prints which. It needs
spice2rnm with the staged energy fix (PR #101, in `master` from
3119eae) and numpy and scipy for `PYTHON` (default `python3`). Expect a
few minutes.

The fit is sensitive to the last digits of its input. The same bus
regenerated on another machine, its data within 3e-13 of the first,
fitted to a slightly different model: 1764 pole-terms against 1746, the
other of the two candidates chosen, circuit B's worst gap 7.65 mV against
8.06 mV. Both passed all eight rules. So the exact numbers vary a little
between machines and maths libraries, and a small difference is not a
regression; what the demo claims is the rule verdicts and the race result.

## What each demo prints is measured

No number in these scripts is quoted from memory. The pipeline output, the fit
coefficients, the equivalence score and the UVM-MS scoreboard summaries are all
read from the run happening in front of you — demo 1's PRBS score is captured
from its own harness and echoed in the summary, and demo 2 greps the generated
`.sv` so the audience reads the coefficients off the actual file.

Expect roughly one minute for demo 1 and three for demo 2. The two PLL demos
are much longer -- most of it measuring the ring's tuning curve one point at
a time -- and each reports how long it took.

## Prerequisites

These are not vendored, and the demos will exit early naming whatever is
missing. Override any path without editing the scripts:

```sh
S2R=/path/to/spice2rnm NGSPICE=/path/to/ngspice XEZIM=/path/to/xezim ./demo_1_lpf.sh
```

| | default | notes |
|---|---|---|
| `S2R` | `~/spice2rnm` | the pipeline (source mode) |
| `SPICE2RNM_BIN` | unset | the compiled customer binary; set, it is used instead of `S2R` (see below) |
| `S2R_SRC` | unset | binary mode only: a source tree for the harness steps that import spice2rnm |
| `NGSPICE` | `~/ngspice-install/bin/ngspice` | stock ngspice; the netlists are PDK-free LEVEL=3 |
| `XEZIM` | `~/xezim/target/release/xezim` | used as both compiler and runtime |

Demo 1's sixth act additionally needs the Accellera UVM-MS library, and a UVM
source tree if yours is not in the default location:

```sh
UVM_MS_LIB=~/uvm_ms_demo/ms ./demo_1_lpf.sh
```

The generated environment runs on xezim in a single invocation --- it compiles
and simulates UVM, the §6.6.7 nettypes and the proxy's out-of-module references
together, so there is no separate elaborate step and no second simulator to
install.

## Running with the customer binary

Every demo, `run_all.sh`, `run_demo.sh` and `showcase/refresh.sh` can run
the compiled spice2rnm from a release bundle
(`spice2rnm-<version>-linux-x86_64.tar.gz`) instead of a source checkout.
One switch decides, and one helper (`harness/s2r_cmd.sh`) applies it
everywhere:

```sh
tar xzf spice2rnm-0.3.0-linux-x86_64.tar.gz
export SPICE2RNM_BIN=$PWD/spice2rnm-0.3.0-linux-x86_64/bin/spice2rnm
NGSPICE=/path/to/ngspice XEZIM=/path/to/xezim ./demo_1_lpf.sh
# or, the same switch as a flag:
./run_all.sh --bin "$SPICE2RNM_BIN"
cd showcase && ./refresh.sh --bin "$SPICE2RNM_BIN"
```

Without `SPICE2RNM_BIN` nothing changes: the demos run
`python3 -m spice2rnm` from `$S2R`, as before.

In binary mode:

- **Which spice2rnm** is logged at the start (the binary's path and
  `--version` line), then every spice2rnm command line with its exit code
  and seconds. Each run directory gets `s2r_invocations.jsonl` with the
  same, and `manifest.json` records `spice2rnm_run` (binary + version)
  and the revision the binary names; `STAMP` records the `--version` line
  instead of a git revision.
- **A run from another spice2rnm is not curated.** `run_all.sh` does not
  make the udn PLL (`./demo_4a_pll_cosim.sh --nets udn`) or
  `pll_nocosim` (`./demo_4b_pll_nocosim.sh`), so `refresh.sh` would
  otherwise publish whatever run of theirs is lying around. It compares
  each case's `manifest.json` `spice2rnm_run.version` with the binary's
  `--version` line and stops, naming the case, before copying anything;
  `S2R_ALLOW_STALE=1` overrides.
- **The simulators** are the customer's own: `NGSPICE`/`XEZIM` as for
  source mode. They are also exported as `SPICE2RNM_NGSPICE` and
  `SPICE2RNM_XEZIM` for the steps that pass no `--xezim-bin`.
- **The simulators must be installed where they were configured.** An
  ngspice moved away from its build prefix still runs but loads no XSPICE
  code models (it cannot find its `spinit`), and the PLL's charge-pump
  characterisation then fails as "state 00 produced no I(V) data". The
  helper checks for this at start-up and says so; set `SPICE_LIB_DIR` to
  the install's `share/ngspice` if it has moved.
- **The co-simulation demos (4a, 4c)** use the bundle's own bridge,
  `lib/ams_bridge.so`, when it defines every DPI-C function
  `rtl/pll/tb_pll.sv` imports, and otherwise fall back to
  `$COSIM/ams_bridge.so` (ams-cosim's `build.sh`), saying which and why;
  `BRIDGE=...` always wins. 0.3.0's bridge defines all of them. The
  0.2.0 bundle's bridge has no `ams_write_raw`, so with it the golden
  co-simulation stops on "DPI import 'ams_write_raw__dpi' has no
  implementation"; build ams-cosim's bridge against the same shared
  libngspice. Either needs a
  shared libngspice (`NGLIB`, ngspice built with `--with-ngshared`).
- **Harness steps that import spice2rnm's internals** cannot be served by
  a binary: demo 7's bus maker and race (`harness/make_bus.py`,
  `race_w.py`), demo 8's composition check, and the recorded-stimulus
  races in `harness/sim_race.py`. Give them a source tree of the same
  revision with `S2R_SRC=DIR` (or `--s2r-src DIR`); without one each is
  skipped and the reason is logged (demo 7 then runs nothing, and says
  so; a race that needed it is written down as NOT TIMED).
- **Claude options** (`--llm-*`, `--spec`, `--style-from`,
  `--draft-integration`) need `SPICE2RNM_LLM_PYTHON`, a Python with
  Anthropic's client, plus credentials (see the bundle's README). A demo
  that passes one without `SPICE2RNM_LLM_PYTHON` stops before running and
  names it.

**No Claude:** `--no-llm` (or `S2R_NO_LLM=1`) drops every Claude option
from every spice2rnm command, in either mode, and says so in the log and
the manifest (`llm.dropped_options`). Without it, and without credentials,
spice2rnm's own Claude steps fail safe (the block-function advisor keeps
the chirp and the rms metric; a spec's model-read fields are ignored, its
operating-conditions table is still read) and no call is made. Some
demos come out differently without the advisor: see `docs/` and the
per-case notes in `showcase/`.

## Your own netlist, spec and flags

`run_demo.sh` runs the same pipeline as the showcase on any input --
generate, the model's own checks (spice2rnm's equivalence verdict and the
UVM-MS environment it emitted, run), an optional race against SPICE, and a
manifest:

```sh
./run_demo.sh --netlist my_block.cir
./run_demo.sh --netlist my_block.cir --spec my_block_spec.md --race
./run_demo.sh --bin "$SPICE2RNM_BIN" --no-llm --netlist ctle.cir \
    -- --output-node outp --nets udn          # flags after -- go to spice2rnm
./run_demo.sh --preset dcc2                   # demo 2's inputs and flags
```

It adds the showcase's own flags (`--llm-block-function --emit-uvm-ms
--emit-assertions`; `--no-defaults` drops them) and writes to
`~/s2r_runs/direct/<name>` (`--out`, `--name`). `--race` times ngspice
against the model on the equivalence check's own stimulus, for a
single-block run on the waveform route (`harness/sim_race.py direct`).
At the end it prints a summary from the manifest: which spice2rnm, the
command, Claude calls and tokens, each block's form and verdict, each
environment's checks, and anything skipped. `./run_demo.sh --help` lists
every option.

## Layout

```
demo_1_lpf.sh  demo_2_dcc.sh  demo_3_pi.sh
demo_4a_pll_cosim.sh  demo_4b_pll_nocosim.sh  demo_4c_pll_knob_noise.sh
demo_7_sparams_bus12.sh  demo_8_load_nets.sh
run_all.sh       demos 1-4a and 7, with a summary of each one's numbers
run_demo.sh      the showcase pipeline on any netlist/spec/flags
netlists/
  rc_lpf2.cir    the two-pole filter: demo 1's input
  dcc.cir        the duty-cycle corrector: demo 2
  pi_therm.cir   the phase interpolator: demo 3
  pll_analog.cir the PLL deck demos 4 and 4b run -- ams-cosim's example
                 plus the 20 mV supply-noise card it is run with
  pll_analog_knob.cir  demo 4c's deck: the same PLL, quiet supply,
                 thermal noise (1000x, a stress case) on the loop
                 filter's three resistors
rtl/
  pll/           the PLL's digital half: pfd.sv and divn.sv, the RTL
                 both PLL demos instantiate, and tb_pll.sv, the
                 co-simulation testbench demo 4a runs as its golden
harness/
  s2r_cmd.sh     how spice2rnm is invoked, sourced by every script above:
                 source tree or customer binary, --no-llm, logging
  prbs_vcd.py    PRBS through the LPF model, scored and dumped to VCD
  demo_dcc.py    threshold sweep -> the corrector's actuator characteristic
  dcc_vcd.py     clock in / clock out, SPICE and model on one set of axes
  demo_pi.py     per-code phase measurement across the interpolator
  wave_bundle.py a run's waveforms for someone else: pictures, zoomable
                 pages, .fst + GTKWave layouts (demo 1 calls it)
  wave_page.py   the zoomable page: data inside, nothing to install
  uvm_wave.py    act 6's UVM-MS run re-run with a recording, drawn with
                 every scoreboard check (about 2 minutes)
  pll_wave.py    demo 4b's PLL loop re-run with a recording, plus its
                 inverters and loop filter, circuit vs model
  jitter_figs.py the loop page's jitter histogram and phase-noise chart,
                 from the recorded edge times
  uvm_phase_split.py  separates the AC phase checks' built-in offset
                 from the model's own phase error
  make_bus.py    a synthetic W-wire coupled bus as a 2W-port
                 Touchstone file (demo 7's input)
  nport_summary.py  an n-port fit's sizes, energy fix and rules,
                 read from its log and verdict (demo 7)
  race_w.py      the speed race: the bus model in xezim against an
                 RLGC ladder of the same bus in ngspice (demo 7)
  manifest.py    every demo's record: <out>/manifest.json (commits,
                 argv, net mode, each block's form and why, verdicts,
                 UVM-MS check counts and coverage, wall time), written
                 however the demo ends; `manifest.py compare A B` diffs
                 two runs without rerunning either
specs/
  rc_lpf2_spec.md  the filter's specification, in English
  dcc_spec.md      the duty-cycle corrector's -- demo 2 reads it
  pll_spec.md      the PLL's -- demo 4b's third input
```

The harness scripts write under `~/s2r_runs/` and are called by the demos
through `$HARNESS`, so the tree relocates as a unit.

## Waveforms

The quickest look needs nothing installed. Open a page and drag across the
plot to zoom in:

- [PRBS7 at 160 Mb/s through the two-pole filter](https://vrajeshprakhya.github.io/spice2rnm-demos/lpf2/lpf2_prbs.html)
- [the pipeline's own sweep with a chirp on top](https://vrajeshprakhya.github.io/spice2rnm-demos/lpf2/lpf2_chirp.html)
- [the UVM-MS run (demo 1, act 6), every scoreboard check on the waveform](https://vrajeshprakhya.github.io/spice2rnm-demos/lpf2/lpf2_uvm.html)

The first two overlay the circuit (ngspice) and the generated model (xezim)
with their difference underneath. The third draws the verification run:
what the UVM-MS environment drove into the model, what came out, and at
each check what ngspice says the reading should be. Every page carries
every point its run wrote.
The same pages are committed in
[`showcase/lpf2/waveforms/`](showcase/lpf2/waveforms/) beside still
pictures of them, explained in
[the filter's case study](docs/cases/01-two-pole-filter.md#waveforms-worth-opening).

Demo 4b's PLL, where the loop runs on models and RTL alone:

- [the whole loop holding lock](https://vrajeshprakhya.github.io/spice2rnm-demos/pll_nocosim/pll_nocosim_loop.html):
  the control voltage, the oscillator's rate cycle by cycle (with the
  jitter the netlist's supply noise puts on it), the charge pump, the
  phase detector's pulses, the reference against the divided clock;
  under them, how long each oscillator cycle lasts (a histogram) and its
  phase noise, slow wander to fast, against the oscillator left alone
- its blocks, circuit against model:
  [inverter inv1](https://vrajeshprakhya.github.io/spice2rnm-demos/pll_nocosim/pll_nocosim_inv1.html),
  [inverter inv2](https://vrajeshprakhya.github.io/spice2rnm-demos/pll_nocosim/pll_nocosim_inv2.html),
  [the loop filter](https://vrajeshprakhya.github.io/spice2rnm-demos/pll_nocosim/pll_nocosim_lpfilt.html)

These are committed in
[`showcase/pll_nocosim/waveforms/`](showcase/pll_nocosim/waveforms/) and
rebuilt on every refresh by `harness/pll_wave.py`.

Demo 1 ends by building all of this, plus waveform files (`.fst`) and
GTKWave layouts that open them already drawn as curves, in a folder you can
hand to someone, `~/s2r_runs/lpf2_wave/`:

```sh
cd ~/s2r_runs/lpf2_wave && gtkwave lpf2_prbs.fst lpf2_prbs.gtkw
```

The PRBS `.fst` is small enough to sit in the showcase; the chirp's (7 MB)
is on the [Releases page](https://github.com/vrajeshprakhya/spice2rnm-demos/releases)
with the rest of the folder. The other demos do not build such a folder
yet.

The raw dumps are still written, for debugging:

```sh
gtkwave ~/s2r_runs/lpf2_vcd/tb_prbs.vcd
gtkwave ~/s2r_runs/dcc2_vcd/tb_dcc.vcd
```

In those, reals render as decimal numbers until you tell GTKWave otherwise.
For each of `spice_ref`, `out_val` and `err`: right-click → Data Format →
Analog → Interpolated.
