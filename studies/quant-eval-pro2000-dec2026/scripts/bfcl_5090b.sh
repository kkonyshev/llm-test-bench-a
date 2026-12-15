#!/bin/bash
# BFCL (standard OpenAI tool calling) on the RTX 5090 for the variant that does not fit the PRO 2000: Inkling-2-Mini original
# (NVFP4+MXFP8, vLLM 0.35, tool parser "inkling"). Reasoning off as in lm-eval: through nothink_proxy (:8089 -> :8088).
# Runs after the Aider queue (aider batch1 end).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
log "bfcl inkorig rerun 2: served model name also gpt-4o-2024-11-20 (BFCL FC handler name; vLLM rejected it with 404 in rerun 1)"
docker rm -f bfcl-inkorig >/dev/null 2>&1
docker run -d --name bfcl-inkorig --gpus '"device=0"' --network host --ipc host -v $PWD/models:/models:ro \
  -e VLLM_API_KEY="$(head -1 $KEY_FILE)" vllm/vllm-openai:v0.35.0 --model /models/inkling-orig --served-model-name inkorig gpt-4o-2024-11-20 \
  --max-model-len 16384 --max-num-seqs 4 --gpu-memory-utilization 0.90 --limit-mm-per-prompt '{"image":0,"video":0}' \
  --reasoning-parser inkling --enable-auto-tool-choice --tool-call-parser inkling --host 127.0.0.1 --port 8088 > /dev/null
for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $(head -1 $KEY_FILE)" http://127.0.0.1:8088/v1/models)" = 200 ] && break; sleep 10; done
python3 nothink_proxy.py 8089 http://127.0.0.1:8088 > results/nothink_proxy_bfcl.log 2>&1 & NP=$!; sleep 2
r=$(curl -s -m 300 http://127.0.0.1:8089/v1/chat/completions -H "Authorization: Bearer $(head -1 $KEY_FILE)" -H "Content-Type: application/json" -d '{"model":"inkorig","temperature":0,"max_tokens":800,
    "tools":[{"type":"function","function":{"name":"get_weather","description":"Current weather for a city","parameters":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}}],
    "messages":[{"role":"user","content":"What is the weather in Lier right now?"}]}' \
    | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; t=m.get("tool_calls") or []; print(len(t), t[0]["function"]["name"] if t else "", (t[0]["function"]["arguments"] if t else repr((m.get("content") or "")[:60])))')
log "NOTE smoke test inkorig: $r"; log "bfcl-fc inkorig"; ./bfcl_fc.sh inkorig http://127.0.0.1:8089 >> results/pipeline.log 2>&1
kill $NP; docker rm -f bfcl-inkorig >/dev/null 2>&1
log "bfcl 5090 rerun2 end"
