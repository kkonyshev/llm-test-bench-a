#!/bin/sh
# Aider Polyglot against the model that is loaded now, through the logging proxy.
# Usage: [SAMPLING=...] run_polyglot.sh PROFILE [extra benchmark.py args, e.g. --num-tests 5 or --languages python]
#   PROFILE names the model (qwen-gptq, qwen-iq3, qwen36, gigachat ...); it must match the loaded model,
#   which the script checks against /v1/models before starting.
#   SAMPLING: "zero"  = Aider's default for unknown models: temperature 0, greedy (the first runs of 2026-12-02);
#             "card"  = send no temperature, so Strata applies the model card's settings (Qwen3.8-Flash-Next thinking: 1.0/0.95/20);
#             or explicit "temperature=1.0,top_p=0.95" (llama.cpp and the old DeepSeek Strata have no card table).
#   The run name and the proxy tag are PROFILE for "zero", PROFILE-<sampling> otherwise (e.g. qwen-gptq-card), plus RUN_SUFFIX.
#   MAX_TOKENS (reply cap, 32768) and REQ_TIMEOUT (per request, 3600 s) can be raised for long-thinking models.
# Results: $AIDER/tmp.benchmarks/<date>--<subset>-<run>/
set -e
PROFILE=${1:?usage: run_polyglot.sh PROFILE [benchmark args]}; shift
HERE=$(dirname "$(readlink -f "$0")")
AIDER=${AIDER:-/data/remote-agent/aider-bench/aider}    # P620: AIDER=$HOME/bench/aider-bench/aider
PROXY=${PROXY:-http://127.0.0.1:8090/v1}
MAX_TOKENS=${MAX_TOKENS:-32768}                 # reply cap: a looping model (GigaChat wrote 65K+ tokens) must not hold the server
EXERCISES=${EXERCISES:-polyglot-90}             # fixed subset (make_subset.py); polyglot-benchmark = all 225
SAMPLING=${SAMPLING:-zero}
case "$SAMPLING" in
    zero) RUN=$PROFILE ;;
    card) RUN=$PROFILE-card ;;
    *)    RUN=$PROFILE-$(echo "$SAMPLING" | sed 's/temperature=/t/; s/top_p=/p/; s/top_k=/k/; s/,/-/g') ;;
esac
RUN=$RUN${RUN_SUFFIX:-}                          # e.g. RUN_SUFFIX=-256k for a rerun with a bigger reply cap
REQ_TIMEOUT=${REQ_TIMEOUT:-3600}                 # seconds per request; a 256K-token reply at ~50 tok/s needs ~1.5 h
EXPECT=$(grep -E "^$PROFILE " "$HERE/profiles.txt" | awk '{print $2}')
[ -n "$EXPECT" ] || { echo "unknown profile $PROFILE (see profiles.txt)" >&2; exit 2; }
# the loaded model and its context, through the proxy (python, not curl: the P620 has no curl)
INFO=$(python3 - "$PROXY" <<'PY'
import json, sys, urllib.request
d = json.load(urllib.request.urlopen(sys.argv[1] + "/models", timeout=30))["data"][0]
meta = d.get("meta") or {}
print(d["id"], d.get("max_model_len") or meta.get("n_ctx") or 65536)
PY
)
LOADED=${INFO% *}; CTX=${INFO#* }
[ "$LOADED" = "$EXPECT" ] || { echo "loaded model is $LOADED, profile $PROFILE expects $EXPECT" >&2; exit 3; }
CTX=${CTX_OVERRIDE:-$CTX}
"$HERE/../proxy/ctl.sh" tag "aider-polyglot-$RUN"
# aider does not know these model names: give it the context size, the diff edit format and the sampling
SETTINGS="$AIDER/tmp.benchmarks/model-settings-$RUN.yml"
{
    echo "- name: openai/$PROFILE"
    echo "  edit_format: diff"
    echo "  use_repo_map: false"
    echo "  streaming: true"
    case "$SAMPLING" in
        zero) ;;
        card) echo "  use_temperature: false" ;;
        *)    T=$(echo "$SAMPLING" | tr ',' '\n' | sed -n 's/^temperature=//p'); echo "  use_temperature: ${T:-false}" ;;
    esac
    echo "  extra_params:"
    echo "    max_tokens: $MAX_TOKENS"
    echo "    timeout: $REQ_TIMEOUT"
    case "$SAMPLING" in
        zero|card) ;;
        *) for kv in $(echo "$SAMPLING" | tr ',' ' '); do
               case "$kv" in temperature=*) ;; *) echo "    ${kv%%=*}: ${kv#*=}" ;; esac
           done ;;
    esac
} > "$SETTINGS"
# metadata: aider reads .aider.model.metadata.json from its working directory (/aider in the container)
cat > "$AIDER/.aider.model.metadata.json" <<EOF
{"openai/$PROFILE": {"max_input_tokens": $CTX, "max_output_tokens": 32768, "input_cost_per_token": 0,
 "output_cost_per_token": 0, "litellm_provider": "openai", "mode": "chat"}}
EOF
echo "$(date '+%F %T') start $RUN ($LOADED, context $CTX, max reply $MAX_TOKENS, sampling $SAMPLING) $*"
cat "$SETTINGS"
docker run --rm --network host --memory=12g --memory-swap=12g \
    -v "$AIDER":/aider:z -v "$AIDER/tmp.benchmarks/.":/benchmarks:z \
    -e OPENAI_API_BASE="$PROXY" -e OPENAI_API_KEY=local -e AIDER_DOCKER=1 -e AIDER_BENCHMARK_DIR=/benchmarks \
    -e LITELLM_REQUEST_TIMEOUT=$REQ_TIMEOUT \
    aider-benchmark \
    sh -c "pip install -q -e . >/dev/null 2>&1; python3 ./benchmark/benchmark.py $EXERCISES-$RUN --new \
        --model openai/$PROFILE --edit-format diff --threads 1 --tries 2 --exercises-dir $EXERCISES \
        --read-model-settings /benchmarks/model-settings-$RUN.yml $*"
echo "$(date '+%F %T') done $RUN"
