#!/bin/sh
# Aider Polyglot against the Strata model that is loaded now, through the logging proxy.
# Usage: run_polyglot.sh PROFILE [extra benchmark.py args, e.g. --num-tests 5 or --languages python]
#   PROFILE names the run and the proxy tag (qwen-gptq, qwen-iq3, qwen36 ...); it must match the loaded model,
#   which the script checks against /v1/models before starting.
# Results: $AIDER/tmp.benchmarks/<date>--polyglot-PROFILE/ (copied to ../results/aider-PROFILE-<date>/ afterwards).
set -e
PROFILE=${1:?usage: run_polyglot.sh PROFILE [benchmark args]}; shift
HERE=$(dirname "$(readlink -f "$0")")
AIDER=${AIDER:-/data/remote-agent/aider-bench/aider}    # P620: AIDER=$HOME/bench/aider-bench/aider
PROXY=${PROXY:-http://127.0.0.1:8090/v1}
MAX_TOKENS=${MAX_TOKENS:-32768}                 # reply cap: a looping model (GigaChat wrote 65K+ tokens) must not hold the server
EXERCISES=${EXERCISES:-polyglot-90}             # fixed subset (make_subset.py); polyglot-benchmark = all 225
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
"$HERE/../proxy/ctl.sh" tag "aider-polyglot-$PROFILE"
# aider does not know these model names: give it the context size and the diff edit format
cat > "$AIDER/tmp.benchmarks/model-settings-$PROFILE.yml" <<EOF
- name: openai/$PROFILE
  edit_format: diff
  use_repo_map: false
  streaming: true
  extra_params:
    max_tokens: $MAX_TOKENS
    timeout: 3600
EOF
# metadata: aider reads .aider.model.metadata.json from its working directory (/aider in the container)
cat > "$AIDER/.aider.model.metadata.json" <<EOF
{"openai/$PROFILE": {"max_input_tokens": $CTX, "max_output_tokens": 32768, "input_cost_per_token": 0,
 "output_cost_per_token": 0, "litellm_provider": "openai", "mode": "chat"}}
EOF
echo "$(date '+%F %T') start $PROFILE ($LOADED, context $CTX, max reply $MAX_TOKENS) $*"
docker run --rm --network host --memory=12g --memory-swap=12g \
    -v "$AIDER":/aider:z -v "$AIDER/tmp.benchmarks/.":/benchmarks:z \
    -e OPENAI_API_BASE="$PROXY" -e OPENAI_API_KEY=local -e AIDER_DOCKER=1 -e AIDER_BENCHMARK_DIR=/benchmarks \
    -e LITELLM_REQUEST_TIMEOUT=3600 \
    aider-benchmark \
    sh -c "pip install -q -e . >/dev/null 2>&1; python3 ./benchmark/benchmark.py $EXERCISES-$PROFILE --new \
        --model openai/$PROFILE --edit-format diff --threads 1 --tries 2 --exercises-dir $EXERCISES \
        --read-model-settings /benchmarks/model-settings-$PROFILE.yml $*"
echo "$(date '+%F %T') done $PROFILE"
