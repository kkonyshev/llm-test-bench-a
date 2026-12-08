#!/bin/sh
# Quant-eval progress: pipeline steps, the running lm-eval progress bar, server, GPU temperatures.  Live: watch -n 60 ./status.sh
cd /data/apps/quant-eval
echo "== pipeline"; tail -8 results/pipeline.log
for f in results/qe-*.log; do echo "== $f"; tail -3 $f; done
cur=$(ls -t results/lm-eval/*/*.log 2>/dev/null | head -1)
[ -n "$cur" ] && echo "== now: $cur" && tail -c 400 "$cur" | tr "\r" "\n" | grep -E "it/s|s/it" | tail -1
echo "== server: $(./serve.sh status)"
nvidia-smi --query-gpu=index,name,temperature.gpu,power.draw,utilization.gpu,memory.used --format=csv,noheader
sensors 2>/dev/null | grep -E "^Tctl" ; tail -1 ~/bench/subagent-eval-dec2026/logs/thermal_events.log | cut -c1-100
