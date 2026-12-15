#!/bin/bash
# BFCL (standard OpenAI tool calling) for EVERY tested variant whose files are on disk now (phase A), on the RTX PRO 2000 (:8084), AFTER the gpt-oss "high" run.
# Thinking OFF like lm-eval (gpt-oss: reasoning low). 4 slots x 16K (BFCL prompts are short). MoE 35-37B with expert layers on
# the CPU. Calibration: Qwen3.5-9B Q4_K_M is also run with the old Qwen prompting handler (bfcl_run.sh), as in the format study.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
until grep -q "q27 retry end" results/pipeline.log; do sleep 120; done   # after gpt-oss high and the Qwen3.8-27B retry
log "bfcl queue start"
K() { head -1 $KEY_FILE; }
serve() {   # tag image path kwargs extra
  docker rm -f bfcl-srv >/dev/null 2>&1
  docker run -d --name bfcl-srv --gpus '"device=1"' --network host -v $PWD/models:/models:ro -v /home/llm_agent_ro/gigachat4:/giga:ro \
    -v /data/apps/strata-test/remote-models:/fedora:ro -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server $2 -m $3 --alias $1 -ngl 999 -c 65536 -np 4 -fa on --jinja \
    --reasoning-format auto --chat-template-kwargs "$4" $5 --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
  for i in $(seq 1 120); do
    docker ps --filter name=^bfcl-srv$ --format "{{.Status}}" | grep -q Up || { log "CHECK bfcl $1: server exited"; return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && break; sleep 10; done
  # tool-calling smoke test: one function, the model must call it
  r=$(curl -s -m 300 http://127.0.0.1:8084/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" -d '{"model":"x","temperature":0,"max_tokens":800,
      "tools":[{"type":"function","function":{"name":"get_weather","description":"Current weather for a city","parameters":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}}],
      "messages":[{"role":"user","content":"What is the weather in Lier right now?"}]}' \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; t=m.get("tool_calls") or []; print(len(t), t[0]["function"]["name"] if t else "", (t[0]["function"]["arguments"] if t else repr((m.get("content") or "")[:60])))')
  case "$r" in 1\ get_weather*) log "CHECK bfcl $1 ok: tool call $r"; return 0 ;; *) log "CHECK bfcl $1: no proper tool call ($r)"; return 1 ;; esac
}
LL=qwen4-llamacpp:b12986
NT='{"enable_thinking":false}'
while IFS='|' read tag img path kw extra; do
  [ -z "$tag" ] && continue
  if serve $tag $img $path "$kw" "$extra"; then
    log "bfcl-fc $tag"; ./bfcl_fc.sh $tag http://127.0.0.1:8084 >> results/pipeline.log 2>&1
    [ $tag = q35q4 ] && { log "bfcl (Qwen handler) q35q4"; PORT=8084 ./bfcl_run.sh q35q4-qwenhandler >> results/pipeline.log 2>&1; }
  else log "FAILED bfcl $tag (server or tool-call check)"; fi
  docker rm -f bfcl-srv >/dev/null 2>&1
done <<EOF
q35q4|$LL|/models/qwen35-9b-gguf/Qwen3.5-9B-Q4_K_M.gguf|$NT|
gemqat|$LL|$R/gemma-4-e4b/gemma-4-E4B_q4_0-it.gguf|$NT|--chat-template-file /models/gemma4-tok/chat_template.jinja
gemq4|$LL|$R/gemma-4-e4b/gemma-4-E4B-it-Q4_K_M.gguf|$NT|--chat-template-file /models/gemma4-tok/chat_template.jinja
gemq8|$LL|$R/gemma-4-e4b/gemma-4-E4B-it-Q8_0.gguf|$NT|--chat-template-file /models/gemma4-tok/chat_template.jinja
g12qat|$LL|$R/gemma-4-12b/gemma-4-12b-it-qat-q4_0.gguf|$NT|--chat-template-file /models/gemma4-12b-tok/chat_template.jinja
nemq4|$LL|$R/nemotron-nano-9b-v2/nvidia_NVIDIA-Nemotron-Nano-9B-v2-Q4_K_M.gguf|$NT|--chat-template-file /models/nemotron-hf.jinja
nemq8|$LL|$R/nemotron-nano-9b-v2/nvidia_NVIDIA-Nemotron-Nano-9B-v2-Q8_0.gguf|$NT|--chat-template-file /models/nemotron-hf.jinja
gptoss|$LL|$R/gpt-oss-20b/gpt-oss-20b-MXFP4.gguf|{"reasoning_effort":"low"}|
q27iq4|$LL|$R/qwen3.8-27b/Qwen3.8-27B-UD-IQ4_XS.gguf|$NT|-ctk q8_0 -ctv q8_0 -c 32768 -np 2
berryq6|berrylm-llamacpp:pr30234|/models/berrylm/BerryLM-OS-Q6_K.gguf|$NT|
ornq4|$LL|$R/ornith-1.5-9b/Ornith-1.5-9B-Q4_K_M.gguf|$NT|
inkudq4|$LL|/fedora/inkling-2-mini/Inkling-2-Mini-UD-Q4_K_XL.gguf|{}|--chat-template-file /models/inkling-nothink.jinja --n-cpu-moe 6
gigachat|gigachat4-llamacpp:latest|/giga/GigaChat4-37B-A4B-Q4_K_M/GigaChat4-37B-A4B-Q4_K_M.gguf|{"reasoning":false}|--chat-template-file /models/gigachat4-tok/chat_template.jinja --n-cpu-moe 16
qwen4|$LL|$R/qwen4-Q4_K_M/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf|$NT|--n-cpu-moe 16
qwen36|$LL|$R/qwen36-Q8_0/Qwen3.6-35B-A3B-Q8_0.gguf|$NT|--n-cpu-moe 28
EOF
# Inkling SQ-10 (Strata 0.2.26) on the PRO 2000: reasoning off per request through inject_proxy. Absolute paths: env.sh sets HOME.
. /data/apps/strata-q4/env.sh; export STRATA_API_KEY="$(head -1 $KEY_FILE)"
$S launch --family inkling-2-mini --model sq-10 --gpu 1 --vision off --data-dir /data/apps/strata-q4/models --context 16k --parallel 4 \
   --tune skip --access lan --port 8087 --api-key-env STRATA_API_KEY --no-tui --yes --save-preset "P620 inkling-sq10 bfcl" > results/strata-bfcl.log 2>&1
for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $(K)" http://127.0.0.1:8087/health)" = 200 ] && break; sleep 10; done
log "bfcl-fc inksq10 (Strata)"; INJECT_NONE=1 /data/apps/quant-eval/bfcl_fc.sh inksq10 http://127.0.0.1:8087 >> /data/apps/quant-eval/results/pipeline.log 2>&1
$S launch --stop --preset "P620 inkling-sq10 bfcl" >/dev/null 2>&1
# Qwen3.8-Flash-Next NVFP4-GPTQ: the running Fedora Strata service (after its lm-eval), reasoning off per request
until grep -q "qwen38 fedora end" results/pipeline.log; do sleep 120; done
. private/fedora-host.env
log "bfcl-fc qwen38 (Fedora service)"; INJECT_NONE=1 ./bfcl_fc.sh qwen38 http://$FED:8081 private/fedora-strata.key >> results/pipeline.log 2>&1
log "bfcl queue end"
