# shellcheck shell=bash
# How the demos invoke spice2rnm: ONE place, sourced by every demo,
# run_demo.sh and showcase/refresh.sh.
#
# Two modes, chosen by one switch:
#
#   source (default)  S2R names a spice2rnm checkout and the tool runs as
#                     `python3 -m spice2rnm` from it -- exactly what the
#                     demos have always done.
#   binary            SPICE2RNM_BIN names a compiled spice2rnm (the
#                     customer bundle's bin/spice2rnm). No checkout is
#                     needed to generate and verify models.
#
# Harness steps that import spice2rnm's internals (the 12-port bus maker
# and race, the PI re-generators, sim_race.py's replay of the equivalence
# benches) cannot be served by a compiled binary. In binary mode they use
# S2R_SRC, a source tree given separately, or are SKIPPED with the reason
# logged (s2r_need_src). Never silently.
#
# Claude: S2R_NO_LLM=1 (run_demo.sh/run_all.sh/refresh.sh --no-llm) drops
# every option that calls Claude (--llm-*, --spec, --style-from,
# --draft-integration) from each spice2rnm command line and says so, in
# the log and in each run's s2r_invocations.jsonl, which manifest.py reads.
# Without it the options are passed through; a binary given one with no
# SPICE2RNM_LLM_PYTHON would refuse up front, so that is caught here first
# and named.
#
# Environment read:
#   SPICE2RNM_BIN   compiled spice2rnm; set => binary mode
#   S2R             source checkout (source mode; default ~/spice2rnm)
#   S2R_SRC         source tree for harness steps needing internals in
#                   binary mode (optional)
#   S2R_NO_LLM      1 => drop Claude options
#   S2R_LOG_FILE    also append every log line here (optional)
#   S2R_PYTHON      python for source mode (default python3)
#   S2R_TIMEOUT     seconds; wraps the run in `timeout` where it exists
#   XEZIM, NGSPICE  exported to the binary as SPICE2RNM_XEZIM /
#                   SPICE2RNM_NGSPICE when those are unset (binary mode;
#                   the demos that pass no --xezim-bin rely on it)
#
# Written for bash 3.2 (stock macOS) as well as bash 5, and safe under
# `set -e` (showcase/refresh.sh): nothing here may fail the caller by
# accident.

# The demo's own stderr, saved before any pipeline: log lines go here so a
# demo that filters spice2rnm's output through grep still shows them.
if [ -z "${S2R_LOGFD_SET:-}" ]; then
  exec 8>&2
  S2R_LOGFD_SET=1
fi

s2r_log() {  # message...
  local line
  line="[s2r $(date -u +%H:%M:%SZ)] $*"
  printf '%s\n' "$line" >&8
  if [ -n "${S2R_LOG_FILE:-}" ]; then
    mkdir -p "$(dirname "$S2R_LOG_FILE")" 2>/dev/null
    printf '%s\n' "$line" >> "$S2R_LOG_FILE"
  fi
  return 0
}

# A command line as a shell would need it typed (each word quoted only if
# it has to be), for the log.
s2r_quote() {
  local out="" w
  for w in "$@"; do
    case "$w" in
      ""|*[!A-Za-z0-9_./:=+,@%-]*) w="'$(printf '%s' "$w" | sed "s/'/'\\\\''/g")'" ;;
    esac
    out="$out${out:+ }$w"
  done
  printf '%s' "$out"
}

s2r_is_binary() { [ -n "${SPICE2RNM_BIN:-}" ]; }

# Resolve the mode and the identity of the spice2rnm being run, once per
# process tree (exported, so the demos run_all.sh starts inherit it and
# do not each re-run --version).
s2r_init() {
  if s2r_is_binary; then
    if [ ! -x "$SPICE2RNM_BIN" ]; then
      s2r_log "SPICE2RNM_BIN=$SPICE2RNM_BIN is not an executable file"
      return 1
    fi
    case "$SPICE2RNM_BIN" in /*) ;; *) SPICE2RNM_BIN="$(cd "$(dirname "$SPICE2RNM_BIN")" && pwd)/$(basename "$SPICE2RNM_BIN")" ;; esac
    export SPICE2RNM_BIN
    S2R_MODE=binary
    if [ -z "${S2R_IDENT:-}" ] || [ "${S2R_IDENT_OF:-}" != "$SPICE2RNM_BIN" ]; then
      local t0=$(date +%s)
      S2R_IDENT=$("$SPICE2RNM_BIN" --version 2>&1 | head -1)
      S2R_IDENT_OF="$SPICE2RNM_BIN"
      case "$S2R_IDENT" in
        spice2rnm\ *) ;;
        *) s2r_log "SPICE2RNM_BIN=$SPICE2RNM_BIN does not answer --version like spice2rnm: $S2R_IDENT"
           S2R_IDENT=""; return 1 ;;
      esac
      local dt=$(( $(date +%s) - t0 ))
      if [ "$dt" -gt 1 ]; then
        s2r_log "spice2rnm --version took $dt s (the first run of a onefile build unpacks it)"
      fi
    fi
    # "spice2rnm 0.2.0 (built ..., revision 0caceca)"
    S2R_REV=$(printf '%s' "$S2R_IDENT" | sed -n 's/.*revision \([0-9a-f]*\).*/\1/p')
    S2R_VERSION=$(printf '%s' "$S2R_IDENT" | awk '{print $2}')
    # The co-simulation bridge the bundle ships, if it does.
    S2R_BUNDLE_BRIDGE="$(cd "$(dirname "$SPICE2RNM_BIN")/.." && pwd)/lib/ams_bridge.so"
    [ -f "$S2R_BUNDLE_BRIDGE" ] || S2R_BUNDLE_BRIDGE=""
    # The customer's simulators, as the README tells them to pass them.
    if [ -z "${SPICE2RNM_XEZIM:-}" ] && [ -n "${XEZIM:-}" ]; then
      export SPICE2RNM_XEZIM="$XEZIM"
    fi
    if [ -z "${SPICE2RNM_NGSPICE:-}" ] && [ -n "${NGSPICE:-}" ]; then
      export SPICE2RNM_NGSPICE="$NGSPICE"
    fi
  else
    S2R_MODE=source
    S2R="${S2R:-$HOME/spice2rnm}"
    S2R_REV=$(git -C "$S2R" rev-parse HEAD 2>/dev/null || true)
    S2R_VERSION=""
    S2R_BUNDLE_BRIDGE=""
    local dirty=""
    [ -n "$(git -C "$S2R" status --porcelain --untracked-files=no 2>/dev/null)" ] && dirty=" (dirty)"
    S2R_IDENT="source $S2R at ${S2R_REV:-unknown}$dirty"
  fi
  export S2R_MODE S2R_IDENT S2R_IDENT_OF S2R_REV S2R_VERSION S2R_BUNDLE_BRIDGE
  # The tree harness steps import spice2rnm from: the run tree itself in
  # source mode; S2R_SRC (if any) in binary mode.
  if [ "$S2R_MODE" = source ]; then
    S2R_INTERNALS="$S2R"
  else
    S2R_INTERNALS="${S2R_SRC:-}"
    if [ -n "$S2R_INTERNALS" ] && [ ! -d "$S2R_INTERNALS/spice2rnm" ]; then
      s2r_log "S2R_SRC=$S2R_INTERNALS has no spice2rnm/ package; ignoring it"
      S2R_INTERNALS=""
    fi
  fi
  export S2R_INTERNALS
  if [ -z "${S2R_ANNOUNCED:-}" ]; then
    s2r_log "spice2rnm mode: $S2R_MODE -- $S2R_IDENT"
    [ "$S2R_MODE" = binary ] && s2r_log "  binary: $SPICE2RNM_BIN"
    [ "$S2R_MODE" = binary ] && [ -n "$S2R_BUNDLE_BRIDGE" ] && s2r_log "  bundle co-simulation bridge: $S2R_BUNDLE_BRIDGE"
    if [ "$S2R_MODE" = binary ]; then
      if [ -n "$S2R_INTERNALS" ]; then
        local srcrev
        srcrev=$(git -C "$S2R_INTERNALS" rev-parse --short HEAD 2>/dev/null || true)
        s2r_log "  harness steps needing spice2rnm internals use S2R_SRC=$S2R_INTERNALS (${srcrev:-no git rev})"
        if [ -n "$srcrev" ] && [ -n "$S2R_REV" ] \
           && [ "$(printf '%.7s' "$srcrev")" != "$(printf '%.7s' "$S2R_REV")" ]; then
          s2r_log "  WARNING: S2R_SRC is at $srcrev, the binary at revision $S2R_REV"
        fi
      else
        s2r_log "  no S2R_SRC: harness steps needing spice2rnm internals will be SKIPPED, each with its reason"
      fi
      s2r_log "  SPICE2RNM_XEZIM=${SPICE2RNM_XEZIM:-<unset: PATH>}  SPICE2RNM_NGSPICE=${SPICE2RNM_NGSPICE:-<unset: PATH>}"
    fi
    s2r_log "  Claude: $(s2r_llm_summary)"
    s2r_check_ngspice
    S2R_ANNOUNCED=1
    export S2R_ANNOUNCED
  fi
  # For harness/manifest.py, in the trap each demo sets.
  if [ "$S2R_MODE" = binary ]; then
    S2R_MANIFEST_ARGS=(--spice2rnm-commit "${S2R_REV:-unknown}"
                       --spice2rnm-binary "$SPICE2RNM_BIN"
                       --spice2rnm-version "$S2R_IDENT")
  else
    S2R_MANIFEST_ARGS=(--spice2rnm-commit "${S2R_REV}")
  fi
  return 0
}

# An ngspice that cannot find its spinit runs, but loads no XSPICE code
# models: the PLL's charge-pump characterisation (adc_bridge) then fails
# with "state 00 produced no I(V) data", which does not name the cause.
# Said here, once, in terms of the install.
s2r_check_ngspice() {
  local ng="${NGSPICE:-${SPICE2RNM_NGSPICE:-}}"
  [ -n "$ng" ] && [ -x "$ng" ] || return 0
  if "$ng" -b /dev/null 2>&1 | grep -q "can't find the initialization file spinit"; then
    s2r_log "  WARNING: $ng cannot find its spinit, so it loads no XSPICE code models (adc_bridge): the PLL demos' charge-pump characterisation will fail. Install ngspice at its configured prefix, or set SPICE_LIB_DIR to its share/ngspice."
  fi
  return 0
}

# Credentials are reported by presence only; no value is ever printed.
s2r_llm_creds() {
  if [ -n "${ANTHROPIC_API_KEY:-}" ]; then echo "api"
  elif [ -n "${AWS_REGION:-}${AWS_DEFAULT_REGION:-}" ]; then echo "bedrock"
  else echo "none"; fi
}

s2r_llm_summary() {
  if [ "${S2R_NO_LLM:-0}" = 1 ]; then
    echo "OFF (--no-llm): Claude options are dropped from every spice2rnm command"
    return
  fi
  local c; c=$(s2r_llm_creds)
  local sdk="in-process SDK if installed"
  s2r_is_binary && sdk="SPICE2RNM_LLM_PYTHON=${SPICE2RNM_LLM_PYTHON:-<unset>}"
  case "$c" in
    none) echo "options passed through; no credentials in the environment, so spice2rnm's Claude steps fail safe (no call is made); $sdk" ;;
    *)    echo "options passed through; credentials present for the $c backend (paid calls); $sdk" ;;
  esac
}

# The narration probe demos 4a/4b print. Answers for binary mode and for
# --no-llm; prints nothing in source mode with Claude on, where the demo's
# own probe (which asks the source tree) applies.
s2r_llm_state() {
  if [ "${S2R_NO_LLM:-0}" = 1 ]; then
    echo "UNAVAILABLE: --no-llm was given, so the Claude options were dropped"
    return
  fi
  s2r_is_binary || return 0
  if [ -z "${SPICE2RNM_LLM_PYTHON:-}" ]; then
    echo "UNAVAILABLE: SPICE2RNM_LLM_PYTHON is not set (the binary carries no Claude client)"
    return
  fi
  case "$(s2r_llm_creds)" in
    api) echo "REACHABLE: api" ;;
    bedrock) echo "REACHABLE: bedrock" ;;
    *) echo "UNAVAILABLE: no model credentials: set ANTHROPIC_API_KEY, or AWS_REGION with AWS credentials" ;;
  esac
}

# The co-simulation bridge for demos 4a/4c. Prints the path to use.
# Source mode: DEFAULT (the co-simulation's own, $COSIM/ams_bridge.so).
# Binary mode: the bundle's lib/ams_bridge.so, if it defines every
# function the testbench imports through DPI-C; otherwise DEFAULT when it
# exists, with the missing function(s) logged. (spice2rnm 0.2.0's bundled
# bridge has no ams_write_raw, which rtl/pll/tb_pll.sv imports, so its
# golden co-simulation stops on "DPI import 'ams_write_raw__dpi' has no
# implementation". 0.3.0's defines it, and demos 4a/4c pass on it.)
s2r_pick_bridge() {  # default testbench
  local dflt="$1" tb="$2" missing="" fn
  if ! s2r_is_binary || [ -z "${S2R_BUNDLE_BRIDGE:-}" ]; then
    printf '%s\n' "$dflt"; return 0
  fi
  for fn in $(grep -oE 'import +"DPI-C" +((context|pure) +)?function +[a-z]+ +[A-Za-z_0-9]+' "$tb" 2>/dev/null \
              | awk '{print $NF}' | sort -u); do
    grep -aq "$fn" "$S2R_BUNDLE_BRIDGE" || missing="$missing $fn"
  done
  if [ -z "$missing" ]; then
    s2r_log "co-simulation bridge: the bundle's, $S2R_BUNDLE_BRIDGE (defines every DPI-C import of $(basename "$tb"))"
    printf '%s\n' "$S2R_BUNDLE_BRIDGE"
  elif [ -f "$dflt" ]; then
    s2r_log "WARNING: the bundle's bridge $S2R_BUNDLE_BRIDGE does not define$missing, which $(basename "$tb") imports; using $dflt instead"
    printf '%s\n' "$dflt"
  else
    s2r_log "WARNING: the bundle's bridge $S2R_BUNDLE_BRIDGE does not define$missing, which $(basename "$tb") imports, and there is no other bridge at $dflt: the golden co-simulation will stop on the missing function. Build one (ams-cosim/build.sh) and pass BRIDGE=..."
    printf '%s\n' "$S2R_BUNDLE_BRIDGE"
  fi
  return 0
}

# Change to where the demos have always run spice2rnm from: the checkout,
# in source mode. A binary needs no particular directory, so stay put.
s2r_cd() {
  if s2r_is_binary; then return 0; fi
  cd "$S2R"
}

# Is a source tree available for a harness step that imports spice2rnm?
# Logs the SKIP and its reason when not. Usage:
#   if s2r_need_src "PRBS re-run (harness/foo.py)"; then ...; fi
s2r_need_src() {  # what
  if [ -n "${S2R_INTERNALS:-}" ] && [ -d "$S2R_INTERNALS/spice2rnm" ]; then
    return 0
  fi
  s2r_skip "$1" "it imports spice2rnm internals, which a compiled binary cannot serve; set S2R_SRC to a source tree of the same revision${S2R_REV:+ ($S2R_REV)} to run it"
  return 1
}

# A skipped step: logged, and recorded where manifest.py will find it.
s2r_skip() {  # what reason
  s2r_log "SKIPPED: $1 -- $2"
  if [ -n "${S2R_SKIPS_FILE:-}" ]; then
    mkdir -p "$(dirname "$S2R_SKIPS_FILE")" 2>/dev/null
    printf '%s\t%s\n' "$1" "$2" >> "$S2R_SKIPS_FILE"
  fi
  return 0
}

# PYTHONPATH for a harness step needing internals (call s2r_need_src first).
s2r_pythonpath() {
  printf '%s' "${S2R_INTERNALS}${PYTHONPATH:+:$PYTHONPATH}"
}

# Is this word one of the options that call Claude? Prints "1" for a
# flag, "2" for an option that takes a value.
s2r_llm_opt() {
  case "$1" in
    --llm-block-function|--llm-stimulus|--llm-partition|--llm-uvm-plan|--llm-loop-roles|--draft-integration) echo 1 ;;
    --spec|--style-from|--llm-model) echo 2 ;;
    --spec=*|--style-from=*|--llm-model=*) echo 1 ;;
    *) echo 0 ;;
  esac
}

# Run spice2rnm. Same arguments in either mode; the output goes where the
# caller sends it, the log lines to the demo's stderr (fd 8).
#
# Each invocation is logged (mode, identity, the exact command, cwd,
# seconds, exit code, any dropped options) and appended as one JSON line
# to <out-dir>/s2r_invocations.jsonl, which harness/manifest.py reads.
s2r_run() {
  [ -n "${S2R_MODE:-}" ] || s2r_init || return 1
  local args=() dropped=() a k skip=0 outdir=""
  for a in "$@"; do
    if [ "$skip" = 1 ]; then dropped+=("$a"); skip=0; continue; fi
    if [ "${S2R_NO_LLM:-0}" = 1 ]; then
      k=$(s2r_llm_opt "$a")
      if [ "$k" = 1 ]; then dropped+=("$a"); continue; fi
      if [ "$k" = 2 ]; then dropped+=("$a"); skip=1; continue; fi
    fi
    args+=("$a")
  done
  # --out-dir, for the record.
  local prev=""
  for a in ${args[@]+"${args[@]}"}; do
    [ "$prev" = "--out-dir" ] && outdir="$a"
    case "$a" in --out-dir=*) outdir="${a#--out-dir=}" ;; esac
    prev="$a"
  done
  # Claude options with no client: the binary would refuse with exit 2
  # after unpacking; say why first, in terms of the demos' own switches.
  if s2r_is_binary && [ "${S2R_NO_LLM:-0}" != 1 ] && [ -z "${SPICE2RNM_LLM_PYTHON:-}" ]; then
    local used=""
    for a in ${args[@]+"${args[@]}"}; do
      [ "$(s2r_llm_opt "$a")" != 0 ] && used="$used $a"
    done
    if [ -n "$used" ]; then
      s2r_log "REFUSING: Claude option(s)$used need SPICE2RNM_LLM_PYTHON (a Python with the anthropic client) in binary mode. Set it, or pass --no-llm (S2R_NO_LLM=1) to drop them."
      return 2
    fi
  fi
  local cmd=()
  # A wall-clock guard, where the system has `timeout` (Linux does; stock
  # macOS does not): S2R_TIMEOUT=<seconds>.
  if [ -n "${S2R_TIMEOUT:-}" ] && command -v timeout >/dev/null 2>&1; then
    cmd=(timeout "$S2R_TIMEOUT")
  fi
  if s2r_is_binary; then
    cmd+=("$SPICE2RNM_BIN")
  else
    cmd+=("${S2R_PYTHON:-python3}" -m spice2rnm)
  fi
  [ "${#dropped[@]}" -gt 0 ] && s2r_log "--no-llm: dropped $(s2r_quote "${dropped[@]}")"
  s2r_log "run ($S2R_MODE, cwd $(pwd)): $(s2r_quote "${cmd[@]}" ${args[@]+"${args[@]}"})"
  local t0 t1 rc
  t0=$(date +%s)
  if s2r_is_binary; then
    "${cmd[@]}" ${args[@]+"${args[@]}"} && rc=0 || rc=$?
  else
    PYTHONPATH="$S2R${PYTHONPATH:+:$PYTHONPATH}" "${cmd[@]}" ${args[@]+"${args[@]}"} \
      && rc=0 || rc=$?
  fi
  t1=$(date +%s)
  s2r_log "spice2rnm exit $rc after $(( t1 - t0 )) s"
  if [ -n "$outdir" ]; then
    case "$outdir" in /*) ;; *) outdir="$(pwd)/$outdir" ;; esac
    if [ -d "$outdir" ]; then
      python3 - "$outdir/s2r_invocations.jsonl" "$S2R_MODE" "$S2R_IDENT" \
          "${SPICE2RNM_BIN:-}" "${S2R_REV:-}" "$(pwd)" "$rc" "$(( t1 - t0 ))" \
          "${S2R_NO_LLM:-0}" "$(s2r_llm_creds)" "${#dropped[@]}" \
          ${dropped[@]+"${dropped[@]}"} -- "${cmd[@]}" ${args[@]+"${args[@]}"} <<'PY' || true
import json, sys, time
(path, mode, ident, binary, rev, cwd, rc, secs, nollm, creds, nd), rest = sys.argv[1:12], sys.argv[12:]
nd = int(nd)
dropped, argv = rest[:nd], rest[nd + 1:]
rec = {"t_end_unix": round(time.time(), 3), "mode": mode, "identity": ident,
       "binary": binary or None, "revision": rev or None, "cwd": cwd,
       "argv": argv, "exit": int(rc), "seconds": int(secs),
       "llm": {"no_llm": nollm == "1", "dropped": dropped,
               "credentials": "n/a" if nollm == "1" else creds}}
with open(path, "a") as f:
    f.write(json.dumps(rec) + "\n")
PY
    fi
  fi
  return $rc
}
