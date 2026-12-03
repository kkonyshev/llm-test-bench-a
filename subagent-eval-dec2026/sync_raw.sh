#!/bin/sh
# Copy the per-task results (results json + chat history only) of the Aider runs into the repo's results/raw on Fedora.
RAW=/data/remote-agent/local-llm-bench/subagent-eval-dec2026/results/raw
ssh -o BatchMode=yes fedora-remote-agent "cd /data/remote-agent/aider-bench/aider/tmp.benchmarks && for r in qwen-gptq qwen-gptq-card qwen-iq3 qwen-iq3-card qwen36 qwen36-card inkling inkling-card; do d=\$(ls -d *--polyglot-90-\$r 2>/dev/null | tail -1); [ -n \"\$d\" ] && find \"\$d\" \( -name .aider.results.json -o -name .aider.chat.history.md \) -print; done | tar cf - -T - 2>/dev/null | (cd $RAW && tar xf -)"
ssh -o BatchMode=yes p620 'cd ~/bench/aider-bench/aider/tmp.benchmarks && for r in gigachat gigachat-t1.0-p0.95 deepseek-t1.0-p0.95 deepseek-t1.0-p0.95-256k; do d=$(ls -d *--polyglot-90-$r 2>/dev/null | tail -1); [ -n "$d" ] && find "$d" \( -name .aider.results.json -o -name .aider.chat.history.md \) -print; done | tar cf - -T - 2>/dev/null' | ssh -o BatchMode=yes fedora-remote-agent "cd $RAW && tar xf -"
ssh -o BatchMode=yes fedora-remote-agent "cd /data/remote-agent/local-llm-bench/subagent-eval-dec2026 && python3 results/compare_tasks.py results/raw results/tasks-matrix"
