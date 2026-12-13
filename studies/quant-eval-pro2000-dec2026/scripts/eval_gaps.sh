#!/bin/bash
# RTX 5090 (GPU 0, :8085): fill the quality gaps of models that so far only had Aider -- Open WebUI tasks and lm-eval
# (thinking off, 4 slots x 48K). MoE models that do not fit in 32 GB get the fewest expert layers on the CPU.
# Step 0: Ornith NVFP4 RULER again through prefix_proxy (vLLM closed RULER's answer prefix -> variable tracking ~0).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
K() { head -1 $KEY_FILE; }
running() { docker ps --filter "name=^$1\$" --format "{{.Status}}" | grep -q Up; }
up() {   # name port np ctx [skip-props]  -> 0 ok, 1 failed, 2 thinking not off
  for i in $(seq 1 180); do
    running $1 || { sleep 5; running $1 || return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:$2/health)" = 200 ] && break; sleep 10; done
  n=vllm
  if [ -z "$5" ]; then
    n=$(curl -s -m 10 -H "Authorization: Bearer $(K)" http://127.0.0.1:$2/props | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("total_slots"), d["default_generation_settings"]["n_ctx"])')
    [ "$n" = "$3 $(( $4 / $3 ))" ] || { log "CHECK $1: slots/ctx per slot = $n, expected $3 $(( $4 / $3 ))"; return 1; }
  fi
  r=$(curl -s -m 900 http://127.0.0.1:$2/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" \
      -d "{\"model\":\"$1\",\"max_tokens\":400,\"temperature\":0,\"messages\":[{\"role\":\"user\",\"content\":\"What is 3+5? Reply with the number only.\"}]}" \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; print(len(m.get("reasoning_content") or ""), repr((m.get("content") or "")[:40]))')
  case "$r" in 0\ *) log "CHECK $1 ok: $n, thinking off, answer $r"; return 0 ;; *) log "CHECK $1: thinking NOT off ($r)"; return 2 ;; esac
}

# --- step 0: Ornith NVFP4 RULER through prefix_proxy
docker rm -f ornnv >/dev/null 2>&1
docker run -d --name ornnv --gpus '"device=0"' --network host --ipc host -v $PWD/models:/models:ro -e VLLM_API_KEY="$(K)" \
  vllm/vllm-openai:v0.35.0 --model /models/ornith-nvfp4 --served-model-name ornnv /models/ornith-nvfp4 --max-model-len 49152 \
  --max-num-seqs 4 --gpu-memory-utilization 0.90 --limit-mm-per-prompt '{"image":0,"video":0}' --reasoning-parser qwen3 \
  --default-chat-template-kwargs '{"enable_thinking":false}' --host 0.0.0.0 --port 8085 > /dev/null
sleep 15
if up ornnv 8085 4 196608 skip; then
  python3 prefix_proxy.py 8086 http://127.0.0.1:8085 > results/prefix_proxy.log 2>&1 & PX=$!; sleep 2
  [ -d results/lm-eval/ornnv/ruler ] && mv results/lm-eval/ornnv/ruler results/lm-eval/ornnv/ruler.no-prefix
  log "ruler ornnv via prefix_proxy"
  PORT=8086 MODEL=ornnv TOK=/models/ornith-nvfp4 RULER_LENS="[4096,16384]" ./qe_run.sh ornnv ruler > results/qe-ornnv-ruler2.log 2>&1
  kill $PX
else log "FAILED ornnv ruler rerun"; fi
docker rm -f ornnv >/dev/null 2>&1

# --- gaps: models that so far only had Aider
for m in gigachat qwen36 qwen4; do
  case $m in
    gigachat) IMG=gigachat4-llamacpp:latest; P=/giga/GigaChat4-37B-A4B-Q4_K_M/GigaChat4-37B-A4B-Q4_K_M.gguf; TOK=/models/gigachat4-tok
              KW='{"reasoning":false}'; XA="--chat-template-file /models/gigachat4-tok/chat_template.jinja" ;;
    qwen36)   IMG=qwen4-llamacpp:b12986; P=$R/qwen36-Q8_0/Qwen3.6-35B-A3B-Q8_0.gguf; TOK=/models/qwen36-tok
              KW='{"enable_thinking":false}'; XA="" ;;
    qwen4)    IMG=qwen4-llamacpp:b12986; P=$R/qwen4-Q4_K_M/Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf; TOK=/models/qwen4-tok
              KW='{"enable_thinking":false}'; XA="" ;;
  esac
  ok=0
  for k in 0 2 4 6 8 10 12 16 20 24; do
    docker rm -f $m >/dev/null 2>&1
    docker run -d --name $m --gpus '"device=0"' --network host -v $PWD/models:/models:ro -v /home/llm_agent_ro/gigachat4:/giga:ro \
      -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server $IMG -m $P --alias $m -ngl 999 --n-cpu-moe $k -c 196608 -np 4 \
      -fa on --jinja --reasoning-format auto --chat-template-kwargs "$KW" $XA --host 0.0.0.0 --port 8085 \
      --api-key-file /run/key --no-webui > /dev/null
    sleep 10; up $m 8085 4 196608; rc=$?
    [ $rc = 0 ] && { ok=1; log "$m quality server 4 x 49152, --n-cpu-moe $k"; break; }
    [ $rc = 2 ] && break   # loads fine but thinks: more CPU layers will not help
  done
  [ $ok = 1 ] || { log "FAILED quality $m"; docker rm -f $m >/dev/null 2>&1; continue; }
  log "owui $m"; timeout 14400 python3 owui_tasks.py gen http://127.0.0.1:8085 $m private/owui_chats.json private --n 120 > results/owui-gen-$m.log 2>&1
  log "lm-eval $m"; PORT=8085 MODEL=$m TOK=$TOK RULER_LENS="[4096,16384]" ./qe_run.sh $m > results/qe-$m.log 2>&1
  log "$m quality done"; docker rm -f $m >/dev/null 2>&1
done
log "gaps end"
