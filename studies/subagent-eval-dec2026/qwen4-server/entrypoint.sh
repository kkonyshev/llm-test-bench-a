#!/bin/sh
# Build the llama-server command line for Qwen4-35B-A3B from environment variables (see .env.example).
# The API key is read from a mounted file (API_KEY_FILE), never from the environment, and never printed.
set -eu

: "${MODEL_FILE:?MODEL_FILE must be set (first GGUF shard inside MODEL_DIR)}"

MODEL_DIR="${MODEL_DIR:-/models}"
MODEL="${MODEL_DIR%/}/${MODEL_FILE}"
[ -f "$MODEL" ] || { echo "ERROR: model not found at $MODEL (check MODEL_DIR / MODEL_FILE in .env)" >&2; exit 1; }

# --- normalise -------------------------------------------------------------
HOST=${HOST:-0.0.0.0}
PORT=${PORT:-8080}
MODEL_ALIAS=${MODEL_ALIAS:-qwen4-35b-a3b}
NGL=${NGL:-99}
N_CPU_MOE=${N_CPU_MOE:-0}                 # experts of the first N layers on the CPU (0: all on the GPU)
FLASH_ATTN=${FLASH_ATTN:-on}
NP=${NP:-1}
CTX=${CTX:-131072}
KV_CACHE_TYPE=${KV_CACHE_TYPE:-q8_0}
MTP_FILE=${MTP_FILE:-}                    # MTP sidecar GGUF inside MODEL_DIR (empty: no speculative decoding)
MTP_ARGS=${MTP_ARGS:-}                    # how this llama.cpp build takes the sidecar (set in .env after `make flags`)
REASONING_FORMAT=${REASONING_FORMAT:-deepseek}
# server-side default sampling = Qwen4 card, thinking mode (a request's own values win)
TEMP=${TEMP:-1.0}
TOP_P=${TOP_P:-0.95}
TOP_K=${TOP_K:-20}
MIN_P=${MIN_P:-0.0}
PRESENCE_PENALTY=${PRESENCE_PENALTY:-0.0}
WEBUI=${WEBUI:-off}
API_KEY_FILE=${API_KEY_FILE:-/run/secrets/api-key}
EXTRA_ARGS=${EXTRA_ARGS:-}

CTX_TOTAL=${CTX_TOTAL:-$(( CTX * NP ))}  # -c is the TOTAL KV pool shared by all slots

# --- assemble --------------------------------------------------------------
ARGS="-m $MODEL --alias $MODEL_ALIAS --host $HOST --port $PORT"
ARGS="$ARGS -ngl $NGL -fa $FLASH_ATTN -c $CTX_TOTAL -np $NP"
ARGS="$ARGS --jinja --reasoning-format $REASONING_FORMAT"
ARGS="$ARGS --temp $TEMP --top-p $TOP_P --top-k $TOP_K --min-p $MIN_P --presence-penalty $PRESENCE_PENALTY"
[ "$N_CPU_MOE" != 0 ] && ARGS="$ARGS --n-cpu-moe $N_CPU_MOE"
case "$KV_CACHE_TYPE" in f16|off|none) ;; *) ARGS="$ARGS -ctk $KV_CACHE_TYPE -ctv $KV_CACHE_TYPE" ;; esac
if [ -n "$MTP_FILE" ] && [ -n "$MTP_ARGS" ]; then
    [ -f "${MODEL_DIR%/}/$MTP_FILE" ] || { echo "ERROR: MTP sidecar not found: $MTP_FILE" >&2; exit 1; }
    ARGS="$ARGS $(echo "$MTP_ARGS" | sed "s#{MTP}#${MODEL_DIR%/}/$MTP_FILE#g")"
fi
[ "$WEBUI" = on ] || ARGS="$ARGS --no-webui"
[ -n "$EXTRA_ARGS" ] && ARGS="$ARGS $EXTRA_ARGS"

if [ -s "$API_KEY_FILE" ]; then
    echo "=== llama-server: $ARGS --api-key-file <$API_KEY_FILE>"
    ARGS="$ARGS --api-key-file $API_KEY_FILE"
else
    echo "=== llama-server: $ARGS (WARNING: no API key file at $API_KEY_FILE, server is open)"
fi
# shellcheck disable=SC2086
exec /opt/llama/llama-server $ARGS
