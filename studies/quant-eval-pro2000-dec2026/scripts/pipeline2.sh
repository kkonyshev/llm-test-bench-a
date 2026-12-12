#!/bin/bash
# Second pass (after fixing RULER lengths and BFCL auth): Q8 RULER + BFCL, then Q4_K_M and NVFP4 with every suite, then the judge.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
wait_up() { for i in $(seq 1 90); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && return 0; sleep 10; done; return 1; }
suite() {
  v=$1
  log "speed $v"; (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py qwen35-9b-$v http://127.0.0.1:8084 2>&1 | tail -1) > results/speed-$v.txt
  log "agreement $v"; timeout 7200 python3 token_agreement.py cand http://127.0.0.1:8084 results/agreement $v > results/agreement/$v.log 2>&1
  log "owui $v"; timeout 7200 python3 owui_tasks.py gen http://127.0.0.1:8084 $v private/owui_chats.json private --n 120 > results/owui-gen-$v.log 2>&1
  log "lm-eval $v"; ./qe_run.sh $v > results/qe-$v.log 2>&1
  log "bfcl $v"; ./bfcl_run.sh $v >> results/pipeline.log 2>&1
  log "done $v"
}
log "pipeline2 start"
log "lm-eval q8 ruler"; ./qe_run.sh q8 ruler >> results/qe-q8.log 2>&1
log "bfcl q8"; ./bfcl_run.sh q8 >> results/pipeline.log 2>&1
for v in q4 nvfp4; do
  log "serve $v"; ./serve.sh $v >/dev/null 2>&1
  if wait_up; then sleep 20; suite $v; else log "FAILED to start $v: $(docker logs --tail 5 quant-eval-server 2>&1 | tr "\n" " " | cut -c1-400)"; fi
done
./serve.sh stop
log "judge"; timeout 36000 python3 owui_tasks.py judge http://127.0.0.1:8080 private/owui_chats.json private q8,q4,nvfp4 --n 120 > results/owui-judge.log 2>&1
log "pipeline end"
