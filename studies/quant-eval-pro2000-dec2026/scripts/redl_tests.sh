#!/bin/bash
# After re-download (user OK 15.12): BFCL + concurrency on the RTX PRO 2000 (GPU 1) only; the 5090 is not touched.
#  1. Qwen3.5-9B NVFP4 W4A4 (AxionML) in vLLM 0.35: BFCL (40K x 4), then concurrency (8 seqs)
#  2. the same checkpoint as W4A16 (weights-only FP4): concurrency
#  3. Inkling-2-Mini NVFP4 GGUF (WhiskyAKM) in llama.cpp b12986: BFCL (32K x 4), then concurrency (32K x 8)
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
K() { head -1 $KEY_FILE; }
INK=models/fedora-ra/inkling-gguf/inkling-2-mini-nvfp4.gguf; INKSIZE=15085998560
smoke() {   # port model -> 0 when the model makes one proper get_weather call
  r=$(curl -s -m 300 http://127.0.0.1:$1/v1/chat/completions -H "Authorization: Bearer $(K)" -H "Content-Type: application/json" -d '{"model":"'$2'","temperature":0,"max_tokens":800,
      "tools":[{"type":"function","function":{"name":"get_weather","description":"Current weather for a city","parameters":{"type":"object","properties":{"city":{"type":"string"}},"required":["city"]}}}],
      "messages":[{"role":"user","content":"What is the weather in Lier right now?"}]}' \
      | python3 -c 'import json,sys; m=json.load(sys.stdin)["choices"][0]["message"]; t=m.get("tool_calls") or []; print(len(t), t[0]["function"]["name"] if t else "", (t[0]["function"]["arguments"] if t else repr((m.get("content") or "")[:60])))' 2>&1)
  log "CHECK smoke $2: $r"; case "$r" in 1\ get_weather*) return 0 ;; *) return 1 ;; esac
}
wait_up() {   # container port
  for i in $(seq 1 90); do
    docker ps --filter name=^$1$ --format "{{.Status}}" | grep -q Up || { docker logs $1 > results/$1.srvlog 2>&1; return 1; }
    [ "$(curl -s -m 3 -o /dev/null -w "%{http_code}" -H "Authorization: Bearer $(K)" http://127.0.0.1:$2/v1/models)" = 200 ] && return 0; sleep 10; done
  docker logs $1 > results/$1.srvlog 2>&1; return 1
}
vllm() {   # dir seqs parser
  docker rm -f redl-srv >/dev/null 2>&1
  docker run -d --name redl-srv --gpus '"device=1"' --network host --ipc host -v $PWD/models:/models:ro -e VLLM_API_KEY="$(K)" \
    vllm/vllm-openai:v0.35.0 --model /models/$1 --served-model-name q35 gpt-4o-2024-11-20 --tokenizer /models/qwen35-9b-nvfp4 \
    --max-model-len 40960 --max-num-seqs $2 --gpu-memory-utilization 0.90 --limit-mm-per-prompt '{"image":0,"video":0}' \
    --default-chat-template-kwargs '{"enable_thinking":false}' --reasoning-parser qwen3 --enable-auto-tool-choice --tool-call-parser $3 \
    --host 127.0.0.1 --port 8084 > /dev/null
  wait_up redl-srv 8084
}
log "redl tests start (Qwen3.5-9B NVFP4 W4A4/W4A16 + Inkling NVFP4 GGUF, RTX PRO 2000)"
# W4A16 view of the same checkpoint: hard links + input_activations null (vLLM then uses W4A16 NVFP4 / FP4 Marlin)
if [ ! -f models/qwen35-9b-nvfp4-w4a16/model.safetensors ]; then
  mkdir -p models/qwen35-9b-nvfp4-w4a16
  for f in models/qwen35-9b-nvfp4/*; do b=$(basename $f); case $b in config.json|config.local-stub.json) ;; *) ln -f $f models/qwen35-9b-nvfp4-w4a16/$b ;; esac; done
  python3 -c '
import json; c=json.load(open("models/qwen35-9b-nvfp4/config.json"))
for g in c["quantization_config"]["config_groups"].values(): g["input_activations"]=None
json.dump(c, open("models/qwen35-9b-nvfp4-w4a16/config.json","w"), indent=1)'
fi
# 1. Qwen3.5-9B NVFP4 W4A4: BFCL
ok=0
for p in qwen3_coder hermes; do
  if vllm qwen35-9b-nvfp4 4 $p && smoke 8084 q35; then ok=1; log "bfcl-fc q35nvfp4 (vLLM 0.35, tool parser $p, 40K x 4)"; ./bfcl_fc.sh q35nvfp4 http://127.0.0.1:8084 >> results/pipeline.log 2>&1; break; fi
done
[ $ok = 0 ] && log "FAILED bfcl q35nvfp4 (see results/redl-srv.srvlog)"
# 1b/2. concurrency W4A4 and W4A16 (8 seqs)
for v in nvfp4 nvfp4-w4a16; do
  d=qwen35-9b-nvfp4; [ $v = nvfp4-w4a16 ] && d=qwen35-9b-nvfp4-w4a16
  if vllm $d 8 qwen3_coder; then log "conc q35-$v (vLLM 0.35, 40K, 8 seqs)"
    python3 conc_bench2.py http://127.0.0.1:8084 $KEY_FILE results/conc-q35-$v.json q35 > results/conc-q35-$v.log 2>&1; log "conc q35-$v rc=$?"
  else log "FAILED conc q35-$v (server did not start)"; fi
done
docker rm -f redl-srv >/dev/null 2>&1
# 3. Inkling NVFP4 GGUF: wait for the Fedora download (read through the sshfs mount)
until [ "$(stat -c %s $INK 2>/dev/null)" = "$INKSIZE" ]; do sleep 120; done; sleep 60
lls() {   # ctx slots extra
  docker rm -f redl-srv >/dev/null 2>&1
  docker run -d --name redl-srv --gpus '"device=1"' --network host -v $PWD/models:/models:ro -v $KEY_FILE:/run/key:ro \
    --entrypoint /opt/llama/llama-server qwen4-llamacpp:b12986 -m /$INK --alias inkgguf -ngl 999 -c $1 -np $2 -fa on --jinja \
    --reasoning-format auto $3 --host 127.0.0.1 --port 8084 --api-key-file /run/key --no-webui > /dev/null
  wait_up redl-srv 8084
}
ok=0
for t in '--chat-template-kwargs {"reasoning_effort":"none"}' '--chat-template-file /models/inkling-nothink.jinja'; do
  for moe in 0 2 4; do
    x="$t"; [ $moe != 0 ] && x="$t --n-cpu-moe $moe"
    if lls 32768 4 "$x"; then
      if smoke 8084 inkgguf; then ok=1; log "bfcl-fc inkgguf (32K x 4, $x)"; ./bfcl_fc.sh inkgguf http://127.0.0.1:8084 >> results/pipeline.log 2>&1; fi
      break
    fi
  done
  [ $ok = 1 ] && break
done
[ $ok = 0 ] && log "FAILED bfcl inkgguf (see results/redl-srv.srvlog)"
for moe in 0 2 4; do
  x='--chat-template-file /models/inkling-nothink.jinja'; [ $moe != 0 ] && x="$x --n-cpu-moe $moe"
  if lls 32768 8 "$x"; then log "conc inkgguf (32K x 8, $x)"
    python3 conc_bench2.py http://127.0.0.1:8084 $KEY_FILE results/conc-inkgguf.json inkgguf > results/conc-inkgguf.log 2>&1; log "conc inkgguf rc=$?"; break; fi
done
docker rm -f redl-srv >/dev/null 2>&1
log "redl tests end"
