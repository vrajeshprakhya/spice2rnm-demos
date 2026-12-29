#!/usr/bin/env bash
# DEMO 7 -- S-parameters: a 12-port coupled bus, modelled whole.
#
# The claim, stated before anything runs so it can be checked against
# what follows: SPICE2RNM TURNS A 12-PORT TOUCHSTONE FILE -- A 6-WIRE
# COUPLED BUS MEASURED AT BOTH ENDS -- INTO A SYSTEMVERILOG REAL-NUMBER
# MODEL THAT PASSES THE EIGHT N-PORT RULES AND SIMULATES FASTER THAN SPICE
# ON THE SAME CIRCUIT.
#
# This demo models every term of a twelve-port: 144 of them,
# reflections, throughs and the crosstalk between every pair of wires,
# in one model whose ports are real-number nets you wire into a
# testbench.
#
# The file is SYNTHETIC, made in act 1 from a coupled-line model. That is
# deliberate -- the exact answer is known at every frequency -- and it is
# also a limit, said again in act 4.
#
#   DEMO_PAUSE=1 ./demo_7_sparams_bus12.sh   pause between acts

set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HARNESS="$HERE/harness"
S2R="${S2R:-$HOME/spice2rnm}"
NGSPICE="${NGSPICE:-$HOME/ngspice-install/bin/ngspice}"
XEZIM="${XEZIM:-$HOME/xezim/target/release/xezim}"
# The fit and the race need numpy and scipy. Point this at a virtualenv
# if the system python3 has neither.
PYTHON="${PYTHON:-python3}"
OUT="$HOME/s2r_runs/bus12_sparams"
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
WIRES=6

case "$OUT" in
  "$HOME"/s2r_runs/?*) rm -rf "$OUT" ;;
  *) echo "refusing to clean unexpected OUT: $OUT" >&2; exit 1 ;;
esac
mkdir -p "$OUT"

hr()  { printf '\n\033[1m%s\033[0m\n%s\n' "$1" "$(printf '=%.0s' {1..72})"; }
say() { printf '  %s\n' "$*"; }
beat(){ [ "${DEMO_PAUSE:-0}" = "1" ] && { printf '\n  [enter] '; read -r _; }; return 0; }

# PREFLIGHT NAMES EVERY MISSING PIECE, not the first one.
missing=0
# The bus maker (act 1) and the race (act 5) import spice2rnm's n-port
# code. In binary mode that comes from S2R_SRC; without one the demo
# cannot make its input at all, so it stops here and says why.
if ! s2r_need_src "demo 7 (harness/make_bus.py writes the Touchstone input; harness/race_w.py races it)"; then
  echo; say "Nothing was run."
  exit 1
fi
for f in "$NGSPICE" "$XEZIM" "$S2R_INTERNALS" "$HARNESS/make_bus.py" \
         "$HARNESS/race_w.py" "$HARNESS/nport_summary.py"; do
  [ -e "$f" ] || { echo "missing: $f"; missing=1; }
done
if ! "$NGSPICE" -v 2>&1 | grep -qi 'ngspice-[0-9]'; then
  echo "missing: $NGSPICE does not report an ngspice version"; missing=1
fi
if ! "$PYTHON" -c 'import numpy, scipy' >/dev/null 2>&1; then
  echo "missing: numpy and scipy for $PYTHON (set PYTHON=/path/to/python)"
  missing=1
fi
# The 12-port fit needs the staged energy fix: without it the fix can run
# out of rounds and fail rule 3. Checked, not assumed.
if [ -f "$S2R_INTERNALS/spice2rnm/nport_fit.py" ] && \
   ! grep -q 'stall_k' "$S2R_INTERNALS/spice2rnm/nport_fit.py"; then
  echo "missing: $S2R_INTERNALS has no staged energy fix (needs spice2rnm master 3119eae or later, PR #101)"
  missing=1
fi
if [ "$missing" != 0 ]; then
  echo; say "Nothing was run."
  exit 1
fi
# A guard on the fit's wall time where the system has one (Linux does;
# stock macOS does not). Without it the fit simply runs to the end.
TIMEOUT=""
command -v timeout >/dev/null 2>&1 && TIMEOUT="timeout 3600"
export PYTHONPATH="$S2R_INTERNALS${PYTHONPATH:+:$PYTHONPATH}"
T0=$(date +%s)

hr "0. What is being claimed"
say "A 12-port Touchstone file goes in. A SystemVerilog real-number model"
say "comes out, and it is CLAIMED to:"
say "  - pass the eight n-port rules (the fit against the file, stability,"
say "    passivity, the ports, and the model's waveforms in two circuits"
say "    against the exact answer), and"
say "  - simulate the same circuit faster than SPICE does."
say "Both are measured below, on this machine, in this run."
beat

hr "1. The file: a 6-wire coupled bus, both ends"
say "SYNTHETIC, not a measured part: $WIRES wires with constant R, no G, and"
say "inductive and capacitive coupling that falls off with distance,"
say "solved exactly at every frequency from 10 MHz to 50 GHz in 10 MHz"
say "steps. Ports 1-6 are one end of the wires, ports 7-12 the other."
echo
say "  python3 harness/make_bus.py $WIRES \$OUT/bus6.s12p"
echo
"$PYTHON" "$HARNESS/make_bus.py" "$WIRES" "$OUT/bus6.s12p" 2>&1 | sed "s#$OUT/##; s/^/    /"
[ -s "$OUT/bus6.s12p" ] || { say "NO FILE WAS WRITTEN."; exit 1; }
say "  $(du -h "$OUT/bus6.s12p" | awk '{print $1}') on disk, $(grep -cv '^[!#]' "$OUT/bus6.s12p") lines of data"
beat

hr "2. One command: fit, judge, and simulate the model"
say "  python3 -m spice2rnm --touchstone bus6.s12p --out-dir \$OUT/fit \\"
say "      --nport-waveforms --llm-block-function --xezim-bin \$XEZIM"
echo
say "The tool finds which ports are the two ends of each wire, fits all"
say "144 terms in four families (reflection R, near-end crosstalk X,"
say "through T, far-end crosstalk F), sizing each family's poles by its"
say "error, then makes the model passive (the energy fix), judges it, and"
say "simulates the generated SystemVerilog in xezim. A few minutes."
echo
FT0=$(date +%s)
# s2r_run: the source tree or the binary. S2R_TIMEOUT is the guard
# $TIMEOUT was (applied only where `timeout` exists); PYTHONUNBUFFERED
# is what -u was.
( cd "$OUT" && S2R_TIMEOUT=3600 S2R_PYTHON="$PYTHON" PYTHONUNBUFFERED=1 s2r_run --touchstone bus6.s12p \
    --out-dir fit --nport-waveforms --llm-block-function --xezim-bin "$XEZIM" ) > "$OUT/fit.log" 2>&1
rc=$?
FIT_S=$(( $(date +%s) - FT0 ))
VERDICT="$OUT/fit/touchstone/bus6_verdict.json"
if [ ! -f "$VERDICT" ]; then
  say "THE FIT PRODUCED NO VERDICT (exit $rc). Last lines:"
  tail -14 "$OUT/fit.log" | sed 's/^/    /'
  exit 1
fi
say "fit, judge and simulate: $FIT_S s (exit $rc)"
echo
sed -n '/\[1\/4\]/,/^$/p' "$OUT/fit.log" | grep -E 'port,|passive|throughs' | sed 's/^/  /'
echo
"$PYTHON" "$HARNESS/nport_summary.py" "$OUT/fit.log" "$VERDICT"
fit_ok=$?
echo
say "The rules, as the tool states them (spice2rnm/nport_waveforms.py):"
sed -n '/^  5  model against/,/broken model is not checking anything\./p' \
  "$S2R_INTERNALS/spice2rnm/nport_waveforms.py" | sed 's/^/  /'
if [ "$fit_ok" -ne 0 ] || [ "$rc" -ne 0 ]; then
  echo; say "THE MODEL DID NOT PASS (fit exit $rc). Stopping before the race."
  exit 1
fi
beat

hr "3. The race: the model in xezim against SPICE"
say "The same circuit B, 30 ns (6000 steps of 5 ps), both ways:"
say "  - SPICE: the same bus as a 50-cell coupled RLGC ladder in ngspice,"
say "    one thread (num_threads=1). The ladder is built from the same L,"
say "    C and R that made the file."
say "  - the model: the generated SystemVerilog in xezim."
say "Timed is simulation, as every other showcase race: the wall time of"
say "each simulator run, minus a setup run of the same side (SPICE: the"
say "deck stopped after one output step; the model: stopped at time 0)."
say "3 runs per side, sides alternating, each started only when the"
say "machine's load is low; a run that used more than one core is NOT"
say "TIMED. The result is the ratio of the medians of simulation time."
say "Each run's largest gap is against the exact response from the file."
say "The race refuses to time a model that is wrong: the bench, its"
say "terminations and the model must be on the same declared nets, and"
say "every run must be within 30 mV of the exact response."
echo
XEZIM="$XEZIM" NGSPICE="$NGSPICE" "$PYTHON" -u "$HARNESS/race_w.py" "$WIRES" "$OUT/bus6.s12p" \
  "$OUT/fit/touchstone/bus6_model.json" "$OUT/race" > "$OUT/race.log" 2>&1
race_rc=$?
sed 's/^/    /' "$OUT/race.log"
if [ "$race_rc" -eq 2 ]; then
  echo; say "THE RACE IS INVALID (see above), so it is not a timing."
  exit 1
fi
if [ "$race_rc" -ne 0 ]; then
  echo; say "THE RACE DID NOT FINISH (exit $race_rc)."
  exit 1
fi
if grep -q 'NOT TIMED' "$OUT/race.log"; then
  echo; say "A run used more than one core, so the race is not a timing."
  exit 1
fi
if ! grep -q 'model faster (S PASS)' "$OUT/race.log"; then
  echo; say "THE MODEL IS NOT FASTER THAN SPICE HERE: the claim fails."
  exit 1
fi
beat

hr "4. What this does NOT show"
say "- A real part. The bus is synthetic; a measured file brings noise,"
say "  causality errors and ports that are not this tidy."
cpu="$(sysctl -n machdep.cpu.brand_string 2>/dev/null || \
       sed -n 's/^model name[[:space:]]*: //p' /proc/cpuinfo 2>/dev/null | head -1)"
say "- Any other machine's timings. These are one machine's:"
say "    ${cpu:-unknown CPU}, $(uname -s) $(uname -m)"
xzv="$(grep -hm1 -oE 'git [0-9a-f]+' "$OUT"/race/sv_0/xezim.log 2>/dev/null)"
say "    $("$NGSPICE" -v 2>&1 | grep -oiE 'ngspice-[0-9]+' | head -1), xezim ${xzv:-(version not logged)}"
say "- SPICE at its best on this bus. The 50-cell ladder is the reference"
say "  chosen for this race; a W-element line or a different N would move"
say "  SPICE's time, and its accuracy (its largest gap is printed beside"
say "  the model's)."
say "- More ports. 16 ports (an 8-wire bus) pass the same rules with the"
say "  same tool, in a fit of about 4 minutes, but are not in this demo."
echo
say "elapsed: $(( $(date +%s) - T0 )) s"
say ""
say "files in $OUT:"
ls -1 "$OUT" | sed 's/^/    /'
ls -1 "$OUT/fit/touchstone" | sed 's/^/    fit\/touchstone\//'
