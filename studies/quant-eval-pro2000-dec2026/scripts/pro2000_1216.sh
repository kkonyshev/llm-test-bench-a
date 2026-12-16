#!/bin/bash
# RTX PRO 2000 (GPU 1) queue, 16.12 (user OK): 1) concurrency for Gemma-4-E4B QAT and Qwen3.5-9B Q4_K_M in llama.cpp (8 slots x 5K,
# same conc_bench2.py as for vLLM); 2) BFCL for Inkling UD-Q4_K_XL with the model's own template + reasoning_effort none (the queue run
# used inkling-nothink.jinja and got 53 %); 3) gpt-oss-20b reasoning high in vLLM 0.35 (llama.cpp gave up to 71 % empty answers):
# GSM8K, IFEval, MGSM-ru, MMLU-Pro, 4 x 32K, answer limit 16384, reasoning_effort=high injected by a proxy.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra; LL=qwen4-llamacpp:b12986
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
K() { head -1 $KEY_FILE; }
wait_up() { for i in $(seq 1 90); do
    docker ps --filter name=^p2-srv$ --format "{{.Status}}" | grep -q Up || { docker logs p2-srv > results/p2-srv-$1.srvlog 2>&1; return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $(K)" http://127.0.0.1:8084/v1/models)" = 200 ] && return 0; sleep 10; done
  docker logs p2-srv > results/p2-srv-$1.srvlog 2>&1; return 1; }
lls() {   # label path ctx np extra
  docker rm -f p2-srv >/dev/null 2>&1
  docker run -d --name p2-srv --gpus '"device=1"' --network host -v $PWD/models:/models:ro -v /data/apps/strata-test/remote-models:/fedora:ro \
    -v $KEY_FILE:/run/key:ro --entrypoint /opt/llama/llama-server $LL -m $2 --alias $1 -ngl 999 -c $3 -np $4 -fa on --jinja --reasoning-format auto $5 \
    --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
  wait_up $1; }
log "pro2000 1216 start"
NT='--chat-template-kwargs {"enable_thinking":false}'
# 1. concurrency
for x in "gemqat|$R/gemma-4-e4b/gemma-4-E4B_q4_0-it.gguf|$NT --chat-template-file /models/gemma4-tok/chat_template.jinja" "q35q4|/models/qwen35-9b-gguf/Qwen3.5-9B-Q4_K_M.gguf|$NT"; do
  IFS='|' read t p e <<< "$x"
  if lls $t $p 40960 8 "$e"; then log "conc $t (llama.cpp, 8 x 5K)"
    python3 conc_bench2.py http://127.0.0.1:8084 $KEY_FILE results/conc-$t.json $t > results/conc-$t.log 2>&1; log "conc $t rc=$?"
  else log "FAILED conc $t (server did not start)"; fi
done
# 2. BFCL Inkling UD-Q4_K_XL, own template
ok=0
for moe in 8 12; do
  if lls inkudq4b /fedora/inkling-2-mini/Inkling-2-Mini-UD-Q4_K_XL.gguf 32768 4 "--chat-template-kwargs {\"reasoning_effort\":\"none\"} -ub 512 --n-cpu-moe $moe"; then
    r=$(curl -s -m 300 http://127.0.0.1:8084/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" -d '{"model":"x","temperature":0,"max_tokens":800,
      "tools":[{"type":"function","function":{"name":"get_weather","description":"Current weather for a city","parameters":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}}],
      "messages":[{"role":"user","content":"What is the weather in Lier right now?"}]}' \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; t=m.get("tool_calls") or []; print(len(t), t[0]["function"]["name"] if t else "", (t[0]["function"]["arguments"] if t else repr((m.get("content") or "")[:60])))' 2>&1)
    log "CHECK smoke inkudq4b: $r"
    log "bfcl-fc inkudq4b (UD-Q4_K_XL, own template, reasoning_effort none, 32K x 4, ub 512, n-cpu-moe $moe)"
    ./bfcl_fc.sh inkudq4b http://127.0.0.1:8084 >> results/pipeline.log 2>&1; ok=1; break
  fi
done
[ $ok = 0 ] && log "FAILED bfcl inkudq4b (see results/p2-srv-inkudq4b.srvlog)"
docker rm -f p2-srv >/dev/null 2>&1
# 3. gpt-oss-20b high in vLLM: wait for the HF download on Fedora (sizes of the three shards)
G=models/fedora-ra/gpt-oss-20b-hf
until [ "$(stat -c %s $G/model-00000-of-00002.safetensors 2>/dev/null)" = 4792272488 ] && [ "$(stat -c %s $G/model-00001-of-00002.safetensors 2>/dev/null)" = 4798702184 ] \
   && [ "$(stat -c %s $G/model-00002-of-00002.safetensors 2>/dev/null)" = 4170342232 ] && [ -f $G/tokenizer_config.json ]; do sleep 120; done; sleep 30
ok=0
for mem in 0.92 0.95; do
  docker rm -f p2-srv >/dev/null 2>&1
  docker run -d --name p2-srv --gpus '"device=1"' --network host --ipc host -v $PWD/models:/models:ro -e VLLM_API_KEY="$(K)" vllm/vllm-openai:v0.35.0 \
    --model /$G --served-model-name gptossh --max-model-len 32768 --max-num-seqs 4 --gpu-memory-utilization $mem --host 127.0.0.1 --port 8084 > /dev/null
  wait_up gptossh-vllm && { ok=1; break; }
done
if [ $ok = 0 ]; then log "FAILED gptoss-high vLLM: server did not start on the PRO 2000 (see results/p2-srv-gptossh-vllm.srvlog)"; docker rm -f p2-srv >/dev/null 2>&1; log "pro2000 1216 end"; exit 1; fi
KEY_FILE_UP=$KEY_FILE python3 inject_high_proxy.py 8095 http://127.0.0.1:8084 > results/inject_high_proxy.log 2>&1 & PX=$!; sleep 2
r=$(curl -s -m 900 http://127.0.0.1:8095/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" \
    -d '{"model":"gptossh","max_tokens":8000,"temperature":0,"messages":[{"role":"user","content":"A train leaves at 9:40 and travels 375 km at 85 km/h, then 2 h at 60 km/h. When does it arrive?"}]}' \
    | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; print(len(m.get("reasoning_content") or m.get("reasoning") or ""), repr((m.get("content") or "")[:40]))' 2>&1)
case "$r" in 0\ *|*Error*|*Traceback*) log "FAILED gptoss-high vLLM check ($r)" ;;
  *) log "CHECK gptossh vLLM ok: reasoning high, $r"; log "lm-eval gptossh-vllm"
     PORT=8095 MODEL=gptossh TOK=/models/gptoss-tok GEN=max_gen_toks=16384 ./qe_run.sh gptossh-vllm gsm8k ifeval mgsm_ru mmlu_pro > results/qe-gptossh-vllm.log 2>&1 ;;
esac
kill $PX; docker rm -f p2-srv >/dev/null 2>&1
log "pro2000 1216 end"
