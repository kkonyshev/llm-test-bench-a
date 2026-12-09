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
  stop) stop ;;
  status) docker ps --filter name=quant-eval --format "{{.Names}} {{.Image}} {{.Status}}" ;;
  *) echo "usage: $0 q8|q4|nvfp4|stop|status"; exit 2 ;;
esac
