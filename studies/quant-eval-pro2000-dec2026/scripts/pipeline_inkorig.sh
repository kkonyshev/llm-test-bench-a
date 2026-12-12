#!/bin/bash
# Inkling-2-Mini ORIGINAL (NVFP4 + MXFP8) in vLLM 0.35 on the RTX 5090: the same suites as SQ-15.
# Suites with reasoning off go through nothink_proxy (:8089 -> :8088), which makes vLLM answer directly like Strata does.
# Aider then runs with the model default reasoning (server restarted as inkorig-think), 48K context as for SQ-15.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:$1/health)" = 200 ] && return 0; sleep 10; done; return 1; }
log "inkorig start"
log "speed inkorig"; (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py inkling-orig-5090 http://127.0.0.1:8089 2>&1 | tail -1) > results/speed-inkorig-5090.txt
log "owui inkorig"; timeout 10800 python3 owui_tasks.py gen http://127.0.0.1:8089 inkorig private/owui_chats.json private --n 120 > results/owui-gen-inkorig.log 2>&1
log "lm-eval inkorig"; PORT=8089 MODEL=inkling-orig TOK=/models/inkling-tok GEN=reasoning_effort=none RULER_LENS="[4096,16384]" ./qe_run.sh inkorig > results/qe-inkorig.log 2>&1
log "aider inkorig"
./serve.sh inkorig-think > /dev/null; sleep 30; up 8088 || log "FAILED inkorig-think"
cd ~/bench/subagent-eval-dec2026
python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8092 --upstream http://127.0.0.1:8088 --key-file /data/apps/bin/api-key --log logs/requests.jsonl --timeout 10800 > logs/proxy-8092.out 2>&1 &
PX=$!; sleep 2
PROXY=http://127.0.0.1:8092/v1 AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=49152 SAMPLING=card RUN_SUFFIX=-5090 ./aider/run_polyglot.sh inkling-orig > logs/aider-polyglot-90-inkling-orig-card-5090.log 2>&1
kill $PX
cd /data/apps/quant-eval; log "inkorig end"
