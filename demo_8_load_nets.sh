#!/usr/bin/env bash
# DEMO 8 -- Load nets: one driver model, two fan-outs, both on time.
#
# The point of this one: an edge-form model's delay depends on the load it
# drives, and one subcircuit is instantiated wherever the design needs it.
# Here the same inverter drives one gate on net a and four on net b. With
# --nets udn each receiver publishes its own measured pin capacitance on a
# load net beside the signal, the composition adds what no model publishes,
# and each driver instance reads the sum at simulation time -- so both
# instances of the one model track ngspice, with nothing set by hand.
#
# Needs spice2rnm with load nets (branch load-sum until it is merged).
#
#   DEMO_PAUSE=1 ./demo_8_load_nets.sh    pause between acts, for presenting live

set -u
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# A wall-clock guard where the system has one (Linux does; stock macOS
# does not). Without it the step simply runs to the end.
limit() { if command -v timeout >/dev/null 2>&1; then timeout "$@"; else shift; "$@"; fi; }
S2R="${S2R:-$HOME/spice2rnm}"
NGSPICE="${NGSPICE:-$HOME/ngspice-install/bin/ngspice}"
XEZIM="${XEZIM:-$HOME/xezim/target/release/xezim}"
UVM_MS_LIB="${UVM_MS_LIB:-$HOME/uvm_ms_demo/ms}"
UVM_SRC="${UVM_SRC:-$HOME/iverilog-unified/uvm-core/src}"
# Exported, not passed: the generated run script and the composition
# check read these from the environment.
export UVM_SRC XEZIM SPICE2RNM_NGSPICE="$NGSPICE"
# HOW spice2rnm IS RUN: source checkout ($S2R, the default) or the
# compiled customer binary ($SPICE2RNM_BIN); see harness/s2r_cmd.sh.
. "$HERE/harness/s2r_cmd.sh"
s2r_init || exit 1
OUT="$HOME/s2r_runs/demo8_load_nets"
# START FROM EMPTY, guarded to this run directory (see demo 3).
case "$OUT" in
  "$HOME"/s2r_runs/?*) rm -rf "$OUT" ;;
  *) echo "refusing to clean unexpected OUT: $OUT" >&2; exit 1 ;;
esac
mkdir -p "$OUT"
NETLIST="$HERE/netlists/inv_fanout.cir"
IFACE="$OUT/iface"
# The composition check is a script in spice2rnm's source tree (work/),
# not part of the tool: in binary mode it comes from S2R_SRC, and act 5
# is skipped, with the reason logged, without one.
CHECK="${S2R_INTERNALS:-$S2R}/work/validate_load_net_composition.py"
HAVE_CHECK=1
if s2r_is_binary && [ ! -f "$CHECK" ]; then
  s2r_skip "demo 8 act 5 (work/validate_load_net_composition.py)" "it is a script in the spice2rnm source tree; set S2R_SRC"
  HAVE_CHECK=0
fi

hr()  { printf '\n\033[1m%s\033[0m\n%s\n' "$1" "$(printf '=%.0s' {1..72})"; }
say() { printf '  %s\n' "$*"; }
beat(){ [ "${DEMO_PAUSE:-0}" = "1" ] && { printf '\n  [enter] '; read -r _; }; return 0; }

for f in "$NGSPICE" "$XEZIM" "$NETLIST"; do
  [ -e "$f" ] || { echo "missing: $f"; exit 1; }
done
[ "$HAVE_CHECK" = 1 ] && { [ -e "$CHECK" ] || { echo "missing: $CHECK"; exit 1; }; }
# A source tree is asked whether it has load nets; a binary is a release,
# and every release (0.2.0 on) has them.
if ! s2r_is_binary; then
grep -q "load_net" "$S2R/spice2rnm/hierarchy.py" 2>/dev/null || {
  echo "this spice2rnm ($S2R) has no load nets: check out branch load-sum"; exit 1; }
fi
s2r_cd || exit 1

hr "1. The circuit"
say "Two cells and seven instances. inv1 is a small inverter; inv2 is three"
say "times wider, so each inv2 input is a real load on whatever drives it."
echo
grep -E '^x' "$NETLIST" | sed 's/^/    /'
echo
say "The same inv1 drives ONE inv2 on net a (xa) and FOUR on net b (xb)."
say "Every inv2 output carries 0.2 pF."
beat

hr "2. Why one model is not enough by itself"
say "An edge-form model reads its delay from a table over input slew and"
say "output load. A fixed load parameter (C_LOAD_F) is measured once, at"
say "one instance -- right for that instance, wrong for every other one."
say "Net b carries four times net a's gate load, and the edge arrives"
say "about 100 ps later in ngspice. A model that cannot see that is wrong"
say "by about 100 ps on net b."
say ""
say "With --nets udn the load is a NET. Beside each signal net <sig> sits a"
say "load net <sig>_c: every receiver drives its own pin capacitance onto"
say "it, the composition drives the part no model owns (wire, explicit"
say "capacitors, other drivers held off), and the net's resolution adds"
say "them up. The driver reads the sum and picks its table rows from it."
beat

hr "3. One command"
say "  python3 -m spice2rnm netlists/inv_fanout.cir --hierarchical \\"
say "      --block-context isolated --nets udn --llm-block-function \\"
say "      --emit-uvm-ms --uvm-ms-lib $UVM_MS_LIB --emit-subckt-iface iface"
echo
say "--llm-block-function asks a model what each block is FOR. Here it is"
say "what names the two cells inverters, which is what gets them an"
say "edge-form model with a load axis -- without it each is fitted as a"
say "small-signal pole and there is no load to publish. It changes no"
say "measurement; the tables, pin capacitances and checks are all ngspice."
[ -n "${ANTHROPIC_API_KEY:-}" ] || say "(no ANTHROPIC_API_KEY set: if no other backend is configured, act 3 stops)"
echo
T0=$(date +%s)
( S2R_TIMEOUT=3000 s2r_run "$NETLIST" --hierarchical \
    --block-context isolated --nets udn --llm-block-function \
    --ngspice-bin "$NGSPICE" \
    --emit-uvm-ms --uvm-ms-lib "$UVM_MS_LIB" \
    --emit-subckt-iface "$IFACE" --out-dir "$OUT" > "$OUT/run.out" 2>&1 )
rc=$?
grep -E "block inv[12]:|publishes|superposition|SUCCESS|FAIL" "$OUT/run.out" \
  | sort -u | sed 's/^/    /'
if [ "$rc" -ne 0 ]; then
  echo
  say "MODEL GENERATION FAILED (exit $rc); see $OUT/run.out. Stopping here"
  say "rather than reporting anything from an earlier run."
  exit 1
fi
# THE POINT OF THE DEMO, asked of the output rather than assumed: a cell
# that came out as anything but an edge form has no load axis, and every
# act below would print blanks.
if ! grep -q "s2r_c" "$OUT/inv1/inv1.sv" 2>/dev/null; then
  echo
  say "inv1 WAS NOT MODELLED AS AN EDGE FORM, so it has no load net and"
  say "there is nothing to show. Most often the block-function advisor was"
  say "not reached; see $OUT/run.out. Stopping here."
  exit 1
fi
say ""
say "elapsed: $(( $(date +%s) - T0 )) s"
say ""
say "Each publishing pin's capacitance is measured in ngspice on the block"
say "alone, with its own output at the load it has in the parent -- the"
say "Miller charge through gate-drain depends on how far the output moves."
say "The superposition line is the generator checking that the pins plus"
say "the fixed part add up to the whole node, measured at once."
beat

hr "4. What the composition says"
say "The composed top, as generated -- the load nets and what it publishes:"
echo
grep -E "_c;|_c\)|C_FIXED|Fixed part" "$IFACE/netlist_top.sv" | sed 's/^ */    /' | head -24
beat

hr "5. Both fan-outs against ngspice"
TOL=$(python3 - "$OUT/inv1/uvm_ms/model_card.json" <<'PY'
import json, sys
print("%.2f" % (json.load(open(sys.argv[1]))["accuracy"]["delay_s"] * 1e12))
PY
)
say "Tolerance: ${TOL} ps, the model's own edge delay tolerance (the bound"
say "its UVM-MS edge check uses), not a number chosen for this page."
echo
if [ "$HAVE_CHECK" = 1 ]; then
say "With load nets -- what the tool generated:"
python3 "$CHECK" "$NETLIST" "$IFACE" "$OUT/comp" --nets a b --tol-ps "$TOL" \
  > "$OUT/comp.out" 2>&1
grep -E "^\s+net |tolerance|ERROR" "$OUT/comp.out" | sed 's/^/  /'
echo
say "The same top with the load nets removed -- every driver back on"
say "C_LOAD_F, the load measured at its first instance:"
python3 "$CHECK" "$NETLIST" "$IFACE" "$OUT/comp_nc" --nets a b --tol-ps "$TOL" \
  --no-load-nets > "$OUT/comp_nc.out" 2>&1
grep -E "^\s+net |tolerance|ERROR" "$OUT/comp_nc.out" | sed 's/^/  /'
else
  say "(skipped: no composition check script without S2R_SRC; logged above)"
fi
beat

hr "6. The environment it emitted, running"
say "inv1's UVM-MS environment carries a load_sum check: a sixth instance"
say "whose load net is driven by 0, 1, 3 or 8 publishers plus a fixed part,"
say "at totals inside and beyond the load axis, each against ngspice at"
say "that load. Coverage: publishers x region."
echo
MS_LOG="$OUT/uvm_ms_inv1.log"
( cd "$OUT/inv1/uvm_ms" && limit 3600 bash run_inv1_ms.sh > "$MS_LOG" 2>&1 )
grep -E "SB_SUMMARY\] (load_sum|edge|dc) |cg_load_sum|every expected bin|never hit|UVM_ERROR :|UVM_FATAL :|COMPILE FAILED|^ERROR" \
  "$MS_LOG" | sed 's/.*\] /    /' | sort -u
beat

hr "Summary"
pick() { grep -E "^\s+net $1 +$2 delay" "$3" | grep -oE '\( *[-+][0-9.]+\)' | tr -d '() '; }
say "net a (1 receiver)  : rise ${A_R:=$(pick a rise "$OUT/comp.out")} ps, fall ${A_F:=$(pick a fall "$OUT/comp.out")} ps against ngspice"
say "net b (4 receivers) : rise ${B_R:=$(pick b rise "$OUT/comp.out")} ps, fall ${B_F:=$(pick b fall "$OUT/comp.out")} ps against ngspice"
say "without load nets   : net b rise $(pick b rise "$OUT/comp_nc.out") ps, fall $(pick b fall "$OUT/comp_nc.out") ps"
say "tolerance           : ${TOL} ps"
say ""
say "one model of inv1, two instances, each on its own load -- published by"
say "its receivers and the composition, read at simulation time."
say ""
say "run: $OUT/result.json"
echo
