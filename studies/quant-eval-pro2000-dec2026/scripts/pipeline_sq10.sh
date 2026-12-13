#!/bin/bash
# Inkling-2-Mini SQ-10 (Strata 0.2.26, 10.5 GB): QUALITY on the RTX 5090 (--gpu 0, :8089) and SPEED on the RTX PRO 2000
# (--gpu 1, :8087), in parallel, after the Gemma runs on both cards have ended.
# Quality: Open WebUI tasks + lm-eval with reasoning_effort=none (4 slots x 48K, like SQ-15), then Aider with reasoning
# (model card sampling, 1 slot x 48K). Checks before each phase: slots, context per slot, thinking state.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
. /data/apps/strata-q4/env.sh
export STRATA_API_KEY="$(head -1 $KEY_FILE)"
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
K() { head -1 $KEY_FILE; }
# "aider gemma end" was already logged once by the failed 09:0x attempts, so wait for a second one
until [ "$(grep -c "aider gemma end" results/pipeline.log)" -ge 2 ] && grep -q "gemma pro2000 end" results/pipeline.log; do sleep 60; done
log "inkling-sq10 start"

launch() {   # preset gpu port ctx parallel
  $S launch --stop --preset "$1" >/dev/null 2>&1
  $S launch --family inkling-2-mini --model sq-10 --gpu $2 --vision off --data-dir /data/apps/strata-q4/models \
     --context $4 --parallel $5 --tune skip --access lan --port $3 --api-key-env STRATA_API_KEY --no-tui --yes \
     --save-preset "$1" > results/strata-$3.log 2>&1
}
check() {   # port np ctx_per_slot reasoning(none|on) -> 0 ok
  for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $(K)" http://127.0.0.1:$1/health)" = 200 ] && break; sleep 10; done
  n=$(curl -s -m 10 -H "Authorization: Bearer $(K)" http://127.0.0.1:$1/props | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("total_slots"), d["default_generation_settings"]["n_ctx"])')
  [ "$n" = "$2 $3" ] || { log "CHECK sq10 :$1: slots/ctx = $n, expected $2 $3"; return 1; }
  eff=""; [ "$4" = none ] && eff=',"reasoning_effort":"none"'
  r=$(curl -s -m 900 http://127.0.0.1:$1/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" \
      -d "{\"model\":\"x\",\"max_tokens\":3000,\"temperature\":0$eff,\"messages\":[{\"role\":\"user\",\"content\":\"A train leaves at 9:40 and travels 375 km at 85 km/h, then 2 h at 60 km/h. When does it arrive?\"}]}" \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; print(len(m.get("reasoning_content") or ""), repr((m.get("content") or "")[:30]))')
  case "$4:$r" in none:0\ *|on:[1-9]*) log "CHECK sq10 :$1 ok: $n, reasoning $4, answer $r"; return 0 ;; esac
  log "CHECK sq10 :$1: reasoning expected $4, got ($r)"; return 1
}

speed_track() {
  launch "P620 inkling-sq10 pro2000" 1 8087 48k 1
  if check 8087 1 49152 none; then
    echo "== inkling-sq10 (strata) 1 x 48K | VRAM $(nvidia-smi -i 1 --query-gpu=memory.used --format=csv,noheader)" >> results/speed-pro2000.txt
    (cd ~/bench && KEY="$(K)" timeout 2400 python3 bench2.py "inkling-sq10-pro2000" http://127.0.0.1:8087 2>&1 | tail -1) >> results/speed-pro2000.txt
    timeout 2400 python3 bench_long.py http://127.0.0.1:8087 "inkling-sq10-pro2000" 8000 30000 >> results/speed-pro2000.txt
    log "inkling-sq10 speed done"
  else log "FAILED inkling-sq10 speed server"; fi
  $S launch --stop --preset "P620 inkling-sq10 pro2000" >/dev/null 2>&1
}

quality_track() {
  launch "P620 inkling-sq10 5090" 0 8089 48k 4   # Strata --context is per slot (SQ-15 preset: 49152 with 4 slots)
  if check 8089 4 49152 none; then
    log "owui inkling-sq10"; OWUI_EXTRA='{"reasoning_effort": "none"}' timeout 14400 python3 owui_tasks.py gen http://127.0.0.1:8089 inksq10 private/owui_chats.json private --n 120 > results/owui-gen-inksq10.log 2>&1
    log "lm-eval inkling-sq10"; PORT=8089 MODEL=inkling-2-mini-sq-10 TOK=/models/inkling-tok GEN=reasoning_effort=none RULER_LENS="[4096,16384]" ./qe_run.sh inksq10 > results/qe-inksq10.log 2>&1
  else log "FAILED inkling-sq10 quality server"; fi
  launch "P620 inkling-sq10 5090" 0 8089 48k 1
  if check 8089 1 49152 on; then
    log "aider inkling-sq10"
    (cd ~/bench/subagent-eval-dec2026
     grep -q "^inkling-sq10 " aider/profiles.txt || echo "inkling-sq10 inkling-2-mini-sq-10" >> aider/profiles.txt
     UPSTREAM=http://127.0.0.1:8089 KEY_FILE=$KEY_FILE TIMEOUT=10800 proxy/ctl.sh start > /dev/null
     AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=49152 SAMPLING=card RUN_SUFFIX=-5090 ./aider/run_polyglot.sh inkling-sq10 > logs/aider-polyglot-90-inkling-sq10-card-5090.log 2>&1
     proxy/ctl.sh stop > /dev/null)
    log "aider inkling-sq10 done"
  else log "FAILED inkling-sq10 aider server"; fi
  $S launch --stop --preset "P620 inkling-sq10 5090" >/dev/null 2>&1
}

speed_track & quality_track & wait
log "inkling-sq10 end"
