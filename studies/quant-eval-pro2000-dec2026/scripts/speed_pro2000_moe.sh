#!/bin/bash
# Speed on the RTX PRO 2000 (GPU 1) of MoE GGUFs that do not fit in 16 GB: context 48K, the fewest expert layers on the
# CPU (--n-cpu-moe) that fit; bench2.py (decode, prompt 2K/8K/32K) + bench_long.py (decode after 8K / 30K prompts).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; OUT=results/speed-pro2000.txt
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 300); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && return 0
       docker ps -a --filter name=speed-pro2000 --format "{{.Status}}" | grep -q Exited && return 1; sleep 5; done; return 1; }
one() {   # label image modelpath ctx extra-args
  docker rm -f speed-pro2000 >/dev/null 2>&1
  docker run -d --name speed-pro2000 --gpus "\"device=1\"" --network host -v $PWD/models:/models:ro \
    -v /home/llm_agent_ro/gigachat4:/giga:ro -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server $2 \
    -m $3 -ngl 999 -c $4 -np 1 -fa on --jinja $5 --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
  if ! up; then echo "$1 ctx=$4 $5: DOES NOT FIT ($(docker logs speed-pro2000 2>&1 | grep -oE "cudaMalloc failed|failed to fit[^,]*|out of memory" | head -1))" >> $OUT; return 1; fi
  vram=$(nvidia-smi -i 1 --query-gpu=memory.used --format=csv,noheader)
  echo "== $1 ctx=$4 $5 | VRAM $vram" >> $OUT
  (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 2400 python3 bench2.py "$1" http://127.0.0.1:8084 2>&1 | tail -1) >> $OUT
  timeout 2400 python3 bench_long.py http://127.0.0.1:8084 "$1" 8000 30000 >> $OUT
  return 0
}
moe() { for k in 4 8 12 16 20 24 28 32 36 40 48; do one "$1 48K" $2 $3 49152 "$4 --n-cpu-moe $k" && return 0; done; return 1; }
NOTHINK=--chat-template-kwargs {enable_thinking:false} --reasoning-format auto
log "speed pro2000 moe start"
moe "gigachat4-q4_k_m" gigachat4-llamacpp:latest /giga/GigaChat4-37B-A4B-Q4_K_M/GigaChat4-37B-A4B-Q4_K_M.gguf "--reasoning-format auto" || log "FAILED speed gigachat4"
log "speed gigachat4 done"
moe "qwen4-35b-a3b-q4_k_m" qwen4-llamacpp:b12986 /models/fedora-ra/qwen4-Q4_K_M/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf "$NOTHINK" || log "FAILED speed qwen4"
log "speed qwen4 done"
moe "qwen3.6-35b-a3b-q8_0" qwen4-llamacpp:b12986 /models/fedora-ra/qwen36-Q8_0/Qwen3.6-35B-A3B-Q8_0.gguf "$NOTHINK" || log "FAILED speed qwen36"
docker rm -f speed-pro2000 >/dev/null 2>&1
log "speed pro2000 moe end"
