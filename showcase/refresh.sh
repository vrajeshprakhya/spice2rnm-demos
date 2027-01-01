#!/usr/bin/env bash
# Regenerate the showcase from the demos, so it can never go stale.
#
# Stale showcase artifacts would be exactly the model-drift problem the
# product exists to solve, so this is the only supported way to update
# this directory: run the demos, copy the deliverables, stamp the run.
# Hand-editing anything here other than README.md defeats the point.
#
#   ./refresh.sh              run all four demos, then curate and stamp
#   ./refresh.sh --no-run     curate from the existing run directories
#                             (only for iterating on the curation itself)
#   ./refresh.sh --only CASE  curate ONE case (lpf2, dcc2, pi, pll_cosim,
#                             pll_cosim_udn, pll_nocosim, bus12_sparams)
#                             and leave the
#                             others alone.
#                             Implies --no-run. STAMP is per case: this
#                             rewrites that case's line and carries the
#                             others forward unchanged.
#
# How spice2rnm is run, anywhere on the line (harness/s2r_cmd.sh):
#   --bin PATH                the compiled customer binary (SPICE2RNM_BIN)
#                             instead of the source tree $S2R; STAMP then
#                             records the binary's --version line
#   --s2r-src DIR             a source tree for the harness steps that
#                             import spice2rnm (S2R_SRC); without one in
#                             binary mode they are skipped, each logged
#   --no-llm                  drop every Claude option (S2R_NO_LLM=1)
set -eu
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEMOS="$(cd "$HERE/.." && pwd)"
RUNS="$HOME/s2r_runs"

# The binary switch and --no-llm may sit anywhere; what is left is parsed
# as before.
_rest=()
while [ $# -gt 0 ]; do
  case "$1" in
    --bin)     export SPICE2RNM_BIN="${2:-}"; shift 2 ;;
    --s2r-src) export S2R_SRC="${2:-}"; shift 2 ;;
    --no-llm)  export S2R_NO_LLM=1; shift ;;
    *)         _rest+=("$1"); shift ;;
  esac
done
set -- ${_rest[@]+"${_rest[@]}"}
S2R="${S2R:-$HOME/spice2rnm}"
NGSPICE="${NGSPICE:-$HOME/ngspice-install/bin/ngspice}"
export S2R_LOG_FILE="${S2R_LOG_FILE:-${TMPDIR:-/tmp}/spice2rnm_demos/refresh_s2r.log}"
. "$DEMOS/harness/s2r_cmd.sh"
# Python for the harness steps (numpy for the waveform pictures): the one
# spice2rnm runs under in source mode, else python3.
PY="${S2R_PYTHON:-python3}"
s2r_init

# --only <name> curates a single case. It implies --no-run: rebuilding one
# case from a run of all four would be the opposite of what was asked.
ONLY=""
if [ "${1:-}" = "--only" ]; then
  ONLY="${2:-}"
  [ -n "$ONLY" ] || { echo "--only needs a case name: lpf2, dcc2, pi, pll_cosim, pll_cosim_udn, pll_nocosim or bus12_sparams"; exit 1; }
  set -- --no-run
fi

if [ "${1:-}" != "--no-run" ]; then
  ( cd "$DEMOS" && ./run_all.sh ) | tee /tmp/showcase_run_summary.txt
else
  echo "curating from existing run directories (--no-run)"
  # KEEP a summary that still describes these run directories. Blanking it
  # is why STAMP has carried a date with no run behind it: a curation that
  # did not re-run everything published a stamp saying nothing about what
  # produced the artifacts. Kept only when it is NEWER than the newest run
  # directory it would be attached to, so a summary left over from an
  # unrelated run is still discarded rather than misattributed.
  newest=""
  for d in "$RUNS"/lpf2 "$RUNS"/dcc2 "$RUNS"/demo3_pi "$RUNS"/demo4_pll; do
    [ -d "$d" ] || continue
    if [ -z "$newest" ] || [ "$d" -nt "$newest" ]; then newest="$d"; fi
  done
  if [ -s /tmp/showcase_run_summary.txt ] && [ -n "$newest" ] \
     && [ /tmp/showcase_run_summary.txt -nt "$newest" ]; then
    echo "  keeping the run summary: it is newer than every run directory "\
         "being published, so it describes them"
  else
    echo "  no run summary newer than the run directories; STAMP will say "\
         "so rather than carry one that describes a different run"
    : > /tmp/showcase_run_summary.txt
  fi
fi

# Deliverables and evidence only. The run directories also hold
# characterisation scratch, compiled simulator objects and DPI shims;
# a customer evaluating output quality wants the files they would keep,
# not the build products.
curate() {  # src-dir, dest-name
  local src="$RUNS/$1" dst="$HERE/$2"
  [ -d "$src" ] || { echo "MISSING run dir: $src (run the demos first)"; exit 1; }
  rm -rf "$dst"
  mkdir -p "$dst"
  local n=0 f
  for f in "$src"/*.sv "$src"/*.svh "$src"/run_*.sh \
           "$src"/result.json "$src"/pipeline.txt; do
    [ -f "$f" ] || continue
    cp "$f" "$dst/"
    n=$((n + 1))
  done
  # A curation that copied nothing is a broken refresh, not an empty case.
  [ "$n" -ge 3 ] || { echo "curation for $2 found only $n file(s)"; exit 1; }
  echo "  $2: $n files"
}

# The picture a reader sees first: the circuit and the model drawn on top
# of each other. Built from the run's own files by harness/wave_bundle.py,
# which also writes the waveform files (FST) a reader can open and zoom.
# Only the pictures and their README are published: the SVGs are about
# 100 KB each, while the chirp's waveform file is 7 MB and, like the
# traces in equivalence/, is rebuilt by one command rather than committed.
curate_waveforms() {  # case, dest-name
  local dst="$HERE/$2/waveforms" want_svg=1
  if "$PY" "$DEMOS/harness/pll_wave.py" --cases | tr ' ' '\n' | grep -qx "$1"; then
    want_svg=0
    # Demo 4b's PLL: the loop holding lock (re-run with a recording, about
    # two minutes) and each block it was built from, circuit vs model.
    "$PY" "$DEMOS/harness/pll_wave.py" "$1" --out "$RUNS/$1_wave" \
      | sed 's/^/  /' || { echo "pll_wave.py failed for $1"; exit 1; }
  else
    "$PY" "$DEMOS/harness/wave_bundle.py" "$1" --out "$RUNS/$1_wave" \
      | sed 's/^/  /' || { echo "wave_bundle.py failed for $1"; exit 1; }
    # The UVM-MS run as waveforms, into the same folder (after wave_bundle,
    # which starts the folder empty). It re-runs the generated environment
    # with a recording, so it takes minutes, not seconds.
    if "$PY" "$DEMOS/harness/uvm_wave.py" --cases | tr ' ' '\n' | grep -qx "$1"; then
      "$PY" "$DEMOS/harness/uvm_wave.py" "$1" --out "$RUNS/$1_wave" \
        | sed 's/^/  /' || { echo "uvm_wave.py failed for $1"; exit 1; }
    fi
  fi
  # vcd2fst stamps the date inside every .fst, so a re-curated file whose
  # waveform did not change would still be new bytes, and a new 0.2 MB in
  # history each time. Keep the old file when only that date differs.
  local keep
  keep=$(mktemp -d)
  cp "$dst"/*.fst "$keep/" 2>/dev/null || true
  rm -rf "$dst"
  mkdir -p "$dst"
  # (not every bundle has pictures: the PLL's are all zoomable pages)
  local w
  for w in "$RUNS/$1_wave"/*.svg "$RUNS/$1_wave"/*.html "$RUNS/$1_wave"/README.txt; do
    [ -e "$w" ] && cp "$w" "$dst/"
  done
  [ -f "$dst/README.txt" ] || { echo "no README.txt in $RUNS/$1_wave"; exit 1; }
  # Waveform files go in git only while small: each refresh that changes
  # one adds its full size to history forever. Bigger ones ride on a
  # GitHub Release instead, and the README says so.
  local f big=""
  for f in "$RUNS/$1_wave"/*.fst; do
    [ -e "$f" ] || continue
    if [ "$(wc -c < "$f" | tr -d " ")" -le 1048576 ]; then
      cp "$f" "${f%.fst}.gtkw" "$dst/"
      local old="$keep/$(basename "$f")"
      if [ -f "$old" ] && command -v fst2vcd >/dev/null \
         && cmp -s <(fst2vcd -f "$old" 2>/dev/null | sed '/^\$date/,/\$end/d') \
                   <(fst2vcd -f "$f" 2>/dev/null | sed '/^\$date/,/\$end/d'); then
        cp "$old" "$dst/"   # same waveform: keep the committed bytes
      fi
    else
      big="$big $(basename "$f") $(basename "${f%.fst}.gtkw")"
    fi
  done
  rm -rf "$keep"
  if [ -n "$big" ]; then
    printf '%s\n' "" \
      "Not in this folder (over 1 MB, so kept out of git history): download" \
      "them from the repository's Releases page, tag waveforms-$1-<date>:" \
      " $big" >> "$dst/README.txt"
  fi
  local n p
  n=$(ls "$dst"/*.svg 2>/dev/null | wc -l)
  p=$(ls "$dst"/*.html 2>/dev/null | wc -l)
  # Every bundle has zoomable pages; wave_bundle.py's must also have still
  # pictures (pll_wave.py draws none).
  [ "$p" -ge 1 ] && [ "$n" -ge "$want_svg" ] || { echo "waveform curation for $2 found no pictures or pages"; exit 1; }
  echo "  $2/waveforms: $n pictures, $p zoomable pages"
}

# REFUSE A RUN FROM ANOTHER spice2rnm. run_all.sh does not make the udn
# PLL (./demo_4a_pll_cosim.sh --nets udn) or pll_nocosim
# (./demo_4b_pll_nocosim.sh), so a full refresh curates whatever run of
# theirs is lying around -- and once stamped a 0.3.0 showcase with two
# cases from a 0.2.0 run. In binary mode every run's manifest.json records
# the binary's --version line (spice2rnm_run.version); a case whose run names another spice2rnm
# stops the refresh here, before anything is copied. S2R_ALLOW_STALE=1
# curates it anyway (the STAMP then says nothing true about that case).
if s2r_is_binary && [ "${S2R_ALLOW_STALE:-0}" != 1 ]; then
  stale=""
  for pair in lpf2:lpf2 dcc2:dcc2 pi:demo3_pi pll_cosim:demo4_pll \
              pll_cosim_udn:demo4_pll_udn pll_nocosim:demo4b_pll \
              bus12_sparams:bus12_sparams; do
    c=${pair%%:*}; d=${pair#*:}
    [ -z "$ONLY" ] || [ "$ONLY" = "$c" ] || continue  # want() is defined further down
    m="$RUNS/$d/manifest.json"
    [ -f "$m" ] || continue
    v=$("$PY" -c 'import json,sys; d = json.load(open(sys.argv[1])); print((d.get("spice2rnm_run") or {}).get("version", ""))' "$m" 2>/dev/null)
    [ "$v" = "$S2R_IDENT" ] && continue
    echo "STALE RUN: $c would be curated from $RUNS/$d, made by \"${v:-unknown}\", not \"$S2R_IDENT\""
    stale="$stale $c"
  done
  if [ -n "$stale" ]; then
    echo "refusing to curate:$stale. Re-run them on this spice2rnm first"
    echo "  (pll_cosim_udn: ./demo_4a_pll_cosim.sh --nets udn; pll_nocosim: ./demo_4b_pll_nocosim.sh),"
    echo "  then ./showcase/refresh.sh --only CASE for each. S2R_ALLOW_STALE=1 overrides."
    exit 1
  fi
fi

# The house-style case is not one of the demos: it is the same circuit as
# lpf2, generated a second time against the sample library in house_lib/,
# so the two directories can be diffed. Generated here rather than in a
# demo because it demonstrates an ADOPTION path, not a modelling one --
# and because its whole point is to sit next to lpf2 for comparison.
#
# Generated DIRECTLY into its published location, unlike the demo cases,
# and for a reason: the conformed run script references the house package
# by a path relative to itself, so that the artifact and the library it
# joined can be published, moved or copied together. Generating in a
# scratch directory and copying here afterwards would bake in a path
# correct for a directory this case does not live in.
if [ "${1:-}" != "--no-run" ] && [ "${S2R_NO_LLM:-0}" = 1 ]; then
  # Its whole point is --style-from, which --no-llm drops: generated
  # without it the case is plain lpf2 again, so it is not regenerated.
  s2r_skip "house-style case (lpf2_house)" "--no-llm drops --style-from, which is what this case demonstrates; the published copy is left as it was"
elif [ "${1:-}" != "--no-run" ]; then
  # --sim went away with the second simulator: spice2rnm 01ea4a9 ("one
  # simulator: xezim, and no Icarus anywhere") removed the flag, and this
  # kept passing it. argparse rejects an unknown flag outright, so the full
  # refresh has been failing here since -- while ./refresh.sh --no-run, which
  # skips this block, kept working. A path exercised only by the shorter
  # invocation is a path nobody runs until it matters.
  echo "generating the house-style case:"
  rm -rf "$HERE/lpf2_house"
  # The checkout's work/rc_lpf2.cir in source mode, as always; a binary has
  # no checkout, so this repo's copy (byte-identical) in binary mode.
  HOUSE_NETLIST=work/rc_lpf2.cir
  s2r_is_binary && HOUSE_NETLIST="$DEMOS/netlists/rc_lpf2.cir"
  ( s2r_cd && s2r_run "$HOUSE_NETLIST" \
      --out-dir "$HERE/lpf2_house" \
      --input-node vin --output-node vout \
      --ngspice-bin "$NGSPICE" \
      --emit-uvm-ms --emit-assertions --style-from "$HERE/house_lib" \
      --model-ports house --llm-block-function ) \
    | grep -E "house style|SUCCESS|FAILED" | sed 's/^/  /'
  # Same whitelist curate() applies, but in place: characterisation
  # scratch, waveform dumps and build products are not deliverables.
  find "$HERE/lpf2_house" -mindepth 1 -maxdepth 1 -type d -exec rm -rf {} +
  find "$HERE/lpf2_house" -mindepth 1 -maxdepth 1 -type f \
    ! -name '*.sv' ! -name '*.svh' ! -name 'run_*.sh' \
    ! -name 'result.json' ! -name 'pipeline.txt' -delete
  n=$(ls "$HERE/lpf2_house" | wc -l)
  [ "$n" -ge 3 ] || { echo "house-style case produced only $n file(s)"; exit 1; }
  echo "  lpf2_house: $n files"

fi

# The PLL curates differently, for two reasons.
#
# ITS DELIVERABLES ARE NOT AT THE RUN ROOT. The other three are single
# blocks and write their model beside their result.json; a hierarchical run
# writes one model per block in that block's own directory, plus the
# composed analog top under loop/analog. curate()'s root glob finds none of
# them and would trip its own "found only 0 files" guard.
#
# AND IT IS OPTIONAL. It needs the co-simulation it models -- RTL, the DPI
# bridge, a shared libngspice -- which the other three do not. curate()
# exits 1 on a missing run directory, which would mean nobody without that
# co-simulation could refresh this showcase at all. So a missing PLL run is
# reported and skipped.
# A block environment's run script names its model as ../<name>.sv,
# which is where the model sits in the RUN tree. A curated copy puts
# every model at the case root instead, so the published environment
# fails on its first file -- while working perfectly in the tree it
# was generated in, which is the worst shape such a defect takes.
# Placing a copy where the script looks costs a few kilobytes and is
# the difference between a directory that runs and one that lists.
#
# ro_vco needs none of this: its model and its environment share a
# directory in the run, so they are curated together. Nor does the
# co-simulation environment, which finds its sources on a search path.
place_block_models() {  # dest-case-dir, block...
  local dst=$1 blk; shift
  for blk in "$@"; do
    [ -d "$dst/env/$blk/uvm_ms" ] || continue
    # A CELL IS <block>.sv, which is also exactly what the environment's
    # run script asks for: run_inv2_ms.sh names ../inv2.sv. A run made
    # before cells wrote <block>_rnm.sv instead, and is still curated.
    if [ -f "$dst/$blk.sv" ]; then
      cp "$dst/$blk.sv" "$dst/env/$blk/"
    elif [ -f "$dst/${blk}_rnm.sv" ]; then
      cp "$dst/${blk}_rnm.sv" "$dst/env/$blk/"
    fi
  done
  # --nets udn: every environment also compiles the nets package, named
  # ../../s2r_nets_pkg.sv from env/<blk>/uvm_ms/ and ../s2r_nets_pkg.sv
  # from ro_vco's env/ro_vco/ -- both env/s2r_nets_pkg.sv here.
  if [ -f "$dst/s2r_nets_pkg.sv" ] && [ -d "$dst/env" ]; then
    cp "$dst/s2r_nets_pkg.sv" "$dst/env/"
  fi
  # --nets ee with a measured-curve driver or an RC network: s2r_ee_pkg.sv,
  # s2r_pwl_pkg.sv and s2r_rc_pkg.sv are compiled right after the nets
  # package, from the same place.
  for pkg in s2r_ee_pkg.sv s2r_pwl_pkg.sv s2r_rc_pkg.sv; do
    if [ -f "$dst/$pkg" ] && [ -d "$dst/env" ]; then cp "$dst/$pkg" "$dst/env/"; fi
  done
  return 0
}

curate_pll() {  # src-dir, dest-name
  local src="$RUNS/$1" dst="$HERE/$2"
  if [ ! -d "$src" ]; then
    echo "  $2: SKIPPED -- no run at $src (demo 4a needs the co-simulation)"
    return 0
  fi
  rm -rf "$dst"
  mkdir -p "$dst"
  local n=0 f d blk
  # One model per block, from wherever the block wrote it. A cell is
  # <block>/<block>.sv and carries the boundary inside it; a run made
  # before cells wrote a core plus a <block>_iface.sv wrapper beside it,
  # under <block>/<block>_*_rnm.sv. Both are read, for the same reason
  # the cosim/loop pair below is read both ways.
  for f in "$src"/*/*_rnm.sv; do
    [ -f "$f" ] || continue
    cp "$f" "$dst/"; n=$((n + 1))
  done
  for d in "$src"/*/; do
    blk=$(basename "$d")
    [ -f "$d$blk.sv" ] || continue
    cp "$d$blk.sv" "$dst/"; n=$((n + 1))
  done
  # The composed analog top and the interfaces it instantiates: the thing
  # the RTL actually binds to, which no single block file is.
  #
  # cosim/, not loop/. This function was written an hour before spice2rnm
  # renamed that directory, and then silently curated six files instead of
  # eleven -- the guard below only fires under three, so a case missing its
  # composed top passed. Both spellings are accepted because a run made
  # before the rename still has loop/, and a showcase that cannot curate
  # last week's run is a worse answer than one that reads both.
  for f in "$src"/cosim/analog/*.sv "$src"/loop/analog/*.sv; do
    [ -f "$f" ] || continue
    cp "$f" "$dst/"; n=$((n + 1))
  done
  for f in "$src"/result.json; do
    [ -f "$f" ] || continue
    cp "$f" "$dst/"; n=$((n + 1))
  done
  # A hierarchical case is its blocks AND the top that composes them, so
  # name what must be there rather than counting to three. Three was
  # curate()'s floor for a single-block case; here it passed a PLL missing
  # every interface file, because the analog glob still said loop/ after
  # spice2rnm renamed that directory to cosim/.
  # The generated environments: per block, and for the whole system.
  local envdir
  # ro_vco/uvm_ms for a run made after the oscillator's environment moved
  # under uvm_ms/ where every other block's already was; plain ro_vco for
  # one made before it. Both, for the reason the cosim/loop pair above is
  # read both ways. Reading only the new spelling would have published
  # this case with the oscillator's model in env/ro_vco/ and no
  # environment beside it, which is what the named guard below now
  # catches instead of counting files.
  # cpump and lpfilt as well: spice2rnm has generated their environments
  # since 79135de, and a published case should carry every one it made.
  for envdir in inv1/uvm_ms inv2/uvm_ms ro_vco/uvm_ms ro_vco cpump/uvm_ms lpfilt/uvm_ms cosim/uvm_ms; do
    [ -d "$src/$envdir" ] || continue
    for f in "$src/$envdir"/*.sv "$src/$envdir"/*.svh "$src/$envdir"/*.sh; do
      [ -f "$f" ] || continue
      mkdir -p "$dst/env/$envdir"
      cp "$f" "$dst/env/$envdir/"; n=$((n + 1))
    done
  done
  # Named, not counted. A file count cannot tell the difference between a
  # composed top and a block model, which is how this case published a
  # complete-looking directory with no environment in it.
  for want in netlist_top.sv result.json; do
    [ -f "$dst/$want" ] || { echo "curation for $2 has no $want"; exit 1; }
  done
  # THE MODELS, NAMED. netlist_top.sv instantiates these three by name,
  # so a case that published the top without them is a case that cannot
  # compile -- and a file count cannot see it, which is why the count
  # below is not what asks. Either spelling satisfies this: <block>.sv
  # for a cell, <block>_*_rnm.sv for a run made before them.
  for want in cpump lpfilt ro_vco; do
    [ -f "$dst/$want.sv" ] || ls "$dst/$want"_*rnm.sv >/dev/null 2>&1 || {
      echo "curation for $2 has no model for block $want, which" \
           "netlist_top.sv instantiates"; exit 1; }
  done
  place_block_models "$dst" inv1 inv2 ro_vco cpump lpfilt
  # The oscillator's, named rather than counted, in whichever of the two
  # places the run wrote it. A count cannot tell an environment from the
  # model file that would be all that landed there.
  [ -d "$dst/env/ro_vco/uvm_ms" ] || [ -f "$dst/env/ro_vco/ro_vco_ms_pkg.sv" ] || {
    echo "curation for $2 has no OSCILLATOR environment: neither"          "env/ro_vco/uvm_ms/ nor a flat env/ro_vco/ro_vco_ms_pkg.sv"; exit 1; }
  [ -d "$dst/env/cosim/uvm_ms" ] || {
    echo "curation for $2 has no SYSTEM environment (env/cosim/uvm_ms) --" \
         "the composed case's whole point is that the RTL and the models" \
         "are checked together, and that is what publishes it"; exit 1; }
  [ "$n" -ge 8 ] || { echo "curation for $2 found only $n file(s); expected the"\
                          " block models and the composed top"; exit 1; }
  echo "  $2: $n files"
}

echo "curating:"
# ---------------------------------------------------------------- equivalence
# The evidence behind each case study's equivalence figure.
#
# WHAT IS PUBLISHED AND WHAT IS NOT. The full traces are large -- the
# filter's aligned comparison is 18.6 MB and its generated testbench 18 MB,
# the duty corrector's waveform dump 11.7 MB, the interpolator's code sweep
# 14 MB: about 80 MB across four cases. Git history is permanent, and
# refresh.sh regenerates all of it in half an hour, so publishing it would
# cost every future clone that size forever in exchange for something a
# reader can produce themselves.
#
# So this publishes the part that cannot be regenerated from the models
# alone -- the simulator and SPICE logs that say what actually ran, and the
# verdict with its numbers -- plus a MANIFEST naming every file that was
# NOT published, with its size and where it comes from. A reader can see
# exactly what exists, what it weighs, and the command that recreates it.
# Above this a comparison table is a trace, not a table: the waveform
# route writes one row per simulator timestep (18.6 MB for the filter),
# while the point-wise routes write one row per measured point (65 KB for
# the RC network, under 1 KB for the phase sweep).
COMPARE_MAX_BYTES=262144

# The no-co-simulation PLL. Same circuit as curate_pll's, run the other
# way: bands declared from the specification instead of probed, the loop
# closed in pure SystemVerilog, and a UVM-MS environment over the whole
# loop rather than over a co-simulation boundary.
#
# Its environment needs the composed models AND the RTL to compile, so
# both are published beside it. An environment that cannot be run is a
# listing, not an artifact.
curate_nocosim() {  # src-dir, dest-name
  local src="$RUNS/$1" dst="$HERE/$2" n=0 f envdir
  [ -d "$src" ] || { echo "  $2: no run at $src -- skipped"; return 0; }
  rm -rf "$dst"; mkdir -p "$dst"

  # The models, and the top that composes them. A cell is
  # <block>/<block>.sv; a pre-cells run wrote <block>/<block>_*_rnm.sv
  # with a wrapper beside it. Both spellings, as above.
  local d blk
  for f in "$src"/*/*_rnm.sv "$src"/rtl_loop/analog/*.sv "$src"/result.json; do
    [ -f "$f" ] || continue
    cp "$f" "$dst/"; n=$((n + 1))
  done
  for d in "$src"/*/; do
    blk=$(basename "$d")
    [ -f "$d$blk.sv" ] || continue
    cp "$d$blk.sv" "$dst/"; n=$((n + 1))
  done
  # The loop harness: one SystemVerilog file and the script that runs it.
  for f in "$src"/rtl_loop/loop/*; do
    [ -f "$f" ] || continue
    mkdir -p "$dst/loop"; cp "$f" "$dst/loop/"; n=$((n + 1))
  done
  # Every generated environment: three per block, one over the loop.
  # ro_vco/uvm_ms for a run made after the oscillator's environment moved
  # under uvm_ms/ where every other block's already was; plain ro_vco for
  # one made before it. Both, for the reason the cosim/loop pair above is
  # read both ways. Reading only the new spelling would have published
  # this case with the oscillator's model in env/ro_vco/ and no
  # environment beside it, which is what the named guard below now
  # catches instead of counting files.
  for envdir in inv1/uvm_ms inv2/uvm_ms ro_vco/uvm_ms ro_vco rtl_loop/uvm_ms; do
    [ -d "$src/$envdir" ] || continue
    for f in "$src/$envdir"/*.sv "$src/$envdir"/*.svh "$src/$envdir"/*.sh; do
      [ -f "$f" ] || continue
      mkdir -p "$dst/env/$envdir"
      cp "$f" "$dst/env/$envdir/"; n=$((n + 1))
    done
  done
  place_block_models "$dst" inv1 inv2 ro_vco cpump lpfilt

  # The customer's RTL and the specification, because the loop
  # environment compiles the first and is judged against the second.
  for f in "$RUNS/${1}_deck"/pfd.sv "$RUNS/${1}_deck"/divn.sv \
           "$RUNS/${1}_deck"/pll_spec.md; do
    [ -f "$f" ] || continue
    mkdir -p "$dst/rtl"; cp "$f" "$dst/rtl/"; n=$((n + 1))
  done
  # AND THE DERIVATION RECORD, which is what used to be a
  # hand-written loop spec sitting in this repo. The loop's wiring
  # is worked out from the circuit and the RTL now, so this file is
  # the only published account of how the thing in loop/ came to be
  # wired that way, and of which field came from which measurement.
  # Named, not globbed: if the tool stops writing it, this should
  # stop publishing a stale copy beside today's loop.
  for f in rtl_loop_derivation.json rtl_loop_derivation.alternate.json; do
    src="$RUNS/$1/rtl_loop/$f"
    [ -f "$src" ] || continue
    mkdir -p "$dst/loop"; cp "$src" "$dst/loop/"; n=$((n + 1))
  done

  # Named, not counted: the environment is the point of this case.
  # The oscillator's, named rather than counted, in whichever of the two
  # places the run wrote it. A count cannot tell an environment from the
  # model file that would be all that landed there.
  [ -d "$dst/env/ro_vco/uvm_ms" ] || [ -f "$dst/env/ro_vco/ro_vco_ms_pkg.sv" ] || {
    echo "curation for $2 has no OSCILLATOR environment: neither"          "env/ro_vco/uvm_ms/ nor a flat env/ro_vco/ro_vco_ms_pkg.sv"; exit 1; }
  [ -d "$dst/env/rtl_loop/uvm_ms" ] || {
    echo "curation for $2 has no LOOP environment (env/rtl_loop/uvm_ms) --" \
         "that is what distinguishes this case from the co-simulated one"; exit 1; }
  for want in netlist_top.sv result.json; do
    [ -f "$dst/$want" ] || { echo "curation for $2 has no $want"; exit 1; }
  done
  echo "  $2: $n files"
}

curate_equivalence() {  # run-dir, dest-name, [subdir ...]
  local src="$1" name="$2"; shift 2
  local dst="$HERE/$name/equivalence"
  rm -rf "$dst"; mkdir -p "$dst"
  local man="$dst/MANIFEST.txt"
  {
    echo "Equivalence evidence for $name"
    echo
    echo "PUBLISHED HERE: the logs of what ran, the per-point comparison"
    echo "tables the verdict is computed from, and the verdict itself."
    echo "NOT PUBLISHED: the traces below. They are regenerated by"
    echo "  cd .. && ./refresh.sh          (about 34 minutes, all four cases)"
    echo
  } > "$man"
  local sub d f n=0
  for sub in "$@"; do
    d="$src/$sub"
    [ -d "$d" ] || continue
    for f in $(cd "$d" && find . -type f | sort); do
      case "$f" in
        # Traces that happen to be named like evidence. boundary.log is
        # 116,018 co-simulation samples; a coverage DB is not a verdict.
        *boundary.log|*xezim_cov.json)
          printf '  %10s  %s\n' "$(wc -c < "$d/$f" | tr -d " ")" "$sub/${f#./}" >> "$man" ;;
        # The comparison tables: one row per measured point, which is what
        # the verdict is computed from and what a reader would recompute
        # it from. Published whatever they are called.
        *_compare.csv|*compare.csv)
          if [ "$(wc -c < "$d/$f" | tr -d " ")" -le "$COMPARE_MAX_BYTES" ]; then
            mkdir -p "$dst/$sub/$(dirname "$f")"
            cp "$d/$f" "$dst/$sub/$f"; n=$((n + 1))
          else
            printf '  %10s  %s\n' "$(wc -c < "$d/$f" | tr -d " ")" "$sub/${f#./}" >> "$man"
          fi ;;
        *.log|*ngspice.log|*.json)
          mkdir -p "$dst/$sub/$(dirname "$f")"
          cp "$d/$f" "$dst/$sub/$f"; n=$((n + 1)) ;;
        *)
          printf '  %10s  %s\n' "$(wc -c < "$d/$f" | tr -d " ")" "$sub/${f#./}" >> "$man" ;;
      esac
    done
  done
  # The verdict itself, lifted from the run's own result.json rather than
  # retyped: a number in this directory that disagrees with the run that
  # produced it would be worse than no number.
  # The CURATED result.json where there is one. It and the run's are the
  # same file when a case is curated end to end, and they diverge the
  # moment one is re-curated against a different run -- at which point a
  # verdict taken from the run would describe numbers appearing nowhere
  # else in the directory holding it.
  local rj="$HERE/$name/result.json"
  [ -f "$rj" ] || rj="$src/result.json"
  if [ -f "$rj" ]; then
    "$PY" - "$rj" > "$dst/verdict.txt" 2>/dev/null <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))["result"]
def eq(e, label):
    # Each route reports the figures ITS check produces. The first version
    # printed rms/max/threshold for everything and rendered the phase
    # route as "rms=None max=None threshold=None" -- three absences where
    # the route has a perfectly good number, because the template was
    # written for the waveform route and applied to all of them.
    if not isinstance(e, dict):
        return
    if not e.get("checked"):
        print("%-22s NOT CHECKED  %s"
              % (label, "; ".join(e.get("errors") or []) or "")); return
    verdict = "PASS" if e.get("success") else "FAIL"
    metric = e.get("metric")
    if e.get("worst_error_s") is not None:
        print("%-22s %s  metric=%s  worst=%.4g ps at code %s  tolerance=%.4g ps"
              % (label, verdict, metric, e["worst_error_s"] * 1e12,
                 e.get("worst_code"), (e.get("tolerance_s") or 0.0) * 1e12))
    elif metric == "timing" and (e.get("timing") or {}).get("duty_error_pp") is not None:
        # A timing verdict is decided by duty error. The rms figure is
        # printed after it as reported, not judged, as the oscillator line
        # does for its whole-range number.
        tm = e["timing"]
        extra = ""
        for d in ("rise", "fall"):
            if tm.get("edge_mean_%s_s" % d) is not None:
                extra += "  %s_mean=%+.2fps worst=%+.2fps" % (
                    d, tm["edge_mean_%s_s" % d] * 1e12,
                    tm["edge_worst_%s_s" % d] * 1e12)
        print("%-22s %s  metric=timing  duty_error=%.3fpp  threshold=%.3fpp%s"
              "  (rms %.4g against %s, reported not judged)"
              % (label, verdict, abs(tm["duty_error_pp"]),
                 e.get("timing_threshold_pp") or 0.5, extra,
                 e.get("rms_error_norm"), e.get("threshold")))
    elif e.get("rms_error_norm") is not None:
        print("%-22s %s  metric=%s  rms=%s  max=%s  threshold=%s"
              % (label, verdict, metric, e.get("rms_error_norm"),
                 e.get("max_error_norm"), e.get("threshold")))
    else:
        # Every other route scores a PERCENTAGE against its own bar. Read
        # whichever worst it recorded rather than adding a branch per
        # route: the held-out figure first where there is one, because a
        # table is exact at its own breakpoints and the held-out points
        # are the ones it never saw.
        # The JUDGED figure first. An oscillator records three held-out
        # numbers and the gate takes the one measured inside the band the
        # loop actually uses; printing the widest instead put a 4.987%
        # beside a 2% threshold and a PASS, which reads as a
        # contradiction even though all three numbers are right.
        worst = next((k for k in ("worst_pct_holdout_band",
                                  "worst_pct_holdout", "worst_pct",
                                  "rms_pct") if e.get(k) is not None), None)
        if worst is None:
            print("%-22s %s  metric=%s  (no figure recorded)"
                  % (label, verdict, metric))
        else:
            extra = ""
            # Reported, not judged: the model IS this wrong somewhere,
            # outside where the loop goes, and that is worth saying.
            if worst == "worst_pct_holdout_band" and \
                    e.get("worst_pct_holdout") is not None:
                extra = ("  (whole range %.4g%%, reported not judged)"
                         % e["worst_pct_holdout"])
            if e.get("worst_state") is not None:
                extra = "  at state %s" % e["worst_state"]
            print("%-22s %s  metric=%s  %s=%.4g%%  threshold=%s%%%s"
                  % (label, verdict, metric,
                     worst.replace("worst_pct_holdout_band", "worst_in_band")
                          .replace("_pct", ""),
                     e[worst], e.get("threshold_pct"), extra))
eq(r.get("equivalence"), "equivalence")
for row in r.get("block_results") or []:
    eq(((row.get("pipeline_result") or {}).get("equivalence")), row["block"]["name"])
for key in ("vco_results", "cp_results", "rc_results"):
    for nm, v in (r.get(key) or {}).items():
        eq(v.get("equivalence"), nm)
c = r.get("cosim_system_equivalence")
if isinstance(c, dict) and c.get("checked"):
    print("%-22s %s  boundary_samples=%s"
          % ("cosim system", c.get("verdict"), c.get("boundary_samples")))
PY
    [ -s "$dst/verdict.txt" ] || rm -f "$dst/verdict.txt"
  fi
  echo "  $name/equivalence: $n file(s) published, $(grep -c '^  ' "$man") trace(s) manifested"
}

# The 12-port case is a MODEL from a Touchstone file, not a netlist: the
# generated SystemVerilog and its package, the fitted model, the tool's
# report and verdict on the eight n-port rules, the fit's log, and the race
# against SPICE. What is not published is the input itself and the traces:
# the Touchstone file is 28 MB and harness/make_bus.py writes it again,
# byte for byte, in seconds; the waveform runs behind rules 5-8 are 18 MB.
# Both are named with their sizes in MANIFEST.txt.
curate_bus12() {  # src-dir, dest-name
  local src="$RUNS/$1" dst="$HERE/$2"
  [ -d "$src" ] || { echo "MISSING run dir: $src (run demo_7 first)"; return 0; }
  rm -rf "$dst"; mkdir -p "$dst"
  local n=0 f ts="$src/fit/touchstone"
  for f in "$ts"/*.sv "$ts"/bus6_model.json "$ts"/bus6_report.txt \
           "$ts"/bus6_verdict.json "$src"/fit.log "$src"/race.log; do
    [ -f "$f" ] || continue
    cp "$f" "$dst/"; n=$((n + 1))
  done
  # race_w.py's record of every run (setup, sim, total, instructions, the
  # pairing it checked, each run's gap against the exact response).
  if [ -f "$src/race/race.json" ]; then cp "$src/race/race.json" "$dst/"; n=$((n + 1)); fi
  {
    echo "Not published for $2, with sizes in bytes:"
    echo
    printf '  %10s  %s\n' "$(wc -c < "$src/bus6.s12p")" \
      "bus6.s12p  (python3 harness/make_bus.py 6 bus6.s12p writes it again)"
    (cd "$src" && find fit/touchstone/waveforms race -type f 2>/dev/null | sort) |
      while read -r f; do printf '  %10s  %s\n' "$(wc -c < "$src/$f")" "$f"; done
  } > "$dst/MANIFEST.txt"
  # Named, not counted: the model, its nets, the verdict on it, and the race.
  # The nets: --nets udn (spice2rnm's default since #149) gives s2r_nets_pkg.sv
  # plus the terminations in s2r_nport_terms.sv; --nets legacy gives
  # s2r_nport_pkg.sv, which holds both.
  if [ -f "$dst/s2r_nets_pkg.sv" ]; then nets="s2r_nets_pkg.sv s2r_nport_terms.sv"
  else nets="s2r_nport_pkg.sv"; fi
  for need in bus6.sv $nets bus6_verdict.json race.log; do
    [ -f "$dst/$need" ] || { echo "curation for $2 has no $need"; exit 1; }
  done
  echo "  $2: $n files"
}

# ONLY is set by --only <name>: curate that case and leave the rest of the
# showcase untouched. Re-publishing one case should not mean re-publishing
# three others from whatever run directories happen to be lying around.
want() { [ -z "${ONLY:-}" ] || [ "${ONLY}" = "$1" ]; }

want lpf2 && curate lpf2      lpf2
want dcc2 && curate dcc2      dcc2
want pi   && curate demo3_pi  pi
want pll_cosim && curate_pll demo4_pll pll_cosim
# The same PLL generated with --nets udn (spice2rnm's s2r_nets_pkg: one-way
# nets on s2r_v, the two-way dra as a Norton pair). Like pll_nocosim it is
# curated from its own run, ./demo_4a_pll_cosim.sh --nets udn, which
# run_all.sh does not make; without one it is SKIPPED, not stale.
want pll_cosim_udn && curate_pll demo4_pll_udn pll_cosim_udn
want pll_nocosim && curate_nocosim demo4b_pll pll_nocosim
want bus12_sparams && curate_bus12 bus12_sparams bus12_sparams

echo "curating waveform pictures:"
want lpf2 && curate_waveforms lpf2 lpf2
want pll_nocosim && curate_waveforms pll_nocosim pll_nocosim

echo "curating equivalence evidence:"
want lpf2 && curate_equivalence "$HOME/s2r_runs/lpf2"     lpf2  equivalence
want dcc2 && curate_equivalence "$HOME/s2r_runs/dcc2"     dcc2  equivalence
# BOTH: the per-code sweep directories, and equivalence/, which is where
# the phase check writes its comparison table. Naming only code_sweep
# published a manifest and no evidence -- nothing under it is a log or a
# table, because the check moved and this line did not follow it.
want pi && curate_equivalence "$HOME/s2r_runs/demo3_pi" pi    code_sweep equivalence
want pll_cosim && curate_equivalence "$HOME/s2r_runs/demo4_pll" pll_cosim \
    inv1/equivalence inv2/equivalence lpfilt/equivalence \
    ro_vco/_vco_equiv cpump/_cp_equiv cosim/model cosim/golden \
    ro_vco/_jitter_control ro_vco/_jitter_supply
want pll_cosim_udn && [ -d "$HOME/s2r_runs/demo4_pll_udn" ] \
  && curate_equivalence "$HOME/s2r_runs/demo4_pll_udn" pll_cosim_udn \
    inv1/equivalence inv2/equivalence lpfilt/equivalence \
    ro_vco/_vco_equiv cpump/_cp_equiv cosim/model cosim/golden \
    ro_vco/_jitter_control ro_vco/_jitter_supply
# The same five, minus the two a co-simulation would have produced:
# cosim/model and cosim/golden are the design's own testbench run twice,
# and this flow never runs it once.
want pll_nocosim && curate_equivalence "$HOME/s2r_runs/demo4b_pll" pll_nocosim \
    inv1/equivalence inv2/equivalence lpfilt/equivalence \
    ro_vco/_vco_equiv cpump/_cp_equiv ro_vco/_jitter_control ro_vco/_jitter_supply

# HOW MUCH FASTER, measured here every time rather than quoted. The
# speed-up is the reason a model exists, and a figure carried from an old
# run drifts like any other copied number: the only one the showcase had
# was ten days old and covered one case. harness/sim_race.py re-runs the
# pair each equivalence check left behind (the transistor deck in ngspice,
# the generated model in xezim, same input, same simulated time) from a
# scratch copy, and writes <case>/timing.txt. A race that cannot finish is
# written down as NOT TIMED in that file rather than stopping the refresh:
# a missing speed figure is a gap, not a broken model.
echo "racing SPICE against the model:"
race() {  # case
  "$PY" "$DEMOS/harness/sim_race.py" "$1" --runs "$RUNS" --out "$HERE/$1" \
    | grep -E "racing|x faster|x SLOWER|too close to call \(|NOT TIMED|Not raced|no run directory" \
    | sed "s/^ */  $1: /" || true
}
for c in lpf2 dcc2 pi pll_cosim pll_cosim_udn pll_nocosim lpf2_house; do
  if want "$c" && [ -d "$HERE/$c" ]; then race "$c"; fi
done

# No generated file may point back at this machine or at product source
# files the customer does not have. This gate exists because both have
# happened; the generators were fixed, and this keeps them fixed.
# Logs and result files copied from a run name its paths; those are
# rewritten to ~ first (a literal replace in text files only). The gate then
# reads EVERY file, so a path left in a binary still stops the stamp.
CASE_DIRS=("$HERE"/lpf2 "$HERE"/dcc2 "$HERE"/pi "$HERE"/lpf2_house \
           "$HERE"/pll_cosim "$HERE"/pll_cosim_udn "$HERE"/pll_nocosim \
           "$HERE"/bus12_sparams)
# A binary records where it ran from too, and a bundle need not sit under
# $HOME: its root is written as <spice2rnm-bundle> before the gate.
if s2r_is_binary; then
  BUNDLE_ROOT="$(cd "$(dirname "$SPICE2RNM_BIN")/.." && pwd)"
  grep -rlIF "$BUNDLE_ROOT" "${CASE_DIRS[@]}" 2>/dev/null \
    | B="$BUNDLE_ROOT" "$PY" -c '
import os, sys
b = os.environ["B"]
for p in sys.stdin.read().splitlines():
    s = open(p, encoding="utf-8").read()
    open(p, "w", encoding="utf-8").write(s.replace(b, "<spice2rnm-bundle>"))
' || true
fi
grep -rlIF "$HOME" "${CASE_DIRS[@]}" 2>/dev/null \
  | H="$HOME" "$PY" -c '
import os, sys
h = os.environ["H"]
for p in sys.stdin.read().splitlines():
    s = open(p, encoding="utf-8").read()
    open(p, "w", encoding="utf-8").write(s.replace(h + "/", "~/").replace(h, "~"))
'
leaks=$(grep -rlF "$HOME" "${CASE_DIRS[@]}" 2>/dev/null || true)
if [ -n "$leaks" ]; then
  echo "REFUSING to stamp: local paths leaked into generated files:"
  echo "$leaks" | sed 's/^/    /'
  exit 1
fi

# The simulator belongs in the stamp as much as the generator does. These
# artifacts are evidence, and evidence that cannot say which simulator
# produced it is weaker than it looks: the environments were once validated
# on one xezim revision while the tree moved on to another, and nothing here
# could have told you. Best effort -- a checkout may not be present.
# A WHOLE-SHOWCASE DATE AFTER A PARTIAL REBUILD WOULD BE A LIE, and so
# would leaving the old one standing: after --only, the revisions at the
# top no longer describe the case that was just re-curated. So the stamp
# is per case. Each line says when that case was curated, from which run
# directory (and when that run finished), and at which tool and simulator
# revisions. A full refresh rewrites every line; --only rewrites one and
# carries the rest forward exactly as they were.
if [ -n "${ONLY:-}" ]; then
  CURATED="$ONLY"
else
  CURATED="lpf2 dcc2 pi pll_cosim pll_cosim_udn pll_nocosim lpf2_house bus12_sparams"
fi

XEZIM_BIN="${XEZIM:-$HOME/xezim/target/release/xezim}"
XEZIM_REPO="$(cd "$(dirname "$XEZIM_BIN")/../.." 2>/dev/null && pwd || true)"
xz_rev() {
  [ -n "${XEZIM_REPO:-}" ] && git -C "$XEZIM_REPO" rev-parse --short HEAD 2>/dev/null && return
  # Not a checkout (an installed binary): ask the binary.
  local g
  g=$("$XEZIM_BIN" --version 2>/dev/null | sed -n 's/^git \([0-9a-f]*\).*/\1/p' | head -1)
  [ -n "$g" ] && { echo "$g (from xezim --version)"; return; }
  echo "unknown"
}
core_rev() {
  [ -n "${XEZIM_REPO:-}" ] && git -C "$XEZIM_REPO/../xezim-core" rev-parse --short HEAD 2>/dev/null && return
  echo "unknown"
}

NOW="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
# $S2R, NOT $HOME/spice2rnm. S2R is the pipeline that was run and it
# is overridable, so stamping the default tree records a revision
# that did not produce these artifacts whenever anyone overrides it.
# That is the exact claim this directory exists to support, and it
# has already been wrong: pll_nocosim has carried a revision with no
# loop derivation in it since September.
# In binary mode, the binary's own --version line: it is not a checkout,
# and the revision it was built from is what it says it is.
if s2r_is_binary; then
  S2R_STAMP="binary ${S2R_IDENT#spice2rnm }"
  [ "${S2R_NO_LLM:-0}" = 1 ] && S2R_STAMP="$S2R_STAMP, --no-llm"
else
  S2R_STAMP="$(git -C "$S2R" rev-parse --short HEAD)"
  [ "${S2R_NO_LLM:-0}" = 1 ] && S2R_STAMP="$S2R_STAMP --no-llm"
fi
REVS="spice2rnm ${S2R_STAMP}  demos $(git -C "$DEMOS" rev-parse --short HEAD)  xezim $(xz_rev)  xezim-core $(core_rev)"
"$PY" - "$HERE/STAMP" "$NOW" "$REVS" "$CURATED" "$RUNS" \
          "$([ -n "${ONLY:-}" ] && echo partial || echo full)" \
          /tmp/showcase_run_summary.txt <<'PY'
import os, re, sys, time
path, now, revs, curated, runs, mode, summary = sys.argv[1:8]
curated = curated.split()
ORDER = ["lpf2", "dcc2", "pi", "pll_cosim", "pll_cosim_udn", "pll_nocosim", "lpf2_house",
         "bus12_sparams"]
RUN_OF = {"lpf2": "lpf2", "dcc2": "dcc2", "pi": "demo3_pi", "pll_cosim": "demo4_pll",
          "pll_cosim_udn": "demo4_pll_udn",
          "pll_nocosim": "demo4b_pll", "lpf2_house": "lpf2",
          "bus12_sparams": "bus12_sparams"}

# What the previous stamp said, line by line per case, and its run summary.
prev_lines, prev_summary, prev_whole, prev_top = {}, [], None, []
if os.path.exists(path):
    text = open(path).read().splitlines()
    sect = "top"
    for ln in text:
        if ln.startswith("Cases:"):
            sect = "cases"; continue
        if ln.startswith("Run summary"):
            sect = "summary"; continue
        if sect == "top":
            prev_top.append(ln)
            m = re.match(r"(Whole showcase|Generated): (\S+)", ln)
            if m: prev_whole = m.group(2)
        elif sect == "cases":
            m = re.match(r"  (\S+)\s+(.*)$", ln)
            if m: prev_lines[m.group(1)] = m.group(2)
        elif sect == "summary":
            prev_summary.append(ln)

def run_finished(case):
    rj = os.path.join(runs, RUN_OF[case], "result.json")
    if not os.path.exists(rj):
        # the S-parameter demo writes its verdict, not a result.json
        rj = os.path.join(runs, RUN_OF[case], "verdict.txt")
    if not os.path.exists(rj):
        # the 12-port demo's verdict is the tool's, under fit/touchstone
        rj = os.path.join(runs, RUN_OF[case], "fit", "touchstone", "bus6_verdict.json")
    if not os.path.exists(rj):
        return "run %s (no result.json)" % RUN_OF[case]
    t = time.strftime("%Y-%m-%dT%H:%MZ", time.gmtime(os.path.getmtime(rj)))
    return "run %s finished %s" % (RUN_OF[case], t)

# The old whole-showcase stamp is all a never-restamped case has; carry
# it and say so, rather than invent a per-case date it never had.
legacy = None
if prev_whole and not prev_lines:
    old_revs = "  ".join(re.sub(r"\s+", " ", l.replace(":", "")) for l in prev_top
                         if re.match(r"(spice2rnm|demos|xezim|xezim-core):", l))
    legacy = "%s  %s  (carried from the whole-showcase stamp)" % (prev_whole, old_revs)

# NOTES CARRY OVER. Anything in the old top section that this script did
# not generate -- its own lines are "Last curated", "Whole showcase" and
# one per revision key it stamps -- is a note someone wrote (the xezim
# build actually used, where the timings came from), and is copied
# through verbatim. Rewriting the stamp used to drop them silently, so
# every refresh erased the caveats the previous one had recorded.
gen_keys = ("Last curated", "Whole showcase") + tuple(
    p.split(" ", 1)[0] for p in revs.split("  "))
notes = [l for l in prev_top
         if l.strip() and not any(l.startswith(k + ":") for k in gen_keys)]
if notes:
    first = prev_top.index(notes[0])
    notes = prev_top[first:]
    while notes and not notes[-1].strip():
        notes.pop()

lines = {}
for case in ORDER:
    if case in curated:
        lines[case] = "%s  %s  %s" % (now, revs, run_finished(case))
    elif case in prev_lines:
        lines[case] = prev_lines[case]
    elif legacy:
        lines[case] = legacy
    else:
        lines[case] = "never stamped"

whole = now if mode == "full" else (prev_whole or "never")
out = []
out.append("Last curated: %s  (%s)" % (now, ", ".join(curated) if mode == "partial" else "every case"))
out.append("Whole showcase: %s  (last full refresh)" % whole)
for part in revs.split("  "):
    k, v = part.split(" ", 1)
    out.append("%-11s %s" % (k + ":", v))
out.append("")
if notes:
    out.extend(notes)
    out.append("")
out.append("Cases: when each was curated, at which revisions, from which run")
w = max(len(c) for c in ORDER)
for case in ORDER:
    out.append("  %-*s  %s" % (w, case, lines[case]))
out.append("")
if mode == "full":
    out.append("Run summary:")
    if os.path.getsize(summary) if os.path.exists(summary) else 0:
        out.extend("  " + l for l in open(summary).read().splitlines())
    else:
        out.append("  NONE RECORDED. These artifacts were curated from existing run")
        out.append("  directories (--no-run), so no single run_all.sh summary")
        out.append("  describes them. Per-case verdicts are in each result.json")
        out.append("  and each equivalence/ directory.")
else:
    out.append("Run summary (from the last full refresh, %s):" % whole)
    out.extend(prev_summary or ["  NONE RECORDED."])
open(path, "w").write("\n".join(out) + "\n")
PY
echo "stamped: $HERE/STAMP ($CURATED)"
