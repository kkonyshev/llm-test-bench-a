#!/bin/bash
# Gemma-4-E4B only, with the official chat template (the GGUF template ignores enable_thinking). Aider Polyglot-90 on the RTX 5090 (GPU 0, :8085) for the small models whose lm-eval ran on the PRO 2000.
# Thinking ON, 1 slot x 48K (like Ornith), sampling from each model card. Checks: our container, 1 x 49152, thinking on.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
K() { head -1 $KEY_FILE; }
running() { docker ps --filter "name=^$1\$" --format "{{.Status}}" | grep -q Up; }
up_think() {   # name: wait for health, check 1 slot x 49152 and that the model DOES reason
  for i in $(seq 1 180); do
    running $1 || { sleep 5; running $1 || return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8085/health)" = 200 ] && break; sleep 10; done
  n=$(curl -s -m 10 -H "Authorization: Bearer $(K)" http://127.0.0.1:8085/props | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("total_slots"), d["default_generation_settings"]["n_ctx"])')
  [ "$n" = "1 49152" ] || { log "CHECK $1 (aider): slots/ctx = $n, expected 1 49152"; return 1; }
  r=$(curl -s -m 900 http://127.0.0.1:8085/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" \
      -d "{\"model\":\"$1\",\"max_tokens\":4000,\"temperature\":1.0,\"messages\":[{\"role\":\"user\",\"content\":\"A train leaves at 9:40 and travels 375 km at 85 km/h, then 2 h at 60 km/h. When does it arrive? Think carefully.\"}]}" \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; print(len(m.get("reasoning_content") or ""), repr((m.get("content") or "")[:40]))')
  case "$r" in 0\ *) log "CHECK $1 (aider): thinking NOT on ($r)"; return 1 ;; *) log "CHECK $1 (aider) ok: $n, thinking on, answer $r"; return 0 ;; esac
}
for v in \
  "gemq8|$R/gemma-4-e4b/gemma-4-E4B-it-Q8_0.gguf|--chat-template-file /models/gemma4-tok/chat_template.jinja --chat-template-kwargs {\"enable_thinking\":true}|temperature=1.0,top_p=0.95,top_k=64" \
  "gemqat|$R/gemma-4-e4b/gemma-4-E4B_q4_0-it.gguf|--chat-template-file /models/gemma4-tok/chat_template.jinja --chat-template-kwargs {\"enable_thinking\":true}|temperature=1.0,top_p=0.95,top_k=64" \
  "gemq4|$R/gemma-4-e4b/gemma-4-E4B-it-Q4_K_M.gguf|--chat-template-file /models/gemma4-tok/chat_template.jinja --chat-template-kwargs {\"enable_thinking\":true}|temperature=1.0,top_p=0.95,top_k=64"; do
  IFS='|' read tag path xa samp <<< "$v"
  name=aider-$tag
  docker rm -f $name >/dev/null 2>&1
  docker run -d --name $name --gpus '"device=0"' --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
    --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 -m $path --alias $name -ngl 999 -c 49152 -np 1 -fa on --jinja \
    --reasoning-format auto $xa --host 0.0.0.0 --port 8085 --api-key-file /run/key --no-webui > /dev/null
  sleep 10
  up_think $name || { log "FAILED aider server $tag"; docker rm -f $name >/dev/null 2>&1; continue; }
  (cd ~/bench/subagent-eval-dec2026 && (grep -q "^$tag " aider/profiles.txt || echo "$tag $name" >> aider/profiles.txt)
   python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8092 --upstream http://127.0.0.1:8085 --key-file $KEY_FILE \
     --log logs/requests.jsonl --timeout 10800 > logs/proxy-8092.out 2>&1 &
   PX=$!; sleep 2; log "aider $tag ($samp)"
   PROXY=http://127.0.0.1:8092/v1 AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=49152 SAMPLING="$samp" RUN_SUFFIX=-5090 \
     ./aider/run_polyglot.sh $tag > logs/aider-polyglot-90-$tag-5090.log 2>&1
   log "aider $tag done rc=$?"
   kill $PX)
  docker rm -f $name >/dev/null 2>&1
done
log "aider gemma end"
