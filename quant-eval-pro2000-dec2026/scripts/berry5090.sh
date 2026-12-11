#!/bin/bash
# BerryLM-OS quality runs on the RTX 5090 (GPU 0, port 8085), llama.cpp from PR #30234.
# 1) Q4_K_M: continue the Aider run started on the PRO 2000 (same weights, same 48K context, thinking on).
# 2) Q6_K: all suites (thinking off) then Aider (thinking on), 4 slots x 48K - the full test context, all in VRAM.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8085/health)" = 200 ] && return 0; sleep 10; done; return 1; }
srv() {   # file think(0/1) ctx np
  docker rm -f quant-eval-berry5090 >/dev/null 2>&1
  KW='--chat-template-kwargs {"enable_thinking":false}'; [ "$2" = 1 ] && KW=""
  docker run -d --name quant-eval-berry5090 --gpus '"device=0"' --network host \
    -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server berrylm-llamacpp:pr30234 \
    -m /models/berrylm/$1 --alias $5 -ngl 999 -c $3 -np $4 -fa on --jinja --no-reasoning-preserve --reasoning-format auto \
    $KW --host 0.0.0.0 --port 8085 --api-key-file /run/key --no-webui > /dev/null
  sleep 10; up
}
aider() {   # profile ctx cont
  (cd ~/bench/subagent-eval-dec2026
   python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8092 --upstream http://127.0.0.1:8085 --key-file $KEY_FILE \
     --log logs/requests.jsonl --timeout 10800 > logs/proxy-8092.out 2>&1 &
   PX=$!; sleep 2
   CONT=$3 PROXY=http://127.0.0.1:8092/v1 AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=$2 SAMPLING=card RUN_SUFFIX=$4 \
     ./aider/run_polyglot.sh $1 >> logs/aider-polyglot-90-$1-card$4.log 2>&1
   kill $PX)
}
log "berry 5090 start"
srv BerryLM-OS-Q4_K_M.gguf 1 49152 1 berry-q4 || log "FAILED berry-q4 on 5090"
log "aider berry-q4 (continued on 5090)"; aider berry-q4 49152 1 -pro2000
srv BerryLM-OS-Q6_K.gguf 0 196608 4 berry-q6 || log "FAILED berry-q6 on 5090"
log "owui berry-q6"; timeout 10800 python3 owui_tasks.py gen http://127.0.0.1:8085 berryq6 private/owui_chats.json private --n 120 > results/owui-gen-berryq6.log 2>&1
log "lm-eval berry-q6"; PORT=8085 MODEL=berry-q6 TOK=/models/berrylm-tok RULER_LENS="[4096,16384]" ./qe_run.sh berryq6 > results/qe-berryq6.log 2>&1
srv BerryLM-OS-Q6_K.gguf 1 49152 1 berry-q6 || log "FAILED berry-q6 think on 5090"
(cd ~/bench/subagent-eval-dec2026 && (grep -q "^berry-q6 " aider/profiles.txt || echo "berry-q6 berry-q6" >> aider/profiles.txt))
log "aider berry-q6"; aider berry-q6 49152 "" -5090
docker rm -f quant-eval-berry5090 >/dev/null
log "berry 5090 end"
