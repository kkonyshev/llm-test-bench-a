#!/bin/bash
# One model family, three variants: QUALITY on the RTX 5090 (GPU 0, :8085) and SPEED on the RTX PRO 2000 (GPU 1, :8084), in parallel.
# Usage: eval_pair.sh FAMILY   (config below per family). Variants: <tag> engine(llama|vllm) path
# Quality: token agreement vs the first (reference) variant, Open WebUI tasks, lm-eval suites (thinking off), Aider (thinking on).
# Speed: bench2.py + bench_long.py (llama.cpp) for each variant, 1 slot x 48K (all these 9B models fit).
F=$1; cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
case $F in
  ornith) V="ornq8:llama:/models/ornith-gguf/Ornith-1.5-9B-Q8_0.gguf ornq4:llama:/models/ornith-gguf/Ornith-1.5-9B-Q4_K_M.gguf ornnv:vllm:/models/ornith-nvfp4"
          TOK=/models/ornith-nvfp4; PARSER=qwen3; PROF=ornith ;;
  *) echo "unknown family"; exit 2 ;;
esac
log() { echo "$(date "+%F %T") $*" >> results/pipeline.log; }
up() { for i in $(seq 1 120); do [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" http://127.0.0.1:$1/health)" = 200 ] && return 0; sleep 10; done; return 1; }
serve() {   # gpu port name engine path think(0/1) ctx np
  docker rm -f $3 >/dev/null 2>&1
  if [ $4 = llama ]; then
    KW='--chat-template-kwargs {"enable_thinking":false}'; [ "$6" = 1 ] && KW=""
    docker run -d --name $3 --gpus "\"device=$1\"" --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
      --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 -m $5 --alias $3 -ngl 999 -c $7 -np $8 -fa on --jinja \
      --reasoning-format auto $KW --host 0.0.0.0 --port $2 --api-key-file /run/key --no-webui > /dev/null
  else
    DEF='--default-chat-template-kwargs {"enable_thinking":false}'; [ "$6" = 1 ] && DEF=""
    docker run -d --name $3 --gpus "\"device=$1\"" --network host --ipc host -v $PWD/models:/models:ro \
      -e VLLM_API_KEY="$(head -1 $KEY_FILE)" vllm/vllm-openai:v0.35.0 --model $5 --served-model-name $3 $5 \
      --max-model-len $(( $7 / $8 > 49152 ? 49152 : $7 / $8 )) --max-num-seqs $8 --gpu-memory-utilization 0.90 \
      --limit-mm-per-prompt '{"image":0,"video":0}' --reasoning-parser $PARSER $DEF --host 0.0.0.0 --port $2 > /dev/null
  fi
  sleep 15; up $2
}
speed_track() {
  for v in $V; do IFS=: read tag eng path <<< "$v"
    serve 1 8084 sp-$tag $eng $path 0 49152 1 || { log "FAILED speed $tag"; continue; }
    vram=$(nvidia-smi -i 1 --query-gpu=memory.used --format=csv,noheader)
    echo "== $tag ($eng) 1 x 48K | VRAM $vram" >> results/speed-pro2000.txt
    (cd ~/bench && KEY="$(head -1 $KEY_FILE)" timeout 1800 python3 bench2.py "$tag-pro2000" http://127.0.0.1:8084 2>&1 | tail -1) >> results/speed-pro2000.txt
    [ $eng = llama ] && timeout 1800 python3 bench_long.py http://127.0.0.1:8084 "$tag-pro2000" 8000 30000 >> results/speed-pro2000.txt
    docker rm -f sp-$tag > /dev/null
  done; log "$F speed done"
}
quality_track() {
  A=results/agreement-$F; mkdir -p $A; first=1
  for v in $V; do IFS=: read tag eng path <<< "$v"
    serve 0 8085 $tag $eng $path 0 196608 4 || { log "FAILED quality $tag"; continue; }
    if [ $first = 1 ]; then log "agreement ref $tag"; timeout 7200 python3 token_agreement.py ref http://127.0.0.1:8085 $A --n 64 --len 128 > $A/ref.log 2>&1; first=0
    else log "agreement $tag"; timeout 7200 python3 token_agreement.py cand http://127.0.0.1:8085 $A $tag > $A/$tag.log 2>&1; fi
    log "owui $tag"; timeout 10800 python3 owui_tasks.py gen http://127.0.0.1:8085 $tag private/owui_chats.json private --n 120 > results/owui-gen-$tag.log 2>&1
    log "lm-eval $tag"; PORT=8085 MODEL=$tag TOK=$TOK RULER_LENS="[4096,16384]" ./qe_run.sh $tag > results/qe-$tag.log 2>&1
    serve 0 8085 $tag $eng $path 1 49152 1 || log "FAILED think $tag"
    (cd ~/bench/subagent-eval-dec2026 && (grep -q "^$tag " aider/profiles.txt || echo "$tag $tag" >> aider/profiles.txt)
     python3 proxy/strata_log_proxy.py --listen 127.0.0.1:8092 --upstream http://127.0.0.1:8085 --key-file $KEY_FILE \
       --log logs/requests.jsonl --timeout 10800 > logs/proxy-8092.out 2>&1 &
     PX=$!; sleep 2; log "aider $tag"
     PROXY=http://127.0.0.1:8092/v1 AIDER=$HOME/bench/aider-bench/aider CTX_OVERRIDE=49152 SAMPLING=card RUN_SUFFIX=-5090 \
       ./aider/run_polyglot.sh $tag > logs/aider-polyglot-90-$tag-card-5090.log 2>&1
     kill $PX)
    docker rm -f $tag > /dev/null
  done; log "$F quality done"
}
log "$F start"
speed_track & quality_track & wait
log "$F end"
