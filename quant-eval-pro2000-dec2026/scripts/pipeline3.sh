#!/bin/bash
# Third pass: RULER again for Q8 and Q4_K_M with 30 samples from every length (4K/16K/32K); NVFP4 already gets it in pass 2.
cd /data/apps/quant-eval
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
wait_up() { for i in $(seq 1 90); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && return 0; sleep 10; done; return 1; }
while ! grep -q "^.* judge$" results/pipeline.log; do sleep 120; done
log "pipeline3 start"
for v in q8 q4; do
  log "serve $v"; ./serve.sh $v >/dev/null 2>&1
  if wait_up; then sleep 10; mv results/lm-eval/$v/ruler.log results/lm-eval/$v/ruler-4k-only.log; log "ruler $v"; ./qe_run.sh $v ruler >> results/qe-$v.log 2>&1; else log "FAILED to start $v"; fi
done
./serve.sh stop
log "pipeline3 end"
