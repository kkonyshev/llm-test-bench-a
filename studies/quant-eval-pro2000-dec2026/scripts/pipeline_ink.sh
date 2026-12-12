#!/bin/bash
# Inkling-2-Mini SQ-15 on the RTX PRO 2000 (:8087, Strata 0.2.26, 4 slots, 48K): the quant-eval suites with reasoning off
# (as for Qwen3.5-9B), then Aider Polyglot-90 with the model card sampling and reasoning on (as the Fedora Inkling run).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
log "inkling start"
log "owui inkling"; OWUI_EXTRA="{\"reasoning_effort\": \"none\"}" timeout 10800 python3 owui_tasks.py gen http://127.0.0.1:8087 inkling private/owui_chats.json private --n 120 > results/owui-gen-inkling.log 2>&1
log "lm-eval inkling"; PORT=8087 MODEL=inkling-2-mini-sq-15 TOK=/models/inkling-tok GEN=reasoning_effort=none ./qe_run.sh inkling > results/qe-inkling.log 2>&1
log "aider inkling"
cd ~/bench/subagent-eval-dec2026
UPSTREAM=http://127.0.0.1:8087 KEY_FILE=/data/apps/bin/api-key TIMEOUT=10800 proxy/ctl.sh start > /dev/null
AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=49152 SAMPLING=card RUN_SUFFIX=-pro2000 ./aider/run_polyglot.sh inkling-sq15 > logs/aider-polyglot-90-inkling-sq15-card-pro2000.log 2>&1
proxy/ctl.sh stop > /dev/null
cd /data/apps/quant-eval; log "inkling end"
