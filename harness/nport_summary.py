"""Summarise one n-port fit from what the run wrote: its console log and its
verdict JSON. Nothing here is computed again; every number is read from
those two files, and a number the files do not hold is reported missing.

usage: python3 nport_summary.py FIT.log VERDICT.json
exit:  0 if the verdict is PASS and rules 5-8 PASS, 1 otherwise.
"""
import json
import re
import sys

log_path, verdict_path = sys.argv[1], sys.argv[2]
lines = open(log_path).read().splitlines()
v = json.load(open(verdict_path))


def say(s=""):
    print("  " + s if s else "")


# The sizes each candidate chose, family by family.
say("pole sizes chosen by error (pairs + real poles), per candidate:")
chosen = {}
for s in lines:
    m = re.search(r"r=(\d+) (\w) CHOSEN: delay (\d+) steps, (\d+) pairs \+ (\d+)", s)
    if m:
        chosen.setdefault(m.group(1), []).append(
            "%s %s+%s" % (m.group(2), m.group(4), m.group(5)))
for r, fams in chosen.items():
    say("  r=%s: %s" % (r, ", ".join(fams)))
caps = [s.strip() for s in lines if "stop: cap" in s]
say("  size searches that hit the cap: %d" % len(caps))

# The energy fix, per candidate: from "before" to "after".
say()
say("energy fix (makes the model passive: largest singular value <= 1):")
cand, events = None, []
for s in lines:
    m = re.search(r"r=(\d+) before the energy fix: largest ([\d.]+)", s)
    if m:
        cand, start, rounds, stages, last, events = m.group(1), m.group(2), 0, 1, "", []
        continue
    if cand is None:
        continue
    if re.search(r"round +\d+:", s):
        rounds += 1
        last = s.strip()
    elif "stage " in s and "starting again" in s:
        stages += 1
    elif "stalled:" in s or "cuts kept, over" in s or "rounds used up" in s \
            or "no solution" in s:
        events.append(s.strip())
    m = re.search(r"r=(\d+) after the energy fix: largest held-out error ([\d.]+)", s)
    if m:
        say("  r=%s: largest %s before; %d rounds in %d stage(s); last: %s"
            % (cand, start, rounds, stages, re.sub(r"\s+", " ", last)))
        for e in events:
            say("        " + e)
        say("        held-out error after the fix %s" % m.group(2))
        cand = None
for s in lines:
    if re.search(r"CHOSEN r = \d+", s):
        say("  " + s.strip())

# Rules 1-4 from the verdict file; the rule 3 line from the log (it carries
# the grid and the number of peaks refined).
r14 = v.get("rules_1_4", {})
say()
say("rules 1-4 (the fit against the file):")
say("  rule 1 worst term: %s" % r14.get("worst_at", "MISSING"))
say("  rule 2 largest stepped pole: %.8f (stable below 1)"
    % r14.get("largest_pole", float("nan")))
r3 = [s.strip() for s in lines if "rule 3, no energy made" in s]
say("  " + (r3[0] if r3 else "rule 3: MISSING"))
say("  RULES 1-4: %s" % r14.get("overall", "MISSING"))

# Rules 5-8: the waveforms. Only the model's own lines count, not the
# planted faults' (rule 8), which are meant to fail.
say()
say("rules 5-8 (the model in two circuits, in xezim, against the exact")
say("response solved from the file):")
case, worst, quiet, in_faults = None, {}, [], False
for s in lines:
    t = s.strip()
    if t.startswith("planted faults"):
        in_faults = True
    if in_faults or re.match(r"F\d ", t):
        continue
    m = re.match(r"circuit ([AB])", t)
    if m:
        case = m.group(1)
    m = re.search(r"port (\d+): .*largest gap ([\d.]+) mV .*rms ([\d.]+) mV", t)
    if m and case:
        worst.setdefault(case, []).append(
            (float(m.group(2)), int(m.group(1)), float(m.group(3))))
        q = re.search(r"quiet line: rms gap ([\d.]+)%", t)
        if q:
            quiet.append((float(q.group(1)), int(m.group(1))))
    if "SystemVerilog against Python" in t and case:
        say("  circuit %s: %s" % (case, t))
for c in sorted(worst):
    g, port, _ = max(worst[c])
    say("  circuit %s worst %.2f mV (port %d), limit 10 mV; worst rms %.3f mV, limit 3 mV"
        % (c, g, port, max(x[2] for x in worst[c])))
if quiet:
    q, port = max(quiet)
    say("  quiet-line worst %.1f%% (port %d) of its rms signal, limit 10%%" % (q, port))
r58 = [s.strip() for s in lines if s.strip().startswith("RULES 5-8")]
say("  " + (r58[0] if r58 else "RULES 5-8: MISSING"))

ok = v.get("verdict") == "PASS" and bool(v.get("rules_5_8", {}).get("pass"))
say()
say("VERDICT: %s" % ("PASS" if ok else "FAIL"))
sys.exit(0 if ok else 1)
