#!/usr/bin/env bash
# DEMO 4a -- Phase-locked loop, with co-simulation: the first three are blocks,
# this one is a LOOP, and a loop does not let a small error stay small.
#
# The point of this one: three characterisation problems in one netlist, none
# of them a transfer function, composed back into an analog top and checked
# against the transistors on the design's OWN testbench.
#
# UNLIKE DEMOS 1-3 THIS ONE IS NOT SELF-CONTAINED. It models the analog half
# of a co-simulation, so it needs that co-simulation: the RTL, the DPI bridge,
# and a SHARED libngspice for the bridge to dlopen. That is a different
# ngspice build from the binary the other demos use, and the check below names
# every piece rather than failing halfway through a twelve-minute run.
#
#   DEMO_PAUSE=1 ./demo_4a_pll_cosim.sh    pause between acts, for presenting live
#   ./demo_4a_pll_cosim.sh --nets udn       pass --nets udn explicitly; its own
#                                           run directory, demo4_pll_udn
#
# With no --nets the demo passes none, so spice2rnm's own default applies.
# Since spice2rnm #149 that default is udn (s2r_nets_pkg: one-way s2r_v,
# two-way Norton s2r_g/s2r_j, load nets), so the plain run and the
# --nets udn run generate the same thing into two directories; the
# showcase's pll_cosim and pll_cosim_udn cases are both udn from then on.

set -u
# spice2rnm's --nets, passed through when given. Unset: nothing is passed
# and spice2rnm's default (udn) applies.
NETS=""
while [ $# -gt 0 ]; do
  case "$1" in
    --nets) NETS="${2:-}"; shift 2 ;;
    --nets=*) NETS="${1#--nets=}"; shift ;;
    *) echo "unknown argument: $1 (only --nets <mode>)" >&2; exit 2 ;;
  esac
done
case "$NETS" in
  "")     RUN_SUFFIX="" ; NETS_ARGS=() ;;
  udn)    RUN_SUFFIX="_udn" ; NETS_ARGS=(--nets udn) ;;
  *)      RUN_SUFFIX="_$NETS" ; NETS_ARGS=(--nets "$NETS") ;;
esac
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
S2R="${S2R:-$HOME/spice2rnm}"
COSIM="${COSIM:-$HOME/ams-cosim}"
UVM_MS_LIB="${UVM_MS_LIB:-$HOME/uvm_ms_demo/ms}"
UVM_SRC="${UVM_SRC:-$HOME/iverilog-unified/uvm-core/src}"
NGSPICE="${NGSPICE:-$HOME/ngspice-install/bin/ngspice}"
NGLIB="${NGLIB:-$HOME/ngspice-46-shared/src/.libs}"
XEZIM="${XEZIM:-$HOME/xezim/target/release/xezim}"
# A wall-clock guard where the system has one (Linux does; stock macOS
# does not). Without it the step simply runs to the end.
limit() { if command -v timeout >/dev/null 2>&1; then timeout "$@"; else shift; "$@"; fi; }
BRIDGE="${BRIDGE:-$COSIM/ams_bridge.so}"
# The customer binary ships its own bridge (lib/ams_bridge.so); in binary
# mode that is the default, so the bundle is what gets exercised.
[ -n "${SPICE2RNM_BIN:-}" ] && [ -f "$(dirname "$SPICE2RNM_BIN")/../lib/ams_bridge.so" ] \
  && [ "$BRIDGE" = "$COSIM/ams_bridge.so" ] && BRIDGE="$(cd "$(dirname "$SPICE2RNM_BIN")/../lib" && pwd)/ams_bridge.so"
OUT="$HOME/s2r_runs/demo4_pll$RUN_SUFFIX"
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

# The digital half, carried IN THIS REPO rather than reached for in the
# co-simulation one. Byte-identical to ams-cosim's examples/pll, with
# rtl/pll/README.md recording where it came from: an input that lives in
# a repo the reader may not have is an input they cannot see, and the
# testbench below is the golden this whole demo is judged against.
PLL_SRC="${PLL_SRC:-$HERE/rtl/pll}"

# And the deck this demo actually runs: that one, with ONE line added --
# 20 mV rms of noise on its supply. Written here rather than published
# alongside, because a second near-identical netlist in the other repo
# would be a copy to keep in step, and because the one line that differs
# is worth seeing in the script that adds it.
#
# It is an operating condition rather than a change to the design. A rail
# on a real chip is not quiet, and this ring is more sensitive to its
# supply than to almost anything else: 450.6 MHz/V, comparable to its own
# tuning port and opposite in sign.
PLL="$HOME/s2r_runs/demo4_pll${RUN_SUFFIX}_deck"
NETLIST="$PLL/pll_analog.cir"

hr()  { printf '\n\033[1m%s\033[0m\n%s\n' "$1" "$(printf '=%.0s' {1..72})"; }
say() { printf '  %s\n' "$*"; }
beat(){ [ "${DEMO_PAUSE:-0}" = "1" ] && { printf '\n  [enter] '; read -r _; }; return 0; }

# --- prerequisites, named individually ---------------------------------------
# A missing piece here is not a typo, it is a build someone has to do, so say
# which and where rather than "missing: <path>".
miss=0
need() {  # need <path> <what it is> <where it comes from>
  if [ -e "$1" ]; then
    printf '  \033[32mok\033[0m    %-34s %s\n' "$2" "$1"
  else
    printf '  \033[31mMISS\033[0m  %-34s %s\n' "$2" "$3"
    miss=1
  fi
}

hr "0. What this one needs"
say "Demos 1-3 take a netlist and nothing else. This one models the analog"
say "half of a running co-simulation, so it needs the other half too."
echo
need "$HERE/netlists/pll_analog.cir" "the PLL netlist"     "this repo, netlists/"
need "$PLL_SRC/pfd.sv"          "phase detector RTL"       "this repo, rtl/pll/"
need "$PLL_SRC/divn.sv"         "divider RTL"              "this repo, rtl/pll/"
need "$PLL_SRC/tb_pll.sv"       "the co-simulation tb"     "this repo, rtl/pll/"
need "$BRIDGE"                  "the DPI bridge"           "build it: ams-cosim/build.sh"
need "$NGLIB/libngspice.so"     "SHARED libngspice"        "ngspice --with-ngshared"
need "$NGSPICE"                 "ngspice binary"           "a normal ngspice build"
need "$XEZIM"                   "the SV simulator"         "xezim, release build"
if [ "$miss" = "1" ]; then
  echo
  say "Nothing was run. The pieces above are what the co-simulation is made"
  say "of; demos 1-3 need none of them and still work."
  exit 1
fi
# --- the deck this demo runs -------------------------------------------------
# The deck this demo runs is published in netlists/: the ams-cosim
# example with ONE line added, 20 mV rms on its supply, the operating
# condition the specification states. Demo 4a and demo 4b run the same
# file. ASSERTED, not assumed -- a deck without that card would leave a
# quiet circuit behind while every line below still described a noisy
# one.
rm -rf "$PLL"; mkdir -p "$PLL"
cp "$PLL_SRC/pfd.sv" "$PLL_SRC/divn.sv" "$PLL_SRC/tb_pll.sv" "$PLL/"
cp "$HERE/netlists/pll_analog.cir" "$NETLIST"
if ! grep -q '^vdd dd 0 dc {vcc} trnoise(0.02 1e-10 0 0)$' "$NETLIST"; then
  echo
  say "netlists/pll_analog.cir does not carry the supply-noise card this demo"
  say "runs under, so nothing was run. Expected a line reading exactly:"
  say "  vdd dd 0 dc {vcc} trnoise(0.02 1e-10 0 0)"
  exit 1
fi

s2r_cd || exit 1
beat

hr "1. Three problems in one netlist"
say "The analog partition is a loop: a ring oscillator, a charge pump, and a"
say "passive filter. The digital half -- phase detector and divider -- is RTL"
say "and never appears in the netlist."
echo
grep -E '^x(cp|lf|vco) ' "$NETLIST" | sed 's/^/    /'
echo
say "Two sources carry ngspice's 'external' keyword: that is the deck saying"
say "a controlling program drives them. They are the analog/digital boundary."
grep -E 'external' "$NETLIST" | sed 's/^/    /'
echo
say "None of these three is a transfer function, and each fails the default"
say "for its own reason:"
say ""
say "  ro_vco   oscillates with its inputs held at DC, so its output is a"
say "           FREQUENCY, not a gain          -> tuning curve, scored on rate"
say "  cpump    a complementary pair driven from INDEPENDENTLY controlled"
say "           gates, not a gain stage        -> one I(V) table per state"
say "  lpfilt   only R and C, so its state space is EXACT and needs no"
say "           fitting at all                 -> read from the topology"
beat

hr "2. One command"
say "The whole system goes in: the netlist, the RTL, and the testbench. What"
say "each block is gets decided from its topology, not from its name."
echo
say "  python3 -m spice2rnm \\"
say "      $PLL/pll_analog.cir \\"
say "      $PLL/pfd.sv $PLL/divn.sv $PLL/tb_pll.sv \\"
say "      --hierarchical --emit-assertions \\"
say "      --llm-block-function \\"
say "      --emit-uvm-ms --uvm-ms-lib $UVM_MS_LIB \\"
[ -z "$NETS" ] || say "      --nets $NETS \\"
say "      --out-dir $OUT"
echo
say "This takes about 16 minutes, most of it measuring the ring's tuning"
say "curve one point at a time. Demos 1-3 finish in under 16 minutes between"
say "them; a loop costs more because the oscillator has to be timed, not"
say "swept."
echo
say "--llm-block-function asks a model what each block is FOR. It changes no"
say "measurement and emits no model -- it picks the STIMULUS and the METRIC"
say "that score one, which for the two inverters in the ring is the whole"
say "difference between a verdict that means something and one that does"
say "not. Everything it proposes is checked against the measured circuit,"
say "and where they disagree the measurement wins."
# WHETHER A MODEL CAN BE REACHED, asked of the tree being run rather than
# assumed from the name of an environment variable. This script tested
# ANTHROPIC_API_KEY long after the pipeline moved to Claude on Amazon
# Bedrock, so it was reporting the absence of something nothing reads --
# and on a machine with working Bedrock credentials it would have said
# the model part was off while that part ran.
#
# THE TREE NOW HAS TWO BACKENDS, so the probe asks which one this run
# would take before deciding what would stop it: demanding botocore on a
# run that reaches Claude's own API with a key would report the model off
# while that part ran, which is the same mistake in the other direction.
# Binary mode and --no-llm answer from the helper (a binary has no tree
# to ask); otherwise the source tree is asked, as before.
llm_state=$(s2r_llm_state)
[ -n "$llm_state" ] || llm_state=$(cd "$S2R" && python3 - <<'PY' 2>/dev/null
import importlib.util as iu


def sdk_missing(which):
    """Why no call could be made from here, SDK-wise, on this backend.

    unavailable() answers about CONFIGURATION only and says so: it
    checks the credentials and leaves their validity to surface on the
    first request. But SECURITY.md's first condition for a call is that
    the optional client is INSTALLED, and nothing checks that -- so a
    credential set with no SDK present answers "reachable" and every
    advisor call then dies on an import. This narration must not claim
    the advisor was consulted when it could not be.
    """
    if iu.find_spec("anthropic") is None:
        return "the Claude client is not installed (pip install spice2rnm[llm])"
    import anthropic
    if which == "bedrock":
        if not hasattr(anthropic, "AnthropicBedrock"):
            return "the installed anthropic client has no Bedrock support"
        if iu.find_spec("botocore") is None:
            return "botocore is absent, so a Bedrock request cannot be signed"
    elif not hasattr(anthropic, "Anthropic"):
        return "the installed anthropic client has no first-party client"
    return None


try:
    from spice2rnm import llm_client
    which = llm_client.backend()
    why = llm_client.unavailable() or sdk_missing(which)
except Exception:                      # a tree that reads a key directly
    import os
    which = "api"
    why = (None if os.environ.get("ANTHROPIC_API_KEY")
           else "no ANTHROPIC_API_KEY in the environment")
print("REACHABLE: %s" % which if not why else "UNAVAILABLE: %s" % why)
PY
)
case "$llm_state" in
  UNAVAILABLE:*)
    echo
    say "NO MODEL IS REACHABLE HERE: ${llm_state#UNAVAILABLE: }. So the"
    say "advisor will fail safe and the chirp will be kept. The run still"
    say "completes, and act 5 will say so -- it reads the metric the run"
    say "recorded, not the flag on this line."
    ;;
  "REACHABLE: bedrock")
    echo
    say "The advisor will be consulted on Amazon Bedrock, in this machine's"
    say "own AWS account: the netlist cards it reads do not leave that"
    say "account, and each call is a CloudTrail event there."
    ;;
  "REACHABLE: api")
    echo
    say "The advisor will be consulted through Claude's own API, with the"
    say "key in this environment. Worth saying plainly, because on this"
    say "path the netlist cards it reads DO leave the machine's own cloud"
    say "account: SECURITY.md states the difference between the two."
    ;;
  *)
    echo
    say "WHETHER a model is reachable from $S2R could not be determined"
    say "here, so this line does not claim either way. Act 5 reads the"
    say "metric the run recorded, which is the answer."
    ;;
esac
beat

rm -rf "$OUT"
s2r_run \
  "$PLL/pll_analog.cir" "$PLL/pfd.sv" "$PLL/divn.sv" "$PLL/tb_pll.sv" \
  --hierarchical --emit-assertions \
  --llm-block-function \
  --emit-uvm-ms --uvm-ms-lib "$UVM_MS_LIB" \
  ${NETS_ARGS[@]+"${NETS_ARGS[@]}"} \
  --out-dir "$OUT" \
  --ngspice-bin "$NGSPICE" --xezim-bin "$XEZIM" \
  --ngspice-lib "$NGLIB" --ams-bridge "$BRIDGE" \
  > "$OUT.log" 2>&1 || { echo "run failed; see $OUT.log"; tail -20 "$OUT.log"; exit 1; }

hr "3. The golden probe runs FIRST"
say "Before anything is characterised, the co-simulation runs against the"
say "TRANSISTORS, with no model in existence. It is first because"
say "characterisation cannot otherwise know where in its range each block is"
say "used -- that is a property of the closed loop, and it exists only once"
say "the digital side is attached."
echo
grep -aE 'boundary node\(s\) measured|^    (aout|vout|dra) ' "$OUT.log" | head -6 | sed 's/^/  /'
beat

hr "4. Where each block actually works"
say "The probe measures a voltage BAND and a switching RATE per net. Both"
say "matter, and neither is in the netlist:"
echo
grep -aE "control port 'cont'" "$OUT.log" | cut -c1-200 | fold -s -w 72 | sed 's/^/    /'
echo
say "0.3% of the swept range. A whole-range verdict on that block would be"
say "failing it over a bias the design cannot reach."
beat

hr "5. Per-block equivalence"
say "Each emitted .sv is elaborated, driven, and compared against the SPICE"
say "measurement -- the check that catches a code-generation error, which a"
say "held-out score cannot see because it never reads the emitted file."
echo
grep -aE "block (ro_vco|cpump|lpfilt):|equivalence (PASS|FAIL)|rc\): equivalence" "$OUT.log" \
  | sed 's/^[0-9T:.-]*Z *//' | cut -c1-150 | sed 's/^/    /' | head -8
echo
say "The two inverters are where the DEFAULT verdict is wrong. An rms voltage"
say "comparison is close to blind to edge placement, which is the entire"
say "function of a buffer. What each was actually scored on:"
echo
python3 - "$OUT/result.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))["result"]
for row in r.get("block_results") or []:
    eq = ((row.get("pipeline_result") or {}).get("equivalence")) or {}
    if not eq.get("checked"):
        continue
    name = row["block"]["name"]
    if eq.get("metric") == "timing":
        t = eq.get("timing") or {}
        print("    %-5s DUTY  %+.3f pp against a %.3f pp bar"
              % (name, t.get("duty_error_pp", float("nan")),
                 eq.get("timing_threshold_pp", float("nan"))))
    else:
        print("    %-5s RMS   %.4f against a %.2f bar -- and its worst instant"
              % (name, eq.get("rms_error_norm", float("nan")),
                 eq.get("threshold", float("nan"))))
        print("    %-5s       is %.1f%% of full swing, which that figure cannot see"
              % ("", 100.0 * (eq.get("max_error_norm") or 0.0)))
PY
echo
say "And what the advisor proposed, checked against the circuit:"
echo
python3 - "$OUT/result.json" <<'PY'
import json, sys, textwrap
keep = ("block function:", "clock from MEASUREMENT", "the re-emitted")
r = json.load(open(sys.argv[1]))["result"]
ws = []
for row in r.get("block_results") or []:
    name = row["block"]["name"]
    for w in ((row.get("pipeline_result") or {}).get("warnings") or []):
        if w.startswith(keep):
            ws.append("%s: %s" % (name, w if len(w) <= 340 else w[:337] + "..."))
ws += [w for w in (r.get("warnings") or []) if w.startswith(keep)]
if not ws:
    ws = ["the advisor reached no proposal, so the chirp and the rms verdict "
          "stand untouched -- which is the fail-safe, not a failure"]
for w in ws:
    print(textwrap.fill(w, 70, initial_indent="    ",
                        subsequent_indent="      "))
    print()
PY
beat

hr "6. What a static score cannot see"
say "Every score so far is STATIC: a value at an operating point. That is"
say "blind to a real error. The oscillator model schedules its edges from"
say "the control; one that samples the control once per half cycle and one"
say "that integrates it over the cycle carry the SAME tuning curve, so the"
say "tuning-curve check scores them identically -- it passes both. Fed a"
say "control with a 100 ps correlation time, the sampling one produced"
say "3.37x the transistors\' period jitter."
echo
say "That gap is not a fixed property of the two forms. It is"
say "sqrt(T_half/tau) in the correlation time of the disturbance --"
say "sqrt(1250/100) = 3.54 here, which is the 3.37 above to within 5%."
say "A faster disturbance separates them further, so a ratio quoted"
say "without its tau says less than it looks like it does."
echo
say "So the disturbance is injected in SPICE, and the waveform ngspice"
say "actually solved is replayed into the model sample for sample. Two"
say "random sequences with the same sigma would give two different answers;"
say "replaying the disturbance compares transfer instead of sample size."
echo
grep -aE "jitter transfer" "$OUT.log" | cut -c1-200 | fold -s -w 72 | sed "s/^/    /" | head -14
echo
# READ, NOT TYPED. This block used to quote a control movement and a
# measurement floor as fixed text, two lines under the tool's own warning
# carrying different values for the same quantities -- the typed ones had
# been wrong for a while, because nothing made them move when the run did.
python3 - "$OUT/result.json" <<'PY'
import json, sys, textwrap

r = json.load(open(sys.argv[1]))["result"]
v = (r.get("vco_results") or {}).get("ro_vco") or {}


def para(s):
    print(textwrap.fill(s, 70, initial_indent="  ", subsequent_indent="  "))


ss = v.get("supply_sensitivity") or {}
dfdv = ss.get("dfdv_hz_per_v")
if dfdv:
    para("Both of the model's inputs are exercised, not just the control: "
         "the supply moves this ring by %.1f MHz/V, comparable to the "
         "control and opposite in sign." % (dfdv / 1e6))
    print()

# The decision itself is already on screen, printed by the tool. Saying
# what it MEANS is narration; saying it again in different digits is a
# second source for one number. And with no record there is no decision
# to narrate -- falling through to "it declines" would state one the run
# never made, which is this block's own bug one level up.
jt = v.get("jitter_transfer")
if jt is None:
    pass
elif jt.get("ran"):
    para("And it DECIDES, rather than always running. Here it ran, for the "
         "reason printed above.")
    print()
    para("Where it has no closed-loop evidence at all it runs anyway -- an "
         "absent judgement is not a judgement to skip on.")
else:
    para("And it DECIDES, rather than always running. The line above is "
         "that decision on this design: the control moves too little "
         "within one oscillator period for sampling it once per half "
         "cycle to differ measurably from integrating over it, so a sweep "
         "would report the solver's edge interpolation rather than this "
         "circuit.")
    print()
    para("Where it has no closed-loop evidence at all it runs instead -- an "
         "absent judgement is not a judgement to skip on.")
PY
beat

hr "7. Checked as a system, against the transistors"
say "Per-block scores are evidence about each block alone. The loop asks a"
say "different question, and the co-simulation answers it directly: the"
say "design's own testbench, run twice, with only its DPI bridge functions"
say "rewritten. Thresholds, expressions and verdict are byte-identical."
echo
grep -aE '^  (partition|floor|golden|reference) |^  wall clock: |^      ams_(get|set) |^    dra ' "$OUT.log" \
  | cut -c1-140 | sed 's/^/  /' | head -13
beat

hr "8. And the UVM-MS environment it emitted, running"
say "The co-simulation above is the equivalence check. This is the"
say "environment the tool generates for the same partition: a UVM-MS"
say "agent driving the composed model through an MS bridge, with a"
say "scoreboard and a period-jitter monitor compiled at 1 fs."
echo
SYS_MS="$OUT/cosim/uvm_ms/run_pll_analog_sys_ms.sh"
# THE ENVIRONMENT HAS TO REACH ITS SUMMARY, and saying nothing is not
# passing. A scoreboard xezim refused to compile used to print NOTHING
# here -- xezim words that "Strict check failed ... error:", which the
# filter did not match -- and the demo still exited 0. The whole output
# is kept beside the runner, and no [SB_SUMMARY] line fails the demo.
SYS_LOG="$OUT/cosim/uvm_ms/run.log"
sys_ran=0
if [ -f "$SYS_MS" ]; then
  ( cd "$(dirname "$SYS_MS")" \
    && UVM_MS_LIB="$UVM_MS_LIB" UVM_SRC="$UVM_SRC" \
       limit 1800 bash "$(basename "$SYS_MS")" ) > "$SYS_LOG" 2>&1
  grep -aE "SB_SUMMARY|SYS_JITTER|rms jitter|UVM_ERROR :|UVM_FATAL :|COMPILE FAILED|^ERROR|Strict check failed|error:|Simulation error" "$SYS_LOG" \
    | cut -c1-200 | head -20 | sed 's/^/    /'
  if grep -aq "SB_SUMMARY" "$SYS_LOG"; then
    sys_ran=1
  else
    echo
    say "THE GENERATED ENVIRONMENT DID NOT REACH ITS SUMMARY. Last lines of"
    say "$SYS_LOG:"
    tail -8 "$SYS_LOG" | cut -c1-200 | sed 's/^/    /'
  fi
else
  say "no generated system runner at $SYS_MS -- was --emit-uvm-ms passed?"
fi
echo
say "The jitter line is REPORTED, not judged. A loop suppresses its"
say "oscillator's jitter inside the loop bandwidth, so the number at the"
say "boundary is not the block's own and the two are not expected to"
say "agree. It is here because a figure nothing measures is a figure"
say "nobody can check."
beat

hr "Summary"
# READ FROM THE RUN, NOT TYPED. The first version of this printed "5 of 5
# pass" and "vout to 0.2 mV" as literals, carried over from an earlier run.
# They were true, and they would have printed unchanged if this run had
# produced a failure -- a demo whose summary cannot disagree with its own
# output is marking its own homework, which is the one thing section 7 of
# the whitepaper says this tool must never do. Demos 1-3 grep their figures
# for the same reason.
# The equivalence results live in FOUR sections of result.json -- the
# transfer-function blocks under block_results, and the vco, charge-pump and
# rc routes each under their own -- and only two of the five print a
# greppable line. Counting log lines gave "2 pass", and the literal this
# replaced claimed "5 of 5": both wrong, in opposite directions, for the
# same reason. result.json is what the run concluded.
eq=$(python3 - "$OUT/result.json" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))["result"]
ok = bad = 0
def tally(e):
    global ok, bad
    if isinstance(e, dict) and e.get("checked", True):
        if e.get("success"): ok += 1
        else: bad += 1
for row in r.get("block_results") or []:
    tally((row.get("pipeline_result") or {}).get("equivalence"))
for k in ("vco_results", "cp_results", "rc_results"):
    for v in (r.get(k) or {}).values():
        tally(v.get("equivalence"))
print("%d %d" % (ok, bad))
PY
)
n_eq_pass=${eq% *}
n_eq_fail=${eq#* }
verdict=$(grep -aoE "golden +: [A-Z]+" "$OUT.log" | head -1 | awk "{print \$3}")
floor=$(grep -aoE "floor +: [A-Z]+" "$OUT.log" | head -1 | awk "{print \$3}")
n_nodes=$(grep -acE "^      ams_(get|set) " "$OUT.log")
n_bad=$(grep -acE "^      ams_(get|set) [a-z]+ +(FAIL|INCONCLUSIVE)" "$OUT.log")
vout=$(grep -aoE "ams_get vout .*worst \|diff\| [0-9.e-]+" "$OUT.log" | grep -oE "[0-9.e-]+$" | head -1)
lock=$(grep -aoE "locked within [-0-9.]+% of [0-9.]+ MHz" "$OUT.log" | head -1)

say "blocks       : 3 composed as models, by 3 different routes"
say "               2 more emitted and individually checked"
say "equivalence  : $n_eq_pass pass, $n_eq_fail fail"
say "floor        : ${floor:-?}"
say "system       : ${verdict:-?} -- $n_nodes boundary signal(s), $n_bad failed"
[ -n "$vout" ] && say "               vout worst |diff| $vout V"
[ -n "$lock" ] && say "               $lock"
if [ "$sys_ran" = 1 ]; then
  say "UVM-MS env   : $(grep -aoE 'system checks=[0-9]+ failed=[0-9]+ inconclusive=[0-9]+' "$SYS_LOG" | head -1)"
else
  say "UVM-MS env   : DID NOT RUN -- see $SYS_LOG"
fi
say ""
say "The control voltage is the number to read: it is where the loop stores"
say "its state, so a model that settles anywhere else disagrees there first."
say ""
say "Scope, precisely: this holds lock from a measured initial condition."
say "Acquisition is not tested -- it is hours of transistor SPICE from a cold"
say "start, which is why the deck states an .ic at all. One operating point,"
say "one corner, one reference rate."
say ""
say "run: $OUT/result.json   log: $OUT.log"
echo

# Last, so the summary above is printed either way.
[ "$sys_ran" = 1 ] || exit 1
