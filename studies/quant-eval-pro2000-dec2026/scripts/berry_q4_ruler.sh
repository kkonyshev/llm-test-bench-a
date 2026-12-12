#!/bin/bash
# Re-run RULER for BerryLM-OS Q4_K_M after the Q6_K run on the 5090 ends (the first Q4 run had only 12K per slot).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
while ! grep -q "berry 5090 end" results/pipeline.log; do sleep 120; done
docker rm -f quant-eval-berry5090 >/dev/null 2>&1
docker run -d --name quant-eval-berry5090 --gpus '"device=0"' --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
  --entrypoint /opt/llama/llama-server berrylm-llamacpp:pr30234 -m /models/berrylm/BerryLM-OS-Q4_K_M.gguf --alias berry-q4 \
  -ngl 999 -c 196608 -np 4 -fa on --jinja --no-reasoning-preserve --reasoning-format auto \
  --chat-template-kwargs '{"enable_thinking":false}' --host 0.0.0.0 --port 8085 --api-key-file /run/key --no-webui > /dev/null
for i in $(seq 1 60); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8085/health)" = 200 ] && break; sleep 5; done
mv results/lm-eval/berryq4/ruler.log results/lm-eval/berryq4/ruler-12k-slots-failed.log
log "ruler berry-q4 (rerun on 5090, 4 x 48K)"; PORT=8085 MODEL=berry-q4 TOK=/models/berrylm-tok RULER_LENS="[4096,16384]" ./qe_run.sh berryq4 ruler >> results/qe-berryq4.log 2>&1
docker rm -f quant-eval-berry5090 >/dev/null
log "ruler berry-q4 end"
