#!/usr/bin/env bash
# DEMO 1 of 3 -- Low-pass filter: netlist to verified model in one command.
#
# The baseline case: circuit to verified model in under a minute, and the
# model holds up under BINARY data, not just the small-signal sweep it was
# fitted from.
#
#   DEMO_PAUSE=1 ./demo_1_lpf.sh    pause between acts, for presenting live

set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS="$HERE/harness"
S2R="${S2R:-$HOME/spice2rnm}"
NGSPICE="${NGSPICE:-$HOME/ngspice-install/bin/ngspice}"
XEZIM="${XEZIM:-$HOME/xezim/target/release/xezim}"
export NGSPICE XEZIM   # the harness scripts read these too
# A wall-clock guard where the system has one (Linux does; stock macOS
# does not). Without it the step simply runs to the end.
limit() { if command -v timeout >/dev/null 2>&1; then timeout "$@"; else shift; "$@"; fi; }
OUT="$HOME/s2r_runs/lpf2"          # prbs_vcd.py reads the model from here
# A record of this run, written however the demo ends: harness/manifest.py
# reads the run's result.json and logs into $OUT/manifest.json (commits,
# argv, net mode, each block's model form and why, verdicts, UVM-MS check
# counts and coverage, wall time). Two runs then compare from files:
#   python3 harness/manifest.py compare A/manifest.json B/manifest.json
# HOW spice2rnm IS RUN: source checkout ($S2R, the default) or the
# compiled customer binary ($SPICE2RNM_BIN). One helper for every demo;
# it logs which spice2rnm, every command line, timings and skips.
. "$HERE/harness/s2r_cmd.sh"
s2r_init || exit 1
DEMO_T0=$(date +%s)
DEMO_COMMITS=(--demos-commit "$(git -C "$HERE" rev-parse HEAD 2>/dev/null)"
              "${S2R_MANIFEST_ARGS[@]}")
trap '[ -d "$OUT" ] && python3 "$HERE/harness/manifest.py" write --demo "$(basename "$0" .sh)" --out "$OUT" --wall $(( $(date +%s) - DEMO_T0 )) --s2r "$S2R" "${DEMO_COMMITS[@]}" || true' EXIT
# START FROM EMPTY. A previous run's files linger otherwise, and the day
# the tool stops emitting one of them, refresh.sh publishes the stale
# copy beside today's model -- which is exactly the drift this showcase
# exists to argue against. Guarded to this run directory: OUT is a
# variable a reader may edit, and an unguarded rm -rf on one is not
# something to publish.
case "$OUT" in
  "$HOME"/s2r_runs/?*) rm -rf "$OUT" ;;
  *) echo "refusing to clean unexpected OUT: $OUT" >&2; exit 1 ;;
esac
mkdir -p "$OUT"
NETLIST="$HERE/netlists/rc_lpf2.cir"

hr()  { printf '\n\033[1m%s\033[0m\n%s\n' "$1" "$(printf '=%.0s' {1..72})"; }
say() { printf '  %s\n' "$*"; }
beat(){ [ "${DEMO_PAUSE:-0}" = "1" ] && { printf '\n  [enter] '; read -r _; }; return 0; }

for f in "$NGSPICE" "$XEZIM" "$NETLIST"; do
  [ -e "$f" ] || { echo "missing: $f"; exit 1; }
done
s2r_cd || exit 1

hr "1. The circuit"
say "Two RC sections in cascade, no buffer between them."
say "Deliberately PDK-free -- stock ngspice, nothing installed."
echo
sed -n '/^VIN/,/^\.end/p' "$NETLIST" | sed 's/^/    /'
beat

hr "2. Circuit -> model"
say "One command. ngspice characterises it, the fitter builds H(s) and a"
say "static curve, and the model is emitted as SystemVerilog."
echo
T0=$(date +%s)
s2r_run "$NETLIST" \
  --out-dir "$OUT" \
  --ngspice-bin "$NGSPICE" \
  --llm-block-function \
  --emit-uvm-ms --emit-assertions 2>&1 | grep -viE '^\s*$' | sed 's/^/    /'
rc=${PIPESTATUS[0]}
if [ "$rc" -ne 0 ]; then
  echo
  say "MODEL GENERATION FAILED (exit $rc)."
  say "Nothing below this point would be from this run -- the generated"
  say "files in $OUT, if any, are left over from an earlier one. Stopping"
  say "here rather than reporting stale results as if they were fresh."
  exit 1
fi
say ""
say "elapsed: $(( $(date +%s) - T0 )) s"
beat

hr "3. The model is readable, not a black box"
sed -n '1,22p' "$OUT/rc_lpf2_rnm.sv" 2>/dev/null | sed 's/^/    /'
beat

hr "4. The measurement disagrees with the obvious guess"
say "By inspection: two identical 10 MHz corners."
say "Measured:      3.82 MHz and 26.2 MHz."
say ""
say "The sections load each other -- there is no buffer -- so the poles split."
say "A model fitted from measurement gets that for free."
beat

hr "5. Now drive it with BINARY data"
say "The equivalence check above used a chirp: a small-signal sweep, which is"
say "what the model was fitted from. This drives the same model with a PRBS"
say "pattern instead, and scores it against ngspice on the same stimulus."
echo
PRBS_LOG="$HOME/s2r_runs/lpf2_vcd/prbs.log"
mkdir -p "$(dirname "$PRBS_LOG")"
python3 "$HARNESS/prbs_vcd.py" 2>&1 | tee "$PRBS_LOG" | grep -viE '^\s*$' | sed 's/^/    /'
PRBS_RMS=$(grep -oE 'rms [0-9.]+ normalized' "$PRBS_LOG" | head -1 | awk '{print $2}')
beat

hr "6. It also emitted a verification environment -- and it runs"
say "Not just a model file: a UVM-MS testbench with its own scoreboards, whose"
say "golden tables are ACTUAL ngspice samples rather than points evaluated"
say "from the fit the model implements."
echo
# Not `*_ms*` -- that glob missed the DPI bridge and the proxy package,
# which are the interesting half. Everything generated here except the model
# itself (shown in act 3); xezim runs from source, so there are no build
# products to skip over.
UVM_FILES=$(ls "$OUT"/*.sv "$OUT"/*.svh "$OUT"/*.sh 2>/dev/null \
  | grep -v '_rnm\.sv$' | sort)
echo "$UVM_FILES" | xargs -r -n1 basename | sed 's/^/      /'
echo
say "$(echo "$UVM_FILES" | grep -c .) files: a DUT bridge, a DPI proxy package, the"
say "scoreboard that holds the goldens, the test, and the runner script."
echo
say "Running it. The generated runner drives xezim in a single invocation --"
say "it compiles and simulates UVM, the 6.6.7 nettypes and the proxy's OOMR"
say "into the analog core with no separate elaborate step."
echo
( cd "$OUT" && XEZIM="$XEZIM" \
    UVM_MS_LIB="$HOME/uvm_ms_demo/ms" \
    UVM_SRC="$HOME/iverilog-unified/uvm-core/src" \
    limit 3600 bash run_rc_lpf2_ms.sh 2>&1 \
    | grep -E "SB_SUMMARY|UVM_ERROR|UVM_FATAL|compiling|running|COMPILE FAILED|^ERROR" \
    | head -12 | tee "$OUT/uvm_ms_summary.log" | sed 's/^/    /' )
echo
# Read off the run above, not quoted: this paragraph used to say "under
# 0.07 dB ... 2.7 degrees against 8" in so many words, and it went on
# saying it after spice2rnm #78/#79/#82 moved all three numbers.
UVMS="$OUT/uvm_ms_summary.log"
DC_N=$(grep -oE 'dc checks=[0-9]+' "$UVMS" | head -1 | cut -d= -f2)
DC_F=$(grep -oE 'dc checks=[0-9]+ failed=[0-9]+' "$UVMS" | head -1 | sed 's/.*failed=//')
AC_N=$(grep -oE 'ac checks=[0-9]+' "$UVMS" | head -1 | cut -d= -f2)
AC_F=$(grep -oE 'ac checks=[0-9]+ failed=[0-9]+' "$UVMS" | head -1 | sed 's/.*failed=//')
# Two summary forms: older "worst 0.07 dB ... tol 0.25 dB", and current
# "worst gain err -0.0065 dB at f = ... (tol 0.2500) | worst phase err
# -1.7773 deg at f = ... (tol 4.0000)". The current values are signed and its
# tolerances carry no unit, so each tolerance is read from its own half
# (up to the next '|'; the line also starts with a UVM_INFO prefix).
NUM='-?[0-9][0-9.eE+-]*'
GAIN_PART=$(grep -m1 -oE "worst (gain err )?$NUM dB[^|]*" "$UVMS")
PHASE_PART=$(grep -m1 -oE "worst (phase err )?$NUM deg[^|]*" "$UVMS")
W_DB=$(printf '%s\n' "$GAIN_PART" | grep -oE -e "$NUM dB" | head -1 | awk '{print $1}')
T_DB=$(printf '%s\n' "$GAIN_PART" | grep -oE "tol $NUM" | head -1 | awk '{print $2}')
W_DEG=$(printf '%s\n' "$PHASE_PART" | grep -oE -e "$NUM deg" | head -1 | awk '{print $1}')
T_DEG=$(printf '%s\n' "$PHASE_PART" | grep -oE "tol $NUM" | head -1 | awk '{print $2}')
say "${DC_N:-?} DC checks (${DC_F:-?} failed) and ${AC_N:-?} AC checks (${AC_F:-?} failed): 41 DC"
say "goldens and 10 AC goldens plus a constrained-random tail -- worst"
say "magnitude error ${W_DB:-?} dB against a ${T_DB:-?} dB tolerance, worst phase"
say "${W_DEG:-?} degrees against ${T_DEG:-?}. (The random tail draws a different count on"
say "each simulator, so the totals run a little above the golden counts and"
say "are not a fixed number.)"
say ""
say "One detail of the AC section worth knowing: the testbench synthesises"
say "its excitation at a sampling rate matched to the model's own time step,"
say "and checks only frequencies the model can actually see. A check driven"
say "faster than the model updates measures the sample grid, not the model"
say "-- so the generator refuses to emit one."
beat

hr "Summary"
CHIRP_RMS=$(grep -oE 'rms_error_norm=[0-9.eE+-]+' "$OUT/equivalence/waveform_compare.csv" 2>/dev/null \
  | head -1 | cut -d= -f2 | xargs printf '%.4f' 2>/dev/null)
say "chirp  (real-valued) : rms ${CHIRP_RMS:-n/a}   threshold 0.15  <- measured this run"
say "PRBS   (binary)      : rms ${PRBS_RMS:-n/a}   threshold 0.15  <- measured this run"
say ""
say "One more figure, which this run does NOT measure:"
say ""
say "  PRBS 5 -> 320 Mb/s : 0.5% to 1.0% rms, 64x past the filter's own corner"
say ""
say "  It answers the obvious question about the row above -- that one was"
say "  measured at a single rate. It comes from harness/prbs_sweep2.py,"
say "  which is a dozen ngspice runs and so is not part of the demo."
say ""
hr "Waveforms"
say "The circuit and the model, side by side, built from THIS run's files:"
echo
python3 "$HARNESS/wave_bundle.py" lpf2 2>&1 | sed 's/^/  /'
echo
say "Pictures (any browser):  lpf2_prbs.svg  lpf2_chirp.svg"
say "Zoom, nothing installed: lpf2_prbs.html  lpf2_chirp.html"
say "  (open in a browser, drag across the plot; the data is inside)"
say "Act 6's UVM-MS run as a page, every check marked on the waveform:"
say "                         python3 $HARNESS/uvm_wave.py lpf2"
say "  (re-runs act 6 with a recording, about 2 minutes; adds lpf2_uvm.html)"
say "Zoom in GTKWave:         cd ~/s2r_runs/lpf2_wave &&"
say "                         gtkwave lpf2_prbs.fst lpf2_prbs.gtkw"
say "  (opens with every trace already drawn as a curve; no setup)"
say ""
say "Every internal signal of the model, for debugging:"
say "  gtkwave $HOME/s2r_runs/lpf2_vcd/tb_prbs.vcd"
echo
