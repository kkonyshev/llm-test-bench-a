#!/bin/bash
# Inkling-2-Mini NVFP4 GGUF (WhiskyAKM, pure NVFP4) in llama.cpp on the RTX PRO 2000, fully in VRAM: 1 slot x 32K
# (48K does not fit beside the 14 GiB of weights). Suites with reasoning off via a chat template that opens the answer
# directly (models/inkling-nothink.jinja), then Aider with the model default reasoning (embedded template), 32K context.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:$1/health)" = 200 ] && return 0; sleep 10; done; return 1; }
log "inkgguf start"
log "speed inkgguf"; (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py inkling-gguf-pro2000 http://127.0.0.1:8084 2>&1 | tail -1) > results/speed-inkgguf.txt
log "owui inkgguf"; timeout 10800 python3 owui_tasks.py gen http://127.0.0.1:8084 inkgguf private/owui_chats.json private --n 120 > results/owui-gen-inkgguf.log 2>&1
log "lm-eval inkgguf"; PORT=8084 MODEL=inkling-gguf TOK=/models/inkling-tok RULER_LENS="[4096,16384]" ./qe_run.sh inkgguf > results/qe-inkgguf.log 2>&1
log "aider inkgguf"
GNP=1 GCTX=32768 ./serve.sh inkgguf > /dev/null; sleep 10; up 8084 || log "FAILED inkgguf think"
cd ~/bench/subagent-eval-dec2026
python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8090 --upstream http://127.0.0.1:8084 --key-file /data/apps/bin/api-key --log logs/requests.jsonl --timeout 10800 > logs/proxy-8090.out 2>&1 &
PX=$!; sleep 2
AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=32768 SAMPLING=card RUN_SUFFIX=-pro2000 ./aider/run_polyglot.sh inkling-gguf > logs/aider-polyglot-90-inkling-gguf-card-pro2000.log 2>&1
kill $PX
cd /data/apps/quant-eval; ./serve.sh stop; log "inkgguf end"
