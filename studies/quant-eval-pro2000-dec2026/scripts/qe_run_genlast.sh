#!/bin/bash
# CACHE=dir (under quant-eval): lm-eval request cache, so a rerun after a server crash keeps finished answers.
# lm-evaluation-harness suites for one served variant (served on :8084 by serve.sh). Usage: qe_run.sh LABEL [suite ...]
# Suites: gsm8k ifeval mgsm_ru mmlu_pro ruler  (default: all, in that order). Greedy, chat template, thinking off (server side).
L=$1; shift; SUITES=${*:-gsm8k ifeval mgsm_ru mmlu_pro ruler}
D=/data/apps/quant-eval; OUT=$D/results/lm-eval/$L; mkdir -p $OUT
MA="model=${MODEL:-qwen35-9b-$L},base_url=http://127.0.0.1:${PORT:-8084}/v1/chat/completions,num_concurrent=4,max_retries=3,tokenized_requests=False,timeout=1800,tokenizer_backend=huggingface,tokenizer=${TOK:-/models/qwen35-9b-nvfp4}"
for s in $SUITES; do
  case $s in
    gsm8k)    T=gsm8k;               X="--num_fewshot 5 --fewshot_as_multiturn" ;;
    ifeval)   T=ifeval;              X="" ;;
    mgsm_ru)  T=mgsm_native_cot_ru;  X="--gen_kwargs max_gen_toks=2048" ;;   # the task has no limit: lm-eval default 256 cut 70 % of replies
    mmlu_pro) T=mmlu_pro;            X="--limit 100 --num_fewshot 5 --fewshot_as_multiturn" ;;
    ruler)    T=niah_single_1,niah_single_2,niah_single_3,niah_multikey_1,niah_multikey_2,niah_multivalue,niah_multiquery,ruler_vt,ruler_cwe,ruler_fwe,ruler_qa_squad,ruler_qa_hotpot
              X="" ;;   # 30 per length via --samples: --limit would take only the first (4K) block
  esac
  SAMP=""; [ $s = ruler ] && SAMP="$(cat $D/results/ruler_samples${RULER_LENS:+-2}.json)"
  META=""; [ $s = ruler ] && META="{\"max_seq_lengths\":${RULER_LENS:-[4096,16384,32768]},\"pretrained\":\"${TOK:-/models/qwen35-9b-nvfp4}\",\"tokenizer\":\"${TOK:-/models/qwen35-9b-nvfp4}\"}"
  if [ -n "$GEN" ]; then
    case "$X" in *--gen_kwargs*) X=$(echo "$X" | sed "s|--gen_kwargs \([^ ]*\)|--gen_kwargs \1,$GEN|") ;; *) X="$X --gen_kwargs $GEN" ;; esac
  fi
  echo "$(date "+%F %T") start $L $s"
  docker run --rm --name qe-$L-$s --network host -e OPENAI_API_KEY="$(head -1 /data/apps/bin/api-key)" -e HF_HOME=/work/hf \
    -v $D:/work -v $D/models:/models:ro quant-eval-tools:1 \
    lm_eval --model local-chat-completions --model_args "$MA" --tasks $T --apply_chat_template $X \
      --output_path /work/results/lm-eval/$L/$s --log_samples ${CACHE:+--use_cache /work/$CACHE} ${META:+--metadata "$META"} ${SAMP:+--samples "$SAMP"} > $OUT/$s.log 2>&1
  echo "$(date "+%F %T") end $L $s rc=$? $(grep -E "^\|" $OUT/$s.log | head -3 | tr -s " " | tail -1)"
done
