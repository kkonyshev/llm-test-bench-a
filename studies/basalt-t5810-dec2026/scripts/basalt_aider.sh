#!/bin/bash
# Aider-90 for Qwen4 NVFP4 on basalt (second try: the first stopped at the model-name check, basalt names the model "qwen4").
# Reasoning as the server's default (high), card sampling (server defaults 1.0 / 0.95 / 20), 48K. Usage: basalt_aider.sh UPSTREAM_URL
UP=${1:?upstream}; L=qbasalt; D=/data/apps/quant-eval
log() { echo "$(date "+%F %T") $*" >> $D/results/pipeline.log; }
s=$(curl -s -m 10 $UP/slots | python3 -c 'import json,sys; s=json.load(sys.stdin); print(len(s), s[0]["n_ctx"])')
[ "$s" = "4 49152" ] || { log "FAILED basalt aider: slots/ctx = $s, expected 4 49152"; exit 1; }
cd $D; python3 basalt_proxy.py 8099 $UP > results/basalt-proxy-think.out 2>&1 & P2=$!
cd ~/bench/subagent-eval-dec2026
sed -i "s/^$L .*/$L qwen4/" aider/profiles.txt; grep -q "^$L " aider/profiles.txt || echo "$L qwen4" >> aider/profiles.txt
python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8092 --upstream http://127.0.0.1:8099 --key-file /data/apps/bin/api-key \
  --log logs/requests.jsonl --timeout 10800 > logs/proxy-8092.out 2>&1 & PX=$!
sleep 2; log "aider $L (basalt, card sampling, reasoning default high, 48K)"
PROXY=http://127.0.0.1:8092/v1 AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=49152 SAMPLING=card RUN_SUFFIX=-basalt \
  ./aider/run_polyglot.sh $L > logs/aider-polyglot-90-$L-basalt.log 2>&1
log "aider $L done rc=$?"
kill $PX $P2
log "basalt aider end"
