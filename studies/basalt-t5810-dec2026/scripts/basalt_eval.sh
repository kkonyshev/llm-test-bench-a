#!/bin/bash
# Full quality suite for Qwen4-35B-A3B NVFP4 on basalt 0.8.0 (user's server: RTX PRO 2000 in a Dell Precision T5810,
# 4 x 49152, KV nvfp4, default sampling 1.0 / 0.95 / 20, reasoning high by default). Clients run on the P620 (CPU only).
# Method as for the other models: lm-eval / BFCL / Open WebUI tasks without reasoning (proxy sets reasoning_effort=none),
# greedy where the test sets it; Aider-90 with the model's default reasoning and the server's (card) sampling, 48K.
# Usage: basalt_eval.sh UPSTREAM_URL   (label qbasalt)
UP=${1:?upstream}; L=qbasalt
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
# basalt answers /health with 200 while loading ("loaded": false, "percent": N): wait for "loaded": true
for i in $(seq 1 120); do curl -s -m 5 $UP/health | grep -q '"loaded": true' && break; sleep 30; done
s=$(curl -s -m 10 $UP/slots | python3 -c 'import json,sys; s=json.load(sys.stdin); print(len(s), s[0]["n_ctx"])')
[ "$s" = "4 49152" ] || { log "FAILED basalt: slots/ctx = $s, expected 4 49152"; exit 1; }
NONE=1 python3 basalt_proxy.py 8098 $UP > results/basalt-proxy-none.out 2>&1 & P1=$!
python3 basalt_proxy.py 8099 $UP > results/basalt-proxy-think.out 2>&1 & P2=$!
sleep 2
r=$(curl -s -m 300 http://127.0.0.1:8098/v1/chat/completions -H "Content-Type: application/json" \
  -d '{"model":"x","max_tokens":50,"temperature":0,"messages":[{"role":"user","content":"What is 17*23? Answer with the number."}]}' \
  | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d["usage"].get("completion_tokens_details",{}).get("reasoning_tokens"), repr(d["choices"][0]["message"]["content"][:30]))')
log "basalt eval start ($s), no-reasoning check: $r"

log "lm-eval $L"
PORT=8098 MODEL=qwen4 TOK=/models/qwen4-tok RULER_LENS="[4096,16384]" ./qe_run.sh $L > results/qe-$L.log 2>&1
log "lm-eval $L end"

log "bfcl $L"; ./bfcl_fc.sh $L http://127.0.0.1:8098 >> results/pipeline.log 2>&1

log "owui $L"; timeout 14400 python3 owui_tasks.py gen http://127.0.0.1:8098 $L private/owui_chats.json private --n 120 > results/owui-gen-$L.log 2>&1
log "owui $L rc=$?"

(cd ~/bench/subagent-eval-dec2026 && (grep -q "^$L " aider/profiles.txt || echo "$L aider-$L" >> aider/profiles.txt)
 python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8092 --upstream http://127.0.0.1:8099 --key-file $KEY_FILE \
   --log logs/requests.jsonl --timeout 10800 > logs/proxy-8092.out 2>&1 &
 PX=$!; sleep 2; log "aider $L (card sampling, reasoning default)"
 PROXY=http://127.0.0.1:8092/v1 AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=49152 SAMPLING=card RUN_SUFFIX=-basalt \
   ./aider/run_polyglot.sh $L > logs/aider-polyglot-90-$L-basalt.log 2>&1
 log "aider $L done rc=$?"
 kill $PX)
kill $P1 $P2
log "basalt eval end"
