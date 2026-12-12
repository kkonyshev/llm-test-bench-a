#!/bin/sh
# Overnight chain on Fedora: wait for the running qwen-gptq (temperature 0) run, then install the sampling-aware
# runner and run qwen-gptq again with the model card sampling (same model: no switch needed).
cd "$(dirname "$(readlink -f "$0")")"
while pgrep -f "[r]un_polyglot.sh" >/dev/null; do sleep 60; done
mv aider/run_polyglot.sh.new aider/run_polyglot.sh && chmod +x aider/run_polyglot.sh
mv aider/profiles.txt.new aider/profiles.txt
echo "$(date "+%F %T") chain: starting qwen-gptq card"
SAMPLING=card ./aider/run_polyglot.sh qwen-gptq > logs/aider-polyglot-90-qwen-gptq-card.log 2>&1
