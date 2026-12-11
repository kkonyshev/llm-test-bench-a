#!/bin/bash
# BerryLM-OS (rwb-ai, 18.3B-A3.2B MoE) on the RTX PRO 2000 with llama.cpp from PR #30234.
# Q4_K_M: 4 slots x 40K, all in VRAM. Q6_K (15.1 GB): 1 slot x 16K, the largest that fits.
# Suites with thinking off (enable_thinking=false, server-wide); Aider with the model default (thinking on, GGUF sampling).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && return 0; sleep 10; done; return 1; }
run() {   # variant ctx np
  v=$1; L=${v/-/}   # berry-q4 -> berryq4
  log "$v start"
  GCTX=$2 GNP=$3 ./serve.sh $v > /dev/null; sleep 10; up || { log "FAILED to start $v"; return; }
  log "speed $v"; (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py $L-pro2000 http://127.0.0.1:8084 2>&1 | tail -1) > results/speed-$L.txt
  log "owui $v"; timeout 10800 python3 owui_tasks.py gen http://127.0.0.1:8084 $L private/owui_chats.json private --n 120 > results/owui-gen-$L.log 2>&1
  log "lm-eval $v"; PORT=8084 MODEL=$v TOK=/models/berrylm-tok RULER_LENS="[4096,16384]" ./qe_run.sh $L > results/qe-$L.log 2>&1
  log "aider $v"
  BTHINK=1 GCTX=$2 GNP=1 ./serve.sh $v > /dev/null; sleep 10; up || log "FAILED $v think"
  (cd ~/bench/subagent-eval-dec2026 && (grep -q "^$v " aider/profiles.txt || echo "$v $v" >> aider/profiles.txt)
   python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8090 --upstream http://127.0.0.1:8084 --key-file /data/apps/bin/api-key \
     --log logs/requests.jsonl --timeout 10800 > logs/proxy-8090.out 2>&1 &
   PX=$!; sleep 2
   AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=$2 SAMPLING=card RUN_SUFFIX=-pro2000 ./aider/run_polyglot.sh $v \
     > logs/aider-polyglot-90-$v-card-pro2000.log 2>&1
   kill $PX)
  log "$v end"
}
log "berry start"
run berry-q4 49152 4
while [ ! -f models/berrylm/BerryLM-OS-Q6_K.gguf ]; do sleep 60; done
run berry-q6 16384 1
./serve.sh stop
log "berry end"
