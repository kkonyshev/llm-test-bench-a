#!/bin/bash
# gpt-oss-20b reasoning high, second attempt for gsm8k / ifeval / mmlu_pro (16.12). In the first run (gptossh_fix.sh) llama-server
# stopped by itself after 2 h 10 min (gsm8k 883/1319), no OOM or Xid in the kernel log; its log was lost with the container.
# Cause: the Fedora sshfs mount went away (Fedora asleep/hung 08:47-09:07) and the mmapped model file gave I/O errors.
# Now: --load-mode none (model read once into RAM), the server log is kept, the container restarts on failure, and lm-eval keeps a request cache (rerun resumes).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key; R=/models/fedora-ra
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
docker rm -f gptossh2 >/dev/null 2>&1
docker run -d --name gptossh2 --restart on-failure:5 --gpus '"device=1"' --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
  --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 -m $R/gpt-oss-20b/gpt-oss-20b-MXFP4.gguf --alias gptossh \
  -ngl 999 --load-mode none -c 131072 -np 4 -fa on --jinja --reasoning-format auto --chat-template-kwargs '{"reasoning_effort":"high"}' \
  --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
docker logs -f gptossh2 > results/gptossh2-server.log 2>&1 & LG=$!
for i in $(seq 1 60); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && break; sleep 5; done
KEY_FILE_UP=$KEY_FILE python3 stop_proxy.py 8097 http://127.0.0.1:8084 > results/stop_proxy.log 2>&1 & PX=$!; sleep 2
log "lm-eval gptossh-fix part 2 (gsm8k ifeval mmlu_pro; server restarts on failure, request cache)"
for s in gsm8k ifeval mmlu_pro; do
  for try in 1 2 3; do
    CACHE=cache/gptossh-fix PORT=8097 MODEL=gptossh TOK=/models/gptoss-tok GEN=max_gen_toks=16384,temperature=1.0,top_p=1.0,do_sample=true \
      ./qe_run_genlast.sh gptossh-fix $s >> results/qe-gptossh-fix.log 2>&1
    ls results/lm-eval/gptossh-fix/$s/*/results_*.json >/dev/null 2>&1 && break
    log "gptossh-fix $s: no results (try $try), restarts=$(docker inspect -f '{{.RestartCount}}' gptossh2 2>/dev/null)"
    for i in $(seq 1 60); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:8084/health)" = 200 ] && break; sleep 5; done
  done
done
log "gptossh-fix2 restarts=$(docker inspect -f '{{.RestartCount}}' gptossh2 2>/dev/null)"
kill $PX $LG; docker rm -f gptossh2 >/dev/null 2>&1
log "gptossh-fix2 end"
