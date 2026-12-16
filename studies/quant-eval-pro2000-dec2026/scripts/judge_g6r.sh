#!/bin/bash
# Judge group 6 (user started DeepSeek 16.12): Qwen3.8-27B (q27iq4), same method as g5 (JSON cut like Open WebUI),
# anchors q4 (common to every group) and gemqat (g5), so the scores can be put on the g5 scale.
cd /data/apps/quant-eval; export KEY_FILE=/data/apps/bin/api-key
log() { echo "$(date "+%F %T") $*" >> /data/apps/quant-eval/results/pipeline.log; }
for i in $(seq 1 120); do curl -s -m 5 -H "Authorization: Bearer $(head -1 $KEY_FILE)" http://127.0.0.1:8080/v1/models | grep -qi deepseek && break; sleep 30; done
curl -s -m 5 -H "Authorization: Bearer $(head -1 $KEY_FILE)" http://127.0.0.1:8080/v1/models | grep -qi deepseek || { log "FAILED judge g6: DeepSeek not up on :8080 after 1 h"; exit 1; }
log "judge g6 resume (JSON cut like Open WebUI): q4,gemqat,q27iq4"
JUDGE_OUT=owui-judge-g6.jsonl timeout 43200 python3 owui_tasks_judge3.py judge http://127.0.0.1:8080 private/owui_chats.json private q4,gemqat,q27iq4 --n 120 > results/judge-g6r.log 2>&1
log "judge g6 done: $(wc -l < private/owui-judge-g6.jsonl) rows, $(grep -c "\"scores\": null" private/owui-judge-g6.jsonl) unparsed"
log "judge g6 end"
