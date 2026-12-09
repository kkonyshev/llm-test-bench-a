#!/bin/bash
# Fourth pass, two tracks at once:
#   A  PRO 2000 (GPU 1, :8084): NVFP4 weights-only (W4A16, same checkpoint, FP4 Marlin) - every suite
#   B  RTX 5090 (GPU 0, :8085): BF16 reference in llama.cpp - every suite; then token agreement of all variants vs BF16
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:$1/health)" = 200 ] && return 0; sleep 10; done; return 1; }
suite() {   # label port proxyport
  v=$1; P=$2; X=$3
  log "speed $v"; (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py qwen35-9b-$v http://127.0.0.1:$P 2>&1 | tail -1) > results/speed-$v.txt
  log "agreement $v"; timeout 7200 python3 token_agreement.py cand http://127.0.0.1:$P results/agreement $v > results/agreement/$v.log 2>&1
  log "owui $v"; timeout 7200 python3 owui_tasks.py gen http://127.0.0.1:$P $v private/owui_chats.json private --n 120 > results/owui-gen-$v.log 2>&1
  log "lm-eval $v"; PORT=$P ./qe_run.sh $v > results/qe-$v.log 2>&1
  log "bfcl $v"; PORT=$P PXPORT=$X ./bfcl_run.sh $v >> results/pipeline.log 2>&1
  log "done $v"
}
log "pipeline4 start"
( up 8084 && sleep 10 && suite w4a16 8084 8091; ./serve.sh stop ) &
(
  until [ -f models/qwen35-9b-gguf/Qwen3.5-9B-BF16.gguf ]; do sleep 60; done
  log "serve bf16"; ./serve.sh bf16 >/dev/null 2>&1
  if up 8085; then sleep 10; suite bf16 8085 8092; else log "FAILED to start bf16: $(docker logs --tail 5 quant-eval-bf16 2>&1 | tr "\n" " " | cut -c1-300)"; fi
  ./serve.sh stop-bf16
) &
wait
log "agreement vs bf16"; python3 rebase_agreement.py bf16 q8 q4 nvfp4 w4a16 > results/agreement/vs-bf16.log 2>&1
log "pipeline4 end"
