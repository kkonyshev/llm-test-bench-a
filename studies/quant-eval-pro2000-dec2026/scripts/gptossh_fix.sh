#!/bin/bash
# gpt-oss-20b reasoning high, lm-eval again on the RTX PRO 2000 (16.12, user: "fix llama.cpp instead of vLLM").
# Cause of the empty answers found: llama.cpp applies lm-eval's stop words to the reasoning too; stop_proxy.py moves them to the answer.
# Same settings as the 5070 Ti run: 4 x 32K, t 1.0, top_p 1.0, answer limit 16384.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
docker rm -f gptossh2 >/dev/null 2>&1
docker run -d --name gptossh2 --gpus '"device=1"' --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
  --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 -m $R/gpt-oss-20b/gpt-oss-20b-MXFP4.gguf --alias gptossh \
  -ngl 999 -c 131072 -np 4 -fa on --jinja --reasoning-format auto --chat-template-kwargs '{"reasoning_effort":"high"}' \
  --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
for i in $(seq 1 60); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && break; sleep 5; done
KEY_FILE_UP=$KEY_FILE python3 stop_proxy.py 8097 http://127.0.0.1:8084 > results/stop_proxy.log 2>&1 & PX=$!; sleep 2
log "lm-eval gptossh-fix (llama.cpp, reasoning high, stop words applied to the answer only, PRO 2000 4 x 32K)"
PORT=8097 MODEL=gptossh TOK=/models/gptoss-tok GEN=max_gen_toks=16384,temperature=1.0,top_p=1.0,do_sample=true ./qe_run_genlast.sh gptossh-fix mgsm_ru gsm8k ifeval mmlu_pro > results/qe-gptossh-fix.log 2>&1
kill $PX; docker rm -f gptossh2 >/dev/null 2>&1
log "gptossh-fix end"
