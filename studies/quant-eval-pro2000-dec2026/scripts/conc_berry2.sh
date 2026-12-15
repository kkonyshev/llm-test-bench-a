#!/bin/bash
# Retry of the BerryLM-OS Q6_K concurrency test: 64K context did not fit on the RTX PRO 2000 (the speed run fit 48K x 1 slot, 15.6 GB).
# The BFCL queue is paused (SIGSTOP) by hand; this waits for its running q27iq4 step, then:
#  1) concurrency test, 8 slots, context 48K -> 40K -> 32K (first that starts), server log kept;
#  2) BFCL for berryq6 with 4 slots x 12K (48K): the queue's own berryq6 step uses 64K and is expected to fail;
#  3) resumes the queue (SIGCONT).
cd /data/apps/quant-eval; KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
K() { head -1 $KEY_FILE; }
until grep -q "bfcl-fc q27iq4 rc=" results/pipeline.log; do sleep 30; done
docker rm -f bfcl-srv >/dev/null 2>&1
start() {   # name port ctx np
  docker rm -f $1 >/dev/null 2>&1
  docker run -d --name $1 --gpus '"device=1"' --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
    --entrypoint /opt/llama/llama-server berrylm-llamacpp:pr30234 -m /models/berrylm/BerryLM-OS-Q6_K.gguf --alias berryq6 \
    -ngl 999 -c $3 -np $4 -fa on --jinja --reasoning-format auto --chat-template-kwargs '{"enable_thinking":false}' \
    --host 127.0.0.1 --port $2 --api-key-file /run/key --no-webui > /dev/null
  for i in $(seq 1 90); do
    docker ps --filter name=^$1$ --format "{{.Status}}" | grep -q Up || { docker logs $1 > results/$1-ctx$3.srvlog 2>&1; docker rm -f $1 >/dev/null 2>&1; return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:$2/health)" = 200 ] && return 0; sleep 10; done
  docker logs $1 > results/$1-ctx$3.srvlog 2>&1; docker rm -f $1 >/dev/null 2>&1; return 1
}
ok=0
for c in 49152 40960 32768; do
  if start berry-conc 8089 $c 8; then ok=1; break; fi
  log "conc berryq6: ctx $c x 8 slots did not start ($(grep -oE "cudaMalloc failed[^\n]*|out of memory|failed to[^,]*" results/berry-conc-ctx$c.srvlog | head -1))"
done
if [ $ok = 1 ]; then
  s=$(curl -s http://127.0.0.1:8089/props | python3 -c 'import json,sys;d=json.load(sys.stdin);print(d.get("total_slots"),d["default_generation_settings"]["n_ctx"])')
  log "conc berryq6: start, slots/ctx-per-slot $s, GPU1 $(nvidia-smi -i 1 --query-gpu=memory.used --format=csv,noheader)"
  python3 conc_bench.py http://127.0.0.1:8089 $KEY_FILE results/conc-berryq6.json > results/conc-berryq6.log 2>&1 \
    && log "conc berryq6 done" || log "FAILED conc berryq6 (see results/conc-berryq6.log)"
else log "FAILED conc berryq6: no context from 48K to 32K started (server logs in results/berry-conc-ctx*.srvlog)"; fi
docker rm -f berry-conc >/dev/null 2>&1
# BFCL berryq6, 4 slots x 12K, same port and smoke test as the queue
if start bfcl-srv 8084 49152 4; then
  r=$(curl -s -m 300 http://127.0.0.1:8084/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" -d '{"model":"x","temperature":0,"max_tokens":800,
      "tools":[{"type":"function","function":{"name":"get_weather","description":"Current weather for a city","parameters":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}}],
      "messages":[{"role":"user","content":"What is the weather in Lier right now?"}]}' \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; t=m.get("tool_calls") or []; print(len(t), t[0]["function"]["name"] if t else "", (t[0]["function"]["arguments"] if t else repr((m.get("content") or "")[:60])))')
  case "$r" in
    1\ get_weather*) log "CHECK bfcl berryq6 (48K x 4) ok: tool call $r"; log "bfcl-fc berryq6 (48K x 4, outside the queue)"
                     ./bfcl_fc.sh berryq6 http://127.0.0.1:8084 >> results/pipeline.log 2>&1 ;;
    *) log "FAILED bfcl berryq6 (48K x 4): no proper tool call ($r)" ;;
  esac
else log "FAILED bfcl berryq6: 48K x 4 did not start"; fi
docker rm -f bfcl-srv >/dev/null 2>&1
log "NOTE the queue's own berryq6 step (64K) is expected to fail; BFCL berryq6 was run above with 48K"
kill -CONT $(pgrep -f "bash ./bfcl_queue.sh") && log "NOTE bfcl queue resumed (SIGCONT)"
log "conc berryq6 end2"
