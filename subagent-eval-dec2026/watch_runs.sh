#!/bin/sh
# Watch the Aider Polyglot runs on Fedora and P620; exit (and so wake the session) on the first problem or when a run ends.
# Profiles to watch: FEDORA_PROFILE=qwen-gptq P620_PROFILE=gigachat (either may be empty).
# Checks every 5 min: proxy log errors since the run's start, no proxy record for 20 min while the run is alive, run finished.
STALL=${STALL:-1200}
check() {  # host dir profile -> prints "OK ..." or "PROBLEM ..." / "DONE ..."
    ssh -o BatchMode=yes -o ConnectTimeout=15 "$1" "cd $2 && python3 - $3" <<'PY'
import json, os, sys, time, glob, subprocess
prof = sys.argv[1]
log = "logs/aider-polyglot-90-%s.log" % prof
start = open(log).readline() if os.path.exists(log) else ""
alive = subprocess.run("pgrep -f '[r]un_polyglot.sh %s'" % prof, shell=True, stdout=subprocess.PIPE).stdout.strip() != b""
recs = []
for l in open("logs/requests.jsonl"):
    try:
        r = json.loads(l)
    except ValueError:
        continue
    if r.get("tag") == "aider-polyglot-" + prof:
        recs.append(r)
errs = [r for r in recs if r.get("status") != 200 or r.get("error")]
long_ = [r for r in recs if (r.get("completion") or 0) >= 32000]
dirs = sorted(glob.glob(os.path.expanduser("~/bench/aider-bench/aider/tmp.benchmarks/*--polyglot-90-%s" % prof)) +
              glob.glob("/data/remote-agent/aider-bench/aider/tmp.benchmarks/*--polyglot-90-%s" % prof))
done = len(glob.glob(dirs[-1] + "/*/exercises/practice/*/.aider.results.json")) if dirs else 0  # the newest run only
age = time.time() - os.path.getmtime("logs/requests.jsonl")
state = "%s: %d/90 done, %d requests, %d errors, %d capped replies, last record %.0f min ago" % (
    prof, done, len(recs), len(errs), len(long_), age / 60)
if errs:
    print("PROBLEM errors " + state + " | last: " + json.dumps(errs[-1])[:300])
elif not alive:
    print("DONE " + state)
elif age > int(os.environ.get("STALL", "1200")):
    print("PROBLEM stalled " + state)
else:
    print("OK " + state)
PY
}
while :; do
    a=""; [ -n "$FEDORA_PROFILE" ] && a=$(check fedora-remote-agent /data/remote-agent/local-llm-bench/subagent-eval-dec2026 "$FEDORA_PROFILE" 2>&1)
    b=""; [ -n "$P620_PROFILE" ] && b=$(check p620 bench/subagent-eval-dec2026 "$P620_PROFILE" 2>&1)
    [ -n "$a" ] && echo "$(date '+%H:%M') $a"; [ -n "$b" ] && echo "$(date '+%H:%M') $b"
    case "$a$b" in *PROBLEM*|*DONE*|*refused*|*Connection*|*Traceback*) exit 0 ;; esac
    sleep 300
done
