#!/bin/bash
# After the original-Inkling Aider run: a clean speed measurement on the idle 5090, then RULER again
# (the first run closed RULER's answer prefix instead of continuing it; nothink_proxy fixed), then free the 5090.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:$1/health)" = 200 ] && return 0; sleep 10; done; return 1; }
while ! grep -q "inkorig end" results/pipeline.log; do sleep 120; done
log "inkorig followup start"
./serve.sh inkorig > /dev/null; sleep 30; up 8088 || { log "FAILED inkorig restart"; exit 1; }
log "speed inkorig clean"; (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py inkling-orig-5090-clean http://127.0.0.1:8088 2>&1 | tail -1) > results/speed-inkorig-5090-clean.txt
python3 nothink_proxy.py 8089 http://127.0.0.1:8088 > results/nothink_proxy.log 2>&1 &
PX=$!; sleep 2
log "ruler inkorig (fixed prefix)"; PORT=8089 MODEL=inkling-orig TOK=/models/inkling-tok GEN=reasoning_effort=none RULER_LENS="[4096,16384]" ./qe_run.sh inkorig ruler >> results/qe-inkorig.log 2>&1
kill $PX; ./serve.sh stop-inkorig
log "inkorig followup end (5090 free)"
