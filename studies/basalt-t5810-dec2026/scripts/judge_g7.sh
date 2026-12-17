#!/bin/bash
# Judge group 7 (user OK 16.12, DeepSeek idle): Qwen4 NVFP4 on basalt (qbasalt) against Qwen4 Q4_K_M in llama.cpp (qwen4),
# same method as g5/g6 (JSON cut like Open WebUI); anchor q4 (common to every group). Resumes on connection errors (judge3).
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
curl -s -m 5 -H "Authorization: Bearer $(head -1 $KEY_FILE)" http://127.0.0.1:8080/v1/models | grep -qi deepseek || { log "FAILED judge g7: DeepSeek not up on :8080"; exit 1; }
log "judge g7 (JSON cut like Open WebUI): q4,qwen4,qbasalt"
JUDGE_OUT=owui-judge-g7.jsonl timeout 43200 python3 owui_tasks_judge3.py judge http://127.0.0.1:8080 private/owui_chats.json private q4,qwen4,qbasalt --n 120 > results/judge-g7.log 2>&1
log "judge g7 done: $(wc -l < private/owui-judge-g7.jsonl) rows, $(grep -c "\"scores\": null" private/owui-judge-g7.jsonl) unparsed"
log "judge g7 end"
