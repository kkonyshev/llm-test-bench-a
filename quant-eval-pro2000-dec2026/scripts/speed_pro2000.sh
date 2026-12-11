#!/bin/bash
# Speed of each GGUF on the RTX PRO 2000 (GPU 1), 1 request at a time: bench2.py (decode with a short prompt; prompt
# 2K/8K/32K) + bench_long.py (decode after an 8K / 30K prompt). Two configs where the test context does not fit:
#   fit  = the largest context with every weight in VRAM;   test = 48K like the quality runs, extra expert layers on the CPU.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; OUT=results/speed-pro2000.txt
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 90); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && return 0
       docker ps -a --filter name=speed-pro2000 --format "{{.Status}}" | grep -q Exited && return 1; sleep 5; done; return 1; }
one() {   # label image modelpath ctx extra-args
  docker rm -f speed-pro2000 >/dev/null 2>&1
  docker run -d --name speed-pro2000 --gpus '"device=1"' --network host -v $PWD/models:/models:ro \
    -v /data/apps/strata-test/remote-models:/fedora:ro -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server $2 \
    -m $3 -ngl 999 -c $4 -np 1 -fa on --jinja $5 --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
  if ! up; then echo "$1 ctx=$4 $5: DOES NOT FIT ($(docker logs speed-pro2000 2>&1 | grep -oE "cudaMalloc failed|failed to fit[^,]*" | head -1))" >> $OUT; return 1; fi
  vram=$(nvidia-smi -i 1 --query-gpu=memory.used --format=csv,noheader)
  echo "== $1 ctx=$4 $5 | VRAM $vram" >> $OUT
  (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py "$1" http://127.0.0.1:8084 2>&1 | tail -1) >> $OUT
  timeout 1800 python3 bench_long.py http://127.0.0.1:8084 "$1" 8000 $(( $4 > 32768 ? 30000 : $4 - 1500 )) >> $OUT
  return 0
}
both() {   # label image modelpath extra: fit (largest ctx in VRAM) and test (48K, CPU expert layers as needed)
  for c in 49152 40960 32768 24576 16384 8192; do one "$1 fit" $2 $3 $c "$4" && break; done
  for k in 0 1 2 3 4 6 8 12 16; do one "$1 test48K" $2 $3 49152 "$4 --n-cpu-moe $k" && break; done
}
NOTHINK_INK="--chat-template-file /models/inkling-nothink.jinja --reasoning-format auto"
NOTHINK_BERRY='--chat-template-kwargs {"enable_thinking":false} --reasoning-format auto'
log "speed pro2000 start"
both "inkling-nvfp4-gguf" qwen4-llamacpp:b12986 /models/inkling-gguf/inkling-2-mini-nvfp4.gguf "$NOTHINK_INK"
both "inkling-ud-q4_k_xl" qwen4-llamacpp:b12986 /fedora/inkling-2-mini/Inkling-2-Mini-UD-Q4_K_XL.gguf "$NOTHINK_INK"
both "berrylm-q4_k_m" berrylm-llamacpp:pr30234 /models/berrylm/BerryLM-OS-Q4_K_M.gguf "$NOTHINK_BERRY"
both "berrylm-q6_k" berrylm-llamacpp:pr30234 /models/berrylm/BerryLM-OS-Q6_K.gguf "$NOTHINK_BERRY"
docker rm -f speed-pro2000 >/dev/null 2>&1
log "speed pro2000 end"
