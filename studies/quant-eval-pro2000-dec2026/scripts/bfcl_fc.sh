#!/bin/bash
# BFCL non-live (AST: simple, multiple, parallel, parallel_multiple, irrelevance; ~1.4K) through STANDARD OpenAI tool calling:
# the request carries `tools`, the server applies the model's own chat template and parses its tool calls (llama.cpp --jinja,
# Strata, vLLM). Same for every model, like Open WebUI and agents use it. BFCL handler: gpt-4o-2024-11-20-FC pointed at our
# server (OPENAI_BASE_URL); a local proxy injects the right API key (BFCL's .env would override it).
# Usage: [INJECT_NONE=1] bfcl_fc.sh LABEL UPSTREAM_URL [KEY_FILE]
L=$1; UP=$2; KF=${3:-/data/apps/bin/api-key}; D=/data/apps/quant-eval; OUT=/work/results/bfcl-fc/$L; mkdir -p $D/results/bfcl-fc/$L
if [ -n "$INJECT_NONE" ]; then   # Strata: reasoning off per request (reasoning_effort=none), upstream key from KF
  KEY_FILE_UP=$KF python3 $D/inject_proxy.py 8091 $UP > $D/results/bfcl-fc/$L/proxy.out 2>&1 &
else
  python3 /home/konstantin/bench/subagent-eval-dec2026/proxy/strata_log_proxy.py --listen 127.0.0.1:8091 --upstream $UP --key-file $KF \
    --log $D/results/bfcl-fc/$L/requests.jsonl --timeout 1800 > $D/results/bfcl-fc/$L/proxy.out 2>&1 &
fi
PX=$!; sleep 2
docker run --rm --name bfclfc-$L --network host -e HF_HOME=/work/hf -e OPENAI_BASE_URL=http://127.0.0.1:8091/v1 -e OPENAI_API_KEY=none \
  -v $D:/work -w /work/results/bfcl-fc/$L quant-eval-tools:1 sh -c "
    /opt/bfcl/bin/bfcl generate --model gpt-4o-2024-11-20-FC --test-category non_live --num-threads 4 --temperature 0 --result-dir $OUT/result &&
    /opt/bfcl/bin/bfcl evaluate --model gpt-4o-2024-11-20-FC --test-category non_live --result-dir $OUT/result --score-dir $OUT/score" \
  > $D/results/bfcl-fc/$L/run.log 2>&1
RC=$?; kill $PX
echo "$(date "+%F %T") bfcl-fc $L rc=$RC"
