#!/bin/bash
# Small models that fit in 16 GB: SPEED and QUALITY both on the RTX PRO 2000 (GPU 1, :8084); Aider later on the 5090.
# Quality does not depend on the card (same weights, same llama.cpp build, greedy decoding).
# Usage: eval_pro2000.sh FAMILY. Per variant: speed (1 x 48K) -> token agreement vs the first variant, Open WebUI tasks,
# lm-eval suites (thinking off) with 4 slots, >= 32K per slot (RULER 16K needs ~17K + answer).
F=$1; cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra
case $F in
  nemotron) V="nemq8:$R/nemotron-nano-9b-v2/nvidia_NVIDIA-Nemotron-Nano-9B-v2-Q8_0.gguf nemq4:$R/nemotron-nano-9b-v2/nvidia_NVIDIA-Nemotron-Nano-9B-v2-Q4_K_M.gguf"
            TOK=/models/nemotron-tok; XA="--chat-template-file /models/nemotron-hf.jinja" ;;
  gemma)    V="gemq8:$R/gemma-4-e4b/gemma-4-E4B-it-Q8_0.gguf gemq4:$R/gemma-4-e4b/gemma-4-E4B-it-Q4_K_M.gguf gemqat:$R/gemma-4-e4b/gemma-4-E4B_q4_0-it.gguf"
            TOK=/models/gemma4-tok ;;
  *) echo "unknown family"; exit 2 ;;
esac
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() {   # name np ctx: wait for health, then check it is OUR container with the requested slots and context, thinking off
  for i in $(seq 1 120); do
    docker ps -a --filter name=^$1\$ --format "{{.Status}}" | grep -q Up || { sleep 5; docker ps -a --filter name=^$1\$ --format "{{.Status}}" | grep -q Up || return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && break; sleep 10; done
  p=$(curl -s -m 10 -H "Authorization: Bearer $(head -1 $KEY_FILE)" http://127.0.0.1:8084/props)
  n=$(echo "$p" | python3 -c "import json,sys; d=json.load(sys.stdin); print(d.get(\"total_slots\"), d[\"default_generation_settings\"][\"n_ctx\"])")
  [ "$n" = "$2 $(( $3 / $2 ))" ] || { log "CHECK $1: slots/ctx per slot = $n, expected $2 $(( $3 / $2 ))"; return 1; }
  r=$(curl -s -m 600 http://127.0.0.1:8084/v1/chat/completions -H "Authorization: Bearer $(head -1 $KEY_FILE)" -H "Content-Type: application/json" \
      -d "{\"model\":\"$1\",\"max_tokens\":400,\"temperature\":0,\"messages\":[{\"role\":\"user\",\"content\":\"What is 3+5? Reply with the number only.\"}]}" \
      | python3 -c "import json,sys; m=json.load(sys.stdin)[\"choices\"][0][\"message\"]; print(len(m.get(\"reasoning_content\") or \"\"), repr((m.get(\"content\") or \"\")[:40]))")
  case "$r" in 0\ *) log "CHECK $1 ok: $n, thinking off, answer $r"; return 0 ;; *) log "CHECK $1: thinking NOT off ($r)"; return 1 ;; esac
}
serve() {   # name path ctx np -- removes every server of this script first, so nothing else holds :8084
  docker rm -f $(docker ps -aq --filter name=^sp- ) $(for v in $V; do echo ${v%%:*}; done) >/dev/null 2>&1
  docker run -d --name $1 --gpus "\"device=1\"" --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
    --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 -m $2 --alias $1 -ngl 999 -c $3 -np $4 -fa on --jinja \
    --reasoning-format auto --chat-template-kwargs "{\"enable_thinking\":false}" $XA --host 0.0.0.0 --port 8084 \
    --api-key-file /run/key --no-webui > /dev/null
  sleep 10; up $1 $4 $3
}
A=results/agreement-$F; mkdir -p $A; first=1; log "$F pro2000 start"
for v in $V; do tag=${v%%:*}; path=${v#*:}
  if serve sp-$tag $path 49152 1; then
    echo "== $tag (llama) 1 x 48K | VRAM $(nvidia-smi -i 1 --query-gpu=memory.used --format=csv,noheader)" >> results/speed-pro2000.txt
    (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py "$tag-pro2000" http://127.0.0.1:8084 2>&1 | tail -1) >> results/speed-pro2000.txt
    timeout 1800 python3 bench_long.py http://127.0.0.1:8084 "$tag-pro2000" 8000 30000 >> results/speed-pro2000.txt
    log "$tag speed done"
  else log "FAILED speed $tag"; fi
  ok=0; for c in 196608 131072; do serve $tag $path $c 4 && { ok=1; log "$tag quality server 4 x $((c/4))"; break; }; done
  [ $ok = 1 ] || { log "FAILED quality $tag (does not fit 4 x 32K)"; continue; }
  if [ $first = 1 ]; then log "agreement ref $tag"; timeout 7200 python3 token_agreement.py ref http://127.0.0.1:8084 $A --n 64 --len 128 > $A/ref.log 2>&1; first=0
  else log "agreement $tag"; timeout 7200 python3 token_agreement.py cand http://127.0.0.1:8084 $A $tag > $A/$tag.log 2>&1; fi
  log "owui $tag"; timeout 14400 python3 owui_tasks.py gen http://127.0.0.1:8084 $tag private/owui_chats.json private --n 120 > results/owui-gen-$tag.log 2>&1
  log "lm-eval $tag"; PORT=8084 MODEL=$tag TOK=$TOK RULER_LENS="[4096,16384]" ./qe_run.sh $tag > results/qe-$tag.log 2>&1
  log "$tag quality done"; docker rm -f $tag sp-$tag > /dev/null 2>&1
done
log "$F pro2000 end"
