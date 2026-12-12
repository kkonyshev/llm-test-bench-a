#!/bin/bash
# Serve one Qwen3.5-9B variant on the RTX PRO 2000 only (GPU 1, PCI 42:00.0), port 8084, thinking off by default.
# Usage: serve.sh q8|q4|nvfp4|w4a16|stop|status        (one variant at a time; the 5090 / DeepSeek is never touched)
set -e
D=/data/apps/quant-eval; KEYF=/data/apps/bin/api-key; NAME=quant-eval-server; PORT=8084; CTX=163840; SLOTS=4
stop() { docker rm -f $NAME >/dev/null 2>&1 || true; }
case "$1" in
  q8|q4)
    F=Qwen3.5-9B-Q8_0.gguf; [ "$1" = q4 ] && F=Qwen3.5-9B-Q4_K_M.gguf
    stop
    docker run -d --name $NAME --gpus "\"device=1\"" --network host \
      -v $D/models:/models:ro -v $KEYF:/run/key:ro --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 \
      -m /models/qwen35-9b-gguf/$F --alias qwen35-9b-$1 -ngl 999 -c $CTX -np $SLOTS -fa on --jinja \
      --chat-template-kwargs "{\"enable_thinking\":false}" --host 0.0.0.0 --port $PORT --api-key-file /run/key --no-webui ;;
  nvfp4)
    stop
    docker run -d --name $NAME --gpus "\"device=1\"" --network host --ipc host \
      -v $D/models:/models:ro -e VLLM_API_KEY="$(head -1 $KEYF)" vllm/vllm-openai:v0.34.0 \
      --model /models/qwen35-9b-nvfp4 --served-model-name qwen35-9b-nvfp4 /models/qwen35-9b-nvfp4 --max-model-len 40960 --max-num-seqs $SLOTS \
      --gpu-memory-utilization 0.90 --limit-mm-per-prompt "{\"image\":0,\"video\":0}" \
      --default-chat-template-kwargs "{\"enable_thinking\":false}" --host 0.0.0.0 --port $PORT ;;
  w4a16)   # the same NVFP4 checkpoint, weights-only (input_activations: null -> vLLM W4A16_NVFP4, FP4 Marlin GEMM)
    stop
    docker run -d --name $NAME --gpus "\"device=1\"" --network host --ipc host \
      -v $D/models:/models:ro -e VLLM_API_KEY="$(head -1 $KEYF)" vllm/vllm-openai:v0.34.0 \
      --model /models/qwen35-9b-nvfp4-w4a16 --served-model-name qwen35-9b-w4a16 /models/qwen35-9b-nvfp4 --max-model-len 40960 --max-num-seqs $SLOTS \
      --gpu-memory-utilization 0.90 --limit-mm-per-prompt "{\"image\":0,\"video\":0}" \
      --default-chat-template-kwargs "{\"enable_thinking\":false}" --host 0.0.0.0 --port $PORT ;;
  bf16)   # reference: original BF16 weights, llama.cpp like Q8/Q4, on the RTX 5090 (GPU 0) - DeepSeek must be stopped
    docker rm -f quant-eval-bf16 >/dev/null 2>&1 || true
    docker run -d --name quant-eval-bf16 --gpus "\"device=0\"" --network host \
      -v $D/models:/models:ro -v $KEYF:/run/key:ro --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 \
      -m /models/qwen35-9b-gguf/Qwen3.5-9B-BF16.gguf --alias qwen35-9b-bf16 -ngl 999 -c $CTX -np $SLOTS -fa on --jinja \
      --chat-template-kwargs "{\"enable_thinking\":false}" --host 0.0.0.0 --port 8085 --api-key-file /run/key --no-webui ;;
  stop-bf16) docker rm -f quant-eval-bf16 >/dev/null 2>&1 || true ;;
  inkorig|inkorig-think)   # Inkling-2-Mini original (NVFP4 + MXFP8, thinkingmachines) in vLLM 0.35 on the RTX 5090 (GPU 0), port 8088
    # inkorig: reasoning off by default (as the other suites); inkorig-think: the model's default reasoning (for Aider)
    docker rm -f quant-eval-inkorig >/dev/null 2>&1 || true
    DEF=""; [ "$1" = inkorig ] && DEF='--default-chat-template-kwargs {"reasoning_effort":"none"}'
    docker run -d --name quant-eval-inkorig --gpus "\"device=0\"" --network host --ipc host \
      -v $D/models:/models:ro -e VLLM_API_KEY="$(head -1 $KEYF)" vllm/vllm-openai:v0.35.0 \
      --model /models/inkling-orig --served-model-name inkling-orig --max-model-len 49152 --max-num-seqs $SLOTS \
      --gpu-memory-utilization 0.90 --limit-mm-per-prompt "{\"image\":0,\"video\":0}" --reasoning-parser inkling $DEF --host 0.0.0.0 --port 8088 ;;
  stop-inkorig) docker rm -f quant-eval-inkorig >/dev/null 2>&1 || true ;;
  inkgguf)   # Inkling-2-Mini NVFP4 GGUF (WhiskyAKM, pure NVFP4) in llama.cpp on the RTX PRO 2000 (GPU 1), port 8084
    stop
    docker run -d --name $NAME --gpus "\"device=1\"" --network host \
      -v $D/models:/models:ro -v $KEYF:/run/key:ro --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 \
      -m /models/inkling-gguf/inkling-2-mini-nvfp4.gguf --alias inkling-gguf -ngl 999 -c ${GCTX:-49152} -np ${GNP:-1} -fa on --jinja \
      --reasoning-format auto ${GTPL:+--chat-template-file $GTPL} --host 0.0.0.0 --port $PORT --api-key-file /run/key --no-webui ;;
  berry-q4|berry-q6)   # BerryLM-OS GGUF (rwb-ai) in llama.cpp built from PR #30234, RTX PRO 2000 (GPU 1), port 8084
    # BTHINK=1: the model default (thinking on, sampling from the GGUF); otherwise thinking off for the suites
    F=BerryLM-OS-Q4_K_M.gguf; [ "$1" = berry-q6 ] && F=BerryLM-OS-Q6_K.gguf
    KW='--chat-template-kwargs {"enable_thinking":false}'; [ -n "$BTHINK" ] && KW=""
    stop
    docker run -d --name $NAME --gpus "\"device=1\"" --network host \
      -v $D/models:/models:ro -v $KEYF:/run/key:ro --entrypoint /opt/llama/llama-server berrylm-llamacpp:pr30234 \
      -m /models/berrylm/$F --alias $1 -ngl 999 -c ${GCTX:-163840} -np ${GNP:-4} -fa on --jinja --no-reasoning-preserve \
      --reasoning-format auto $KW --host 0.0.0.0 --port $PORT --api-key-file /run/key --no-webui ;;
  stop) stop ;;
  status) docker ps --filter name=quant-eval --format "{{.Names}} {{.Image}} {{.Status}}" ;;
  *) echo "usage: $0 q8|q4|nvfp4|stop|status"; exit 2 ;;
esac
