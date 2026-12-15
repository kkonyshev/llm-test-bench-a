#!/bin/bash
# BFCL retry on the RTX PRO 2000 for queue steps that failed to start: the queue served every variant with 64K x 4 slots,
# which does not fit for some models (speed run: Inkling UD-Q4 fits 48K only with 6 expert layers on the CPU).
# Runs after the queue ends: 48K x 4 slots, then more expert layers on the CPU, until the server starts.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
K() { head -1 $KEY_FILE; }
until grep -q "bfcl queue end" results/pipeline.log; do sleep 120; done
log "bfcl retry start (48K x 4 for steps that did not start at 64K)"
serve() {   # tag image path kwargs extra
  docker rm -f bfcl-srv >/dev/null 2>&1
  docker run -d --name bfcl-srv --gpus '"device=1"' --network host -v $PWD/models:/models:ro -v /home/llm_agent_ro/gigachat4:/giga:ro \
    -v /data/apps/strata-test/remote-models:/fedora:ro -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server $2 -m $3 --alias $1 -ngl 999 -c 49152 -np 4 -fa on --jinja \
    --reasoning-format auto --chat-template-kwargs "$4" $5 --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
  for i in $(seq 1 120); do
    docker ps --filter name=^bfcl-srv$ --format "{{.Status}}" | grep -q Up || { docker logs bfcl-srv > results/bfcl-retry-$1.srvlog 2>&1; return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && break; sleep 10; done
  r=$(curl -s -m 300 http://127.0.0.1:8084/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" -d '{"model":"x","temperature":0,"max_tokens":800,
      "tools":[{"type":"function","function":{"name":"get_weather","description":"Current weather for a city","parameters":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}}],
      "messages":[{"role":"user","content":"What is the weather in Lier right now?"}]}' \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; t=m.get("tool_calls") or []; print(len(t), t[0]["function"]["name"] if t else "", (t[0]["function"]["arguments"] if t else repr((m.get("content") or "")[:60])))')
  case "$r" in 1\ get_weather*) log "CHECK bfcl $1 (retry 48K x 4, $5) ok: tool call $r"; return 0 ;; *) log "CHECK bfcl $1 (retry): no proper tool call ($r)"; return 2 ;; esac
}
LL=qwen4-llamacpp:b12986
NT='{"enable_thinking":false}'
while IFS='|' read tag img path kw tmpl moe; do
  [ -z "$tag" ] && continue
  grep -q "FAILED bfcl $tag " results/pipeline.log || continue      # only steps that failed in the queue
  done_=0
  for m in $moe; do
    x="$tmpl"; [ "$m" != 0 ] && x="$tmpl --n-cpu-moe $m"
    serve $tag $img $path "$kw" "$x"; rc=$?
    if [ $rc = 0 ]; then log "bfcl-fc $tag (retry 48K x 4, n-cpu-moe $m)"; ./bfcl_fc.sh $tag http://127.0.0.1:8084 >> results/pipeline.log 2>&1; done_=1; break; fi
    [ $rc = 2 ] && break
  done
  [ $done_ = 0 ] && log "FAILED bfcl $tag retry (see results/bfcl-retry-$tag.srvlog)"
  docker rm -f bfcl-srv >/dev/null 2>&1
done <<EOF
inkudq4|$LL|/fedora/inkling-2-mini/Inkling-2-Mini-UD-Q4_K_XL.gguf|{}|--chat-template-file /models/inkling-nothink.jinja|6 8 12
gigachat|gigachat4-llamacpp:latest|/giga/GigaChat4-37B-A4B-Q4_K_M/GigaChat4-37B-A4B-Q4_K_M.gguf|{"reasoning":false}|--chat-template-file /models/gigachat4-tok/chat_template.jinja|16 20 24
qwen4|$LL|$R/qwen4-Q4_K_M/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf|$NT||16 20 24
qwen36|$LL|$R/qwen36-Q8_0/Qwen3.6-35B-A3B-Q8_0.gguf|$NT||28 32 36
EOF
log "bfcl retry end"
