#!/bin/bash
# BFCL function calling, non-live categories (AST: simple, multiple, parallel, parallel_multiple, irrelevance; ~1.4K) for one served variant on :8084.
# BFCL's own .env overrides REMOTE_OPENAI_API_KEY, so requests go through a local key-injecting proxy on :8091.
# Same prompting handler for every variant (Qwen FC handler, Hermes-style <tool_call>), tokenizer from the local model dir.
L=$1; D=/data/apps/quant-eval; OUT=/work/results/bfcl/$L; mkdir -p $D/results/bfcl/$L
P=~/bench/subagent-eval-dec2026/proxy/strata_log_proxy.py
python3 $P --listen 127.0.0.1:${PXPORT:-8091} --upstream http://127.0.0.1:${PORT:-8084} --key-file /data/apps/bin/api-key \
  --log $D/results/bfcl/$L/requests.jsonl --timeout 1800 > $D/results/bfcl/$L/proxy.out 2>&1 &
PX=$!; sleep 2
docker run --rm --name qe-$L-bfcl --network host -e HF_HOME=/work/hf \
  -e REMOTE_OPENAI_BASE_URL=http://127.0.0.1:${PXPORT:-8091}/v1 -e REMOTE_OPENAI_API_KEY=none \
  -e REMOTE_OPENAI_TOKENIZER_PATH=/models/qwen35-9b-nvfp4 \
  -v $D:/work -v $D/models:/models:ro -w /work/results/bfcl/$L quant-eval-tools:1 sh -c "
    /opt/bfcl/bin/bfcl generate --model Qwen/Qwen3-8B-FC --test-category non_live --skip-server-setup \
      --local-model-path /models/qwen35-9b-nvfp4 --num-threads 4 --temperature 0 --result-dir $OUT/result &&
    /opt/bfcl/bin/bfcl evaluate --model Qwen/Qwen3-8B-FC --test-category non_live --result-dir $OUT/result --score-dir $OUT/score" \
  > $D/results/bfcl/$L/run.log 2>&1
RC=$?; kill $PX
echo "$(date "+%F %T") bfcl $L rc=$RC"
