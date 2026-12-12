#!/bin/bash
# Whole quant-eval run, unattended: finish Q8, then Q4_K_M and NVFP4 with every suite, then the DeepSeek judge.
# Log: results/pipeline.log.  Each step logs start/end; a failed step is logged and the pipeline goes on.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
wait_up() { for i in $(seq 1 90); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && return 0; sleep 10; done; return 1; }
suite() {   # variant
  v=$1
  log "speed $v"; (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py qwen35-9b-$v http://127.0.0.1:8084 2>&1 | tail -1) > results/speed-$v.txt
  if [ "$v" != q8 ]; then log "agreement $v"; timeout 7200 python3 token_agreement.py cand http://127.0.0.1:8084 results/agreement $v > results/agreement/$v.log 2>&1; fi
  if [ "$v" != q8 ]; then log "owui $v"; timeout 7200 python3 owui_tasks.py gen http://127.0.0.1:8084 $v private/owui_chats.json private --n 120 > results/owui-gen-$v.log 2>&1; fi
  if [ "$v" != q8 ]; then log "lm-eval $v"; ./qe_run.sh $v > results/qe-$v.log 2>&1; fi
  log "bfcl $v"; ./bfcl_run.sh $v >> results/pipeline.log 2>&1
  log "done $v"
}
log "pipeline start"
while pgrep -f "[q]e_run.sh q8" >/dev/null; do sleep 60; done     # the Q8 lm-eval run already going
suite q8
for v in q4 nvfp4; do
  log "serve $v"; ./serve.sh $v >/dev/null 2>&1
  if wait_up; then sleep 20; suite $v; else log "FAILED to start $v: $(docker logs --tail 5 quant-eval-server 2>&1 | tr "\n" " " | cut -c1-400)"; fi
done
./serve.sh stop
log "judge"; timeout 36000 python3 owui_tasks.py judge http://127.0.0.1:8080 private/owui_chats.json private q8,q4,nvfp4 --n 120 > results/owui-judge.log 2>&1
log "pipeline end"
