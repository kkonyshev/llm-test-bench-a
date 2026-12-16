#!/bin/bash
# Speed on the RTX 5090 (GPU 0, :8086) for models measured only on the PRO 2000 (user OK 16.12: "run everything while the 5090 is free").
# One request at a time, 48K, all weights in VRAM: bench2.py (decode, prompt 2K/8K/32K) + bench_long.py (decode after 8K / 30K).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; OUT=results/speed-5090.txt; R=/models/fedora-ra; LL=qwen4-llamacpp:b12986
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
up() { for i in $(seq 1 90); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8086/health)" = 200 ] && return 0
       docker ps -a --filter name=^speed-5090$ --format "{{.Status}}" | grep -q Exited && return 1; sleep 5; done; return 1; }
log "speed 5090 start"
NT='--chat-template-kwargs {"enable_thinking":false} --reasoning-format auto'
while IFS='|' read lab path extra; do
  [ -z "$lab" ] && continue
  docker rm -f speed-5090 >/dev/null 2>&1
  docker run -d --name speed-5090 --gpus '"device=0"' --network host -v $PWD/models:/models:ro -v /data/apps/strata-test/remote-models:/fedora:ro \
    -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server $LL -m $path -ngl 999 -c 49152 -np 1 -fa on --jinja $extra \
    --host 127.0.0.1 --port 8086 --api-key-file /run/key --no-webui > /dev/null
  if ! up; then echo "$lab: DOES NOT START ($(docker logs speed-5090 2>&1 | grep -oE "cudaMalloc failed|failed to fit[^,]*|error[^,]*" | head -1))" >> $OUT; continue; fi
  echo "== $lab 48K x 1 | VRAM $(nvidia-smi -i 0 --query-gpu=memory.used --format=csv,noheader)" >> $OUT
  (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py "$lab" http://127.0.0.1:8086 2>&1 | tail -1) >> $OUT
  timeout 1800 python3 bench_long.py http://127.0.0.1:8086 "$lab" 8000 30000 >> $OUT
done <<LIST
inkling-nvfp4-gguf|$R/inkling-gguf/inkling-2-mini-nvfp4.gguf|--chat-template-file /models/inkling-nothink.jinja --reasoning-format auto
inkling-ud-q4_k_xl|/fedora/inkling-2-mini/Inkling-2-Mini-UD-Q4_K_XL.gguf|--chat-template-file /models/inkling-nothink.jinja --reasoning-format auto
gemma-4-e4b-qat|$R/gemma-4-e4b/gemma-4-E4B_q4_0-it.gguf|$NT --chat-template-file /models/gemma4-tok/chat_template.jinja
gemma-4-e4b-q8|$R/gemma-4-e4b/gemma-4-E4B-it-Q8_0.gguf|$NT --chat-template-file /models/gemma4-tok/chat_template.jinja
gemma-4-12b-qat|$R/gemma-4-12b/gemma-4-12b-it-qat-q4_0.gguf|$NT --chat-template-file /models/gemma4-12b-tok/chat_template.jinja
gpt-oss-20b|$R/gpt-oss-20b/gpt-oss-20b-MXFP4.gguf|--chat-template-kwargs {"reasoning_effort":"low"} --reasoning-format auto
qwen3.8-27b-iq4_xs|$R/qwen3.8-27b/Qwen3.8-27B-UD-IQ4_XS.gguf|$NT
qwen3.5-9b-q4_k_m|/models/qwen35-9b-gguf/Qwen3.5-9B-Q4_K_M.gguf|$NT
LIST
docker rm -f speed-5090 >/dev/null 2>&1
log "speed 5090 end (the 5090 is free for DeepSeek)"
