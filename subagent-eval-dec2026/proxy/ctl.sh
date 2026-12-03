#!/bin/sh
# Start / stop / status of the logging proxy (pid in proxy/proxy.pid). Settings via env:
#   TIMEOUT (upstream seconds, 3600), LISTEN (127.0.0.1:8090), UPSTREAM (http://127.0.0.1:8081), KEY_FILE (/data/remote-agent/bench/key), LOG (logs/requests.jsonl)
# Run tag for the next requests: ./ctl.sh tag NAME
cd "$(dirname "$(readlink -f "$0")")" || exit 1
PID=proxy.pid
LISTEN=${LISTEN:-127.0.0.1:8090}
UPSTREAM=${UPSTREAM:-http://127.0.0.1:8081}
KEY_FILE=${KEY_FILE:-/data/remote-agent/bench/key}
LOG=${LOG:-../logs/requests.jsonl}
running() { [ -s $PID ] && kill -0 "$(cat $PID)" 2>/dev/null; }
case "$1" in
    start)  running && { echo "already running (pid $(cat $PID))"; exit 0; }
            nohup python3 strata_log_proxy.py --listen "$LISTEN" --upstream "$UPSTREAM" --key-file "$KEY_FILE" --log "$LOG" --timeout "${TIMEOUT:-3600}" \
                > ../logs/proxy.out 2>&1 &
            echo $! > $PID; sleep 1; cat ../logs/proxy.out ;;
    stop)   running && kill "$(cat $PID)"; rm -f $PID; echo stopped ;;
    status) running && echo "running (pid $(cat $PID)), tag: $(cat run_tag 2>/dev/null)" || echo "not running" ;;
    tag)    echo "${2:?usage: ctl.sh tag NAME}" > run_tag; echo "tag: $2" ;;
    *)      echo "usage: $0 start|stop|status|tag NAME" >&2; exit 2 ;;
esac
