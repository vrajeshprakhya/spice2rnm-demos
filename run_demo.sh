#!/usr/bin/env bash
# Run the showcase pipeline on ANY netlist: generate the model, run the
# model's own checks (spice2rnm's equivalence verdict and the UVM-MS
# environment it emitted), optionally race SPICE against the model, and
# collect a manifest -- with the source tree or the customer binary.
#
#   ./run_demo.sh --netlist FILE [--spec FILE] [options] [-- spice2rnm flags...]
#   ./run_demo.sh --preset lpf2|dcc2|pi [options] [-- more spice2rnm flags...]
#
# How spice2rnm is run (harness/s2r_cmd.sh):
#   --bin PATH        the compiled spice2rnm, e.g. the customer bundle's
#                     bin/spice2rnm (same as SPICE2RNM_BIN=PATH). Without
#                     it: the source tree $S2R (default ~/spice2rnm).
#   --s2r-src DIR     a source tree for harness steps that import spice2rnm
#                     internals, in binary mode (same as S2R_SRC=DIR)
#   --no-llm          drop every option that calls Claude (--llm-*, --spec,
#                     --style-from, --draft-integration); said so in the
#                     log and the manifest (same as S2R_NO_LLM=1)
#
# What runs:
#   --name NAME       run name (default: the netlist's basename, or the preset)
#   --out DIR         run directory (default ~/s2r_runs/direct/NAME; emptied
#                     first, and only if it is under ~/s2r_runs/)
#   --no-defaults     do not add the showcase's own flags
#                     (--llm-block-function --emit-uvm-ms --emit-assertions)
#   --no-uvm          generate, but do not run the emitted UVM-MS environment
#   --race            race ngspice against the model on the equivalence
#                     check's own stimulus (harness/sim_race.py direct;
#                     single-block runs on the waveform route)
#   everything after --  passed to spice2rnm as given
#
# Presets are the inputs and flags demos 1-3 use, so a showcase case can be
# re-run through this same pipeline:
#   lpf2  netlists/rc_lpf2.cir
#   dcc2  netlists/dcc.cir --spec specs/dcc_spec.md
#   pi    netlists/pi_therm.cir --output-node vout --code-map thermometer:8
#         --code-period 2e-9
#
# Simulators: NGSPICE and XEZIM (paths), UVM_MS_LIB and UVM_SRC for the
# environments, as the demos use them.
#
# Results: OUT/ holds the model and everything spice2rnm wrote, plus
#   pipeline.txt         spice2rnm's output
#   run_demo.log         every command line, timing and skip, timestamped
#   uvm_ms_<env>.log     each emitted environment's run
#   race/timing.txt      the race (--race)
#   manifest.json        harness/manifest.py's record of all of it
# Exit: spice2rnm's own exit code if generation failed, 3 if an emitted
# environment reported a failure, else 0.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS="$HERE/harness"

NETLIST="" SPEC="" PRESET="" NAME="" OUTDIR="" DEFAULTS=1 RUN_UVM=1 RACE=0
EXTRA=()
usage() { sed -n '2,/^set -u/p' "$0" | sed 's/^# \{0,1\}//; /^set -u/d'; }
while [ $# -gt 0 ]; do
  case "$1" in
    --netlist)     NETLIST="${2:-}"; shift 2 ;;
    --spec)        SPEC="${2:-}"; shift 2 ;;
    --preset)      PRESET="${2:-}"; shift 2 ;;
    --name)        NAME="${2:-}"; shift 2 ;;
    --out)         OUTDIR="${2:-}"; shift 2 ;;
    --bin)         export SPICE2RNM_BIN="${2:-}"; shift 2 ;;
    --s2r-src)     export S2R_SRC="${2:-}"; shift 2 ;;
    --no-llm)      export S2R_NO_LLM=1; shift ;;
    --no-defaults) DEFAULTS=0; shift ;;
    --no-uvm)      RUN_UVM=0; shift ;;
    --race)        RACE=1; shift ;;
    -h|--help)     usage; exit 0 ;;
    --)            shift; EXTRA=("$@"); break ;;
    *) echo "run_demo.sh: unknown argument: $1 (spice2rnm flags go after --; --help)" >&2; exit 2 ;;
  esac
done

UVM_MS_LIB="${UVM_MS_LIB:-$HOME/uvm_ms_demo/ms}"
UVM_SRC="${UVM_SRC:-$HOME/iverilog-unified/uvm-core/src}"
export UVM_SRC UVM_MS_LIB

PRESET_ARGS=()
case "$PRESET" in
  "") ;;
  lpf2) NETLIST="${NETLIST:-$HERE/netlists/rc_lpf2.cir}" ;;
  dcc2) NETLIST="${NETLIST:-$HERE/netlists/dcc.cir}"
        SPEC="${SPEC:-$HERE/specs/dcc_spec.md}" ;;
  pi)   NETLIST="${NETLIST:-$HERE/netlists/pi_therm.cir}"
        PRESET_ARGS=(--output-node vout --code-map thermometer:8
                     --code-period 2e-9 --uvm-ms-lib "$UVM_MS_LIB") ;;
  *) echo "run_demo.sh: unknown preset '$PRESET' (lpf2, dcc2, pi)" >&2; exit 2 ;;
esac
[ -n "$NETLIST" ] || { echo "run_demo.sh: --netlist FILE or --preset NAME is required (--help)" >&2; exit 2; }
[ -f "$NETLIST" ] || { echo "run_demo.sh: no such netlist: $NETLIST" >&2; exit 2; }
[ -z "$SPEC" ] || [ -f "$SPEC" ] || { echo "run_demo.sh: no such spec: $SPEC" >&2; exit 2; }
NETLIST="$(cd "$(dirname "$NETLIST")" && pwd)/$(basename "$NETLIST")"
[ -z "$SPEC" ] || SPEC="$(cd "$(dirname "$SPEC")" && pwd)/$(basename "$SPEC")"

NAME="${NAME:-${PRESET:-$(basename "${NETLIST%.*}")}}"
OUT="${OUTDIR:-$HOME/s2r_runs/direct/$NAME}"
case "$OUT" in /*) ;; *) OUT="$(pwd)/$OUT" ;; esac
NGSPICE="${NGSPICE:-$HOME/ngspice-install/bin/ngspice}"
XEZIM="${XEZIM:-$HOME/xezim/target/release/xezim}"
export NGSPICE XEZIM

# Start from empty, guarded to the runs tree (OUT is an argument a reader
# may mistype, and an unguarded rm -rf on one is not something to publish).
if [ -e "$OUT" ]; then
  case "$OUT" in
    "$HOME"/s2r_runs/?*) rm -rf "$OUT" ;;
    *) echo "run_demo.sh: $OUT exists and is not under ~/s2r_runs/; refusing to empty it" >&2; exit 2 ;;
  esac
fi
mkdir -p "$OUT"
export S2R_LOG_FILE="$OUT/run_demo.log"
export S2R_SKIPS_FILE="$OUT/skips.tsv"
. "$HARNESS/s2r_cmd.sh"
s2r_init || exit 1
T_START=$(date +%s)

# However this ends, write the manifest and print its summary.
finish() {
  local wall=$(( $(date +%s) - T_START ))
  python3 "$HARNESS/manifest.py" write --demo "run_demo:$NAME" --out "$OUT" \
    --wall "$wall" --s2r "${S2R:-$HOME/spice2rnm}" \
    --demos-commit "$(git -C "$HERE" rev-parse HEAD 2>/dev/null)" \
    "${S2R_MANIFEST_ARGS[@]}" >/dev/null 2>&1 \
    || s2r_log "manifest.py write failed"
  echo
  echo "== $NAME: summary"
  [ -f "$OUT/manifest.json" ] && python3 "$HARNESS/manifest.py" summary "$OUT/manifest.json"
  echo "  run dir     : $OUT"
  s2r_log "run_demo.sh $NAME finished in ${wall} s"
}
trap finish EXIT

s2r_log "run_demo.sh $NAME: netlist $NETLIST${SPEC:+, spec $SPEC}${PRESET:+ (preset $PRESET)}"
s2r_log "  ngspice $NGSPICE ($("$NGSPICE" -v 2>&1 | grep -oE 'ngspice-[0-9]+' | head -1))"
s2r_log "  xezim   $XEZIM ($("$XEZIM" --version 2>&1 | grep -E '^(xezim version|git )' | tr '\n' ' '))"
for f in "$NGSPICE" "$XEZIM"; do
  [ -x "$f" ] || { s2r_log "missing simulator: $f (set NGSPICE / XEZIM)"; exit 1; }
done

# ---------------------------------------------------------------- generate
ARGS=("$NETLIST" --out-dir "$OUT" --ngspice-bin "$NGSPICE" --xezim-bin "$XEZIM")
[ -n "$SPEC" ] && ARGS+=(--spec "$SPEC")
[ "$DEFAULTS" = 1 ] && ARGS+=(--llm-block-function --emit-uvm-ms --emit-assertions)
ARGS+=(${PRESET_ARGS[@]+"${PRESET_ARGS[@]}"} ${EXTRA[@]+"${EXTRA[@]}"})
echo "== $NAME: generate"
s2r_run "${ARGS[@]}" 2>&1 | tee "$OUT/pipeline.txt" | sed 's/^/    /'
GEN_RC=${PIPESTATUS[0]}
if [ "$GEN_RC" -ne 0 ] && [ ! -f "$OUT/result.json" ]; then
  s2r_log "MODEL GENERATION FAILED (exit $GEN_RC) and wrote no result.json; stopping"
  exit "$GEN_RC"
fi
# A nonzero exit with a result.json is a run with a failing check (the
# pipeline exits 1 when a block reports failure): read on, it is a result.
[ "$GEN_RC" -ne 0 ] && s2r_log "spice2rnm exited $GEN_RC but wrote result.json: a check failed; collecting it"

# ------------------------------------------- the model's own UVM-MS checks
UVM_RC=0
if [ "$RUN_UVM" = 1 ]; then
  RUNNERS=$(find "$OUT" -maxdepth 4 -name 'run_*_ms.sh' -type f 2>/dev/null | sort)
  if [ -z "$RUNNERS" ]; then
    s2r_skip "UVM-MS environment" "spice2rnm emitted no run_*_ms.sh (was --emit-uvm-ms given, or dropped?)"
  fi
  for r in $RUNNERS; do
    env_name=$(basename "$r" .sh); env_name="${env_name#run_}"
    log="$(dirname "$r")/uvm_ms_${env_name}.log"
    echo "== $NAME: UVM-MS environment $env_name"
    s2r_log "run: (cd $(dirname "$r") && XEZIM=$XEZIM UVM_MS_LIB=$UVM_MS_LIB UVM_SRC=$UVM_SRC bash $(basename "$r")) > $log"
    t0=$(date +%s)
    G=""; command -v timeout >/dev/null 2>&1 && G="timeout 3600"
    ( cd "$(dirname "$r")" && XEZIM="$XEZIM" $G bash "$(basename "$r")" > "$log" 2>&1 )
    rc=$?
    s2r_log "UVM-MS $env_name exit $rc after $(( $(date +%s) - t0 )) s"
    grep -E "SB_SUMMARY|SYS_SB|COV_SUMMARY|UVM_ERROR :|UVM_FATAL :|COMPILE FAILED|^ERROR" "$log" \
      | sed 's/.*\] /    /' | sort -u | head -20
    if [ "$rc" -ne 0 ] || grep -qE 'UVM_(ERROR|FATAL) : *[1-9]|COMPILE FAILED| failed=[1-9]' "$log"; then
      UVM_RC=3
    fi
  done
else
  s2r_skip "UVM-MS environment" "--no-uvm"
fi

# -------------------------------------------------------------------- race
if [ "$RACE" = 1 ]; then
  echo "== $NAME: race (ngspice against the model; times under emulation are not publishable)"
  t0=$(date +%s)
  s2r_log "run: python3 $HARNESS/sim_race.py direct --run-dir $OUT --out $OUT/race"
  python3 "$HARNESS/sim_race.py" direct --run-dir "$OUT" --out "$OUT/race" 2>&1 \
    | sed 's/^/    /'
  s2r_log "race exit ${PIPESTATUS[0]} after $(( $(date +%s) - t0 )) s"
fi

[ "$GEN_RC" -ne 0 ] && exit "$GEN_RC"
exit "$UVM_RC"
