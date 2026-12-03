#!/bin/sh
# Watch the Aider Polyglot runs on Fedora and P620; exit (and so wake the session) on the first problem or when a run ends.
# Profiles to watch: FEDORA_PROFILE=qwen-gptq P620_PROFILE=gigachat (either may be empty).
# Checks every 5 min: proxy log errors since the run's start, no proxy record for 20 min while the run is alive, run finished.
STALL=${STALL:-1200}
check() {  # host dir profile -> prints "OK ..." or "PROBLEM ..." / "DONE ..."
    ssh -o BatchMode=yes -o ConnectTimeout=15 "$1" "cd $2 && STALL=$STALL python3 - $3" <<'PY'
import json, os, sys, time, glob, subprocess
prof = sys.argv[1]
log = "logs/aider-polyglot-90-%s.log" % prof
start = open(log).readline() if os.path.exists(log) else ""
pg = lambda pat: subprocess.run("pgrep -f '%s'" % pat, shell=True, stdout=subprocess.PIPE).stdout.strip() != b""
running, chain = pg("[r]un_polyglot.sh"), pg("[c]hain_")
alive = running or chain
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
elif not running:
    print("OK waiting (chain) " + state)
elif subprocess.run("docker ps -q --filter ancestor=aider-benchmark --filter status=paused", shell=True,
                    stdout=subprocess.PIPE).stdout.strip():
    print("OK paused (thermal guard) " + state)
elif age > int(os.environ.get("STALL", "1200")):
    print("PROBLEM stalled " + state)
else:
    print("OK " + state)
PY
}
temps() {  # host -> "TEMP cpu=.. gpu=.. gpu_margin=.. nvme=.." or "PROBLEM hot ..." (limits: CPU Tctl 92, GPU margin to T.Limit 8, NVMe 70)
    ssh -o BatchMode=yes -o ConnectTimeout=15 "$1" 'cpu=$(sensors 2>/dev/null | sed -n "s/^Tctl: *+\([0-9.]*\).*/\1/p" | head -1)
        nvme=$(sensors 2>/dev/null | sed -n "s/^Composite: *+\([0-9.]*\).*/\1/p" | head -1)
        gpu=$(nvidia-smi --query-gpu=temperature.gpu --format=csv,noheader,nounits | head -1)
        margin=$(nvidia-smi -q -d TEMPERATURE | sed -n "s/.*GPU Current T.Limit Temp *: *\(-\{0,1\}[0-9]*\) C.*/\1/p" | head -1)
        echo "$cpu $gpu ${margin:-99} ${nvme:-0}"' 2>/dev/null | awk -v h="$1" '{
        s = sprintf("%s cpu=%s gpu=%s gpu_margin=%s nvme=%s", h, $1, $2, $3, $4)
        print "TEMP " s }'
}
# the P620 thermal guard (thermal_guard.py) pauses/resumes on its own; a new line in its event log wakes the session
events() { ssh -o BatchMode=yes -o ConnectTimeout=15 p620 'wc -l < bench/subagent-eval-dec2026/logs/thermal_events.log 2>/dev/null || echo 0'; }
EV0=$(events)
while :; do
    a=""; [ -n "$FEDORA_PROFILE" ] && a=$(check fedora-remote-agent /data/remote-agent/local-llm-bench/subagent-eval-dec2026 "$FEDORA_PROFILE" 2>&1)
    b=""; [ -n "$P620_PROFILE" ] && b=$(check p620 bench/subagent-eval-dec2026 "$P620_PROFILE" 2>&1)
    t=""; [ -n "$P620_PROFILE" ] && t=$(temps p620)
    ev=$(events); [ "${ev:-0}" -gt "${EV0:-0}" ] 2>/dev/null && t="$t THERMAL-EVENT $(ssh -o BatchMode=yes p620 'tail -1 bench/subagent-eval-dec2026/logs/thermal_events.log')"
    [ -n "$a" ] && echo "$(date '+%H:%M') $a"; [ -n "$b" ] && echo "$(date '+%H:%M') $b"; [ -n "$t" ] && echo "$(date '+%H:%M') $t"
    case "$a$b$t" in *PROBLEM*|*DONE*|*THERMAL-EVENT*|*refused*|*Connection*|*Traceback*) exit 0 ;; esac
    sleep 60
done
