#!/usr/bin/env bash
# Run all four demos and summarise. Useful before presenting, and as the
# check that a change to spice2rnm did not move anything the demos claim.
#
# Demo 4a is not self-contained: it models the analog half of a
# co-simulation, so it needs the other half -- the RTL, the DPI bridge, and
# a SHARED libngspice, which is a different ngspice build from the binary
# the others use. It checks for those and exits 1 naming what is missing, so
# a machine without them reports a skip here rather than a failure.
#
# Each demo's headline numbers are extracted with ITS OWN patterns rather
# than one shared filter, and one field per line, deduplicated -- so a
# value that happens to be printed twice in a demo's output can never
# crowd a different value out of the report.
#
#   ./run_all.sh            run all four
#   ./run_all.sh demo_2     run just the ones matching
#   ./run_all.sh --bin ~/spice2rnm-0.2.0-linux-x86_64/bin/spice2rnm [--no-llm]
#                [--s2r-src DIR] [FILTER]
#                           the same, through the compiled customer binary
#                           (harness/s2r_cmd.sh; README "Running with the
#                           customer binary"). --no-llm drops every Claude
#                           option; --s2r-src names a source tree for the
#                           harness steps that import spice2rnm.
set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$HERE" || exit 1
FILTER=""
while [ $# -gt 0 ]; do
  case "$1" in
    --bin)     export SPICE2RNM_BIN="${2:-}"; shift 2 ;;
    --s2r-src) export S2R_SRC="${2:-}"; shift 2 ;;
    --no-llm)  export S2R_NO_LLM=1; shift ;;
    *)         FILTER="$1"; shift ;;
  esac
done
LOGDIR="${TMPDIR:-/tmp}/spice2rnm_demos"
mkdir -p "$LOGDIR"
# Which spice2rnm, said once here and inherited by every demo (exported).
export S2R_LOG_FILE="$LOGDIR/s2r_cmd.log"
: > "$S2R_LOG_FILE"
. "$HERE/harness/s2r_cmd.sh"
s2r_init || exit 1
echo "  spice2rnm: $S2R_IDENT"
[ "${S2R_NO_LLM:-0}" = 1 ] && echo "  Claude: OFF (--no-llm)"

DEMOS=(demo_1_lpf.sh demo_2_dcc.sh demo_3_pi.sh demo_4a_pll_cosim.sh
       demo_7_sparams_bus12.sh)
total=0
ran=0
RAN_THIS_TIME=""   # only these get reported; see below

for d in "${DEMOS[@]}"; do
  [ -n "$FILTER" ] && [[ "$d" != *"$FILTER"* ]] && continue
  s=$(date +%s)
  bash "$d" > "$LOGDIR/${d%.sh}.out" 2>&1
  rc=$?
  el=$(( $(date +%s) - s ))
  total=$(( total + el ))
  ran=$(( ran + 1 ))
  RAN_THIS_TIME="$RAN_THIS_TIME $d"
  # A demo that exited because its prerequisites are absent has not failed,
  # and reporting it as a failure would make the summary useless on any
  # machine without the co-simulation. It says so itself; repeat that.
  if grep -q 'Nothing was run' "$LOGDIR/${d%.sh}.out" 2>/dev/null; then
    printf '  %-16s %4d s   SKIPPED -- prerequisites absent\n' "$d" "$el"
    RAN_THIS_TIME="${RAN_THIS_TIME% $d}"
  else
    printf '  %-16s %4d s   exit %d\n' "$d" "$el" "$rc"
  fi
done
[ "$ran" -gt 1 ] && printf '  %-16s %4d s\n' TOTAL "$total"

# One field per line, deduplicated, so a value that happens to be printed
# twice cannot crowd out a different one.
field() {  # log, label, pattern
  local log="$1" label="$2" pat="$3" v
  if [ ! -f "$log" ]; then
    printf '    %-14s (no log)\n' "$label"
    return
  fi
  v=$(grep -hoE "$pat" "$log" | head -1)
  if [ -n "$v" ]; then
    printf '    %-14s %s\n' "$label" "$v"
  else
    # NOT silently skipped. Three fields vanished from the stamp this way
    # -- the demos reworded the lines they print and these patterns were
    # never updated -- and because a missing row looks like a row that was
    # never asked for, the summary got quieter and nothing failed.
    printf '    %-14s NOT FOUND -- the pattern no longer matches this log\n' "$label"
  fi
}

# A scoreboard check, by name ("<name> checks=N failed=N"). Which checks a
# UVM-MS scoreboard runs depends on the verification plan, and the plan can
# change between runs (with the Claude options on, demo 2's plan drives
# edge, clamp, pulse and wiggle checks and has no step_sens). So a check
# that is absent while the scoreboard did report is said to be absent from
# this run's plan, naming the checks it did run -- not a broken pattern,
# and not silently skipped either.
sb_names() {  # log -> the check names the scoreboard summarised
  grep -hoE '\[SB_SUMMARY\] [a-z_]+ checks=' "$1" 2>/dev/null \
    | sed -E 's/\[SB_SUMMARY\] ([a-z_]+) checks=/\1/' | awk '!seen[$0]++' | tr '\n' ' '
}
sb_field() {  # log, label, check name, [rest of the pattern after failed=N]
  local log="$1" label="$2" name="$3" rest="${4:-}" ran
  ran=$(sb_names "$log")
  if [ -z "$ran" ] || [[ " $ran " == *" $name "* ]]; then
    field "$log" "$label" "$name checks=[0-9]+ failed=[0-9]+$rest"
  else
    printf '    %-14s not in this run'"'"'s plan (the scoreboard ran: %s)\n' "$label" "${ran% }"
  fi
}
sb_others() {  # log, names already shown...: every other check, one row each
  local log="$1" n v; shift
  for n in $(sb_names "$log"); do
    [[ " $* " == *" $n "* ]] && continue
    v=$(grep -hoE "\[SB_SUMMARY\] $n checks=[0-9]+ failed=[0-9]+( \| worst [^(]*)?" "$log" | head -1)
    printf '    %-14s %s\n' "$n" "$(printf '%s' "${v#\[SB_SUMMARY\] }" | sed 's/ *$//')"
  done
}

# Report only what ran THIS time. The logs persist between invocations,
# and a stale result presented as current is worse than no result.
ran_this() { [[ " $RAN_THIS_TIME " == *" $1 "* ]]; }

L="$LOGDIR/demo_1_lpf.out"
if ran_this demo_1_lpf.sh && [ -f "$L" ]; then
  echo
  echo '  demo 1  LPF'
  field "$L" chirp   'rms_error_norm=[0-9.eE+-]+|chirp[^:]*: +rms [0-9.]+'
  field "$L" PRBS    'rms 0\.[0-9]+ normalized'
  field "$L" 'DC'    'dc checks=[0-9]+ failed=[0-9]+'
  field "$L" 'AC'    'ac checks=[0-9]+ failed=[0-9]+'
fi

L="$LOGDIR/demo_2_dcc.out"
if ran_this demo_2_dcc.sh && [ -f "$L" ]; then
  echo
  echo '  demo 2  DCC'
  field "$L" transient 'rms_error_norm=[0-9.eE+-]+|transient +: +[0-9.]+ vs [0-9.]+ threshold +[A-Z]+'
  field "$L" 'duty null' '50% duty null at vctrl = [0-9.]+ V'
  field "$L" 'DC'      'dc checks=[0-9]+ failed=[0-9]+'
  # No AC check: the duty section REPLACES it for this model, and the
  # scoreboard no longer prints an "ac checks=0" line to say so. Duty is
  # reported explicitly, with the step-size and off-grid checks beside it.
  # Older logs: "| worst 0.12 pp"; current: "| worst duty err -0.0123 pp".
  field "$L" 'duty'    'duty checks=[0-9]+ failed=[0-9]+ \| worst (duty err )?-?[0-9.]+ pp'
  sb_field "$L" 'step_sens' step_sens
  sb_field "$L" 'off_grid'  off_grid
  sb_others "$L" dc duty step_sens off_grid range
fi

L="$LOGDIR/demo_3_pi.out"
if ran_this demo_3_pi.sh && [ -f "$L" ]; then
  echo
  echo '  demo 3  PI'
  field "$L" settings  'measured [0-9]+ of [0-9]+ settings'
  field "$L" traversal 'traversal [-0-9.]+ ps, LSB [-0-9.]+ ps, [a-z]+'
  field "$L" phase     'phase checks=[0-9]+ failed=[0-9]+ \| worst (phase err )?-?[0-9.]+ ps|[0-9]+ phase checks, [0-9]+ failed, worst -?[0-9.]+ ps'
  field "$L" DNL       'DNL worst *: [-+0-9.]+ ps *\([-+0-9.]+ LSB\)'
fi

L="$LOGDIR/demo_4a_pll_cosim.out"
if ran_this demo_4a_pll_cosim.sh && [ -f "$L" ]; then
  echo
  echo '  demo 4a PLL'
  field "$L" equivalence 'equivalence  : [0-9]+ pass, [0-9]+ fail'
  field "$L" floor       'floor        : [A-Z]+'
  field "$L" system      'system       : [A-Z]+ -- [0-9]+ boundary signal\(s\), [0-9]+ failed'
  field "$L" vout        'vout worst \|diff\| [0-9.e-]+ V'
  field "$L" lock        'locked within [-0-9.]+% of [0-9.]+ MHz'
  field "$L" 'UVM-MS env' 'UVM-MS env   : (system checks=[0-9]+ failed=[0-9]+ inconclusive=[0-9]+|DID NOT RUN)'
fi

L="$LOGDIR/demo_7_sparams_bus12.out"
if ran_this demo_7_sparams_bus12.sh && [ -f "$L" ]; then
  echo
  echo '  demo 7  12-port bus'
  field "$L" 'rule 1'    'rule 1 worst term: S[0-9]+ (all|held-out): rms [0-9.]+'
  field "$L" 'rule 3'    'largest singular value [0-9.]+ on [0-9]+ points'
  field "$L" 'rules 1-4' 'RULES 1-4: [A-Z]+'
  field "$L" 'rules 5-8' 'RULES 5-8: [A-Z]+'
  field "$L" 'circuit B' 'circuit B worst [0-9.]+ mV'
  field "$L" quiet       'quiet-line worst [0-9.]+%'
  field "$L" race        'model [0-9.]+ s, SPICE [0-9.]+ s: SPICE/model [0-9.]+x -> [a-zA-Z ]+\([A-Z ]+\)'
fi

echo
echo '  problems'
scan=""
for d in $RAN_THIS_TIME; do scan="$scan $LOGDIR/${d%.sh}.out"; done
found=$(grep -inE 'command not found|Traceback|COMPILE FAILED|UVM_FATAL : *[1-9]|No such file' \
  $scan 2>/dev/null | head -5)
if [ -n "$found" ]; then
  echo "$found" | sed 's/^/    /'
else
  echo '    none'
fi
echo
echo "  logs: $LOGDIR"
