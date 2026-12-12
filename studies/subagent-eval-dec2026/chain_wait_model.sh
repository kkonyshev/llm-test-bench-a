#!/bin/sh
# Wait until the user has switched Strata to PROFILE (its model id answers on the proxy), then run Aider Polyglot-90 on it.
# Usage: chain_wait_model.sh PROFILE [SAMPLING=card]
cd "$(dirname "$(readlink -f "$0")")"
P=$1; S=${2:-card}; EXPECT=$(grep -E "^$P " aider/profiles.txt | awk "{print \$2}")
while :; do
    id=$(python3 -c "import json,urllib.request; print(json.load(urllib.request.urlopen(\"http://127.0.0.1:8090/v1/models\",timeout=10))[\"data\"][0][\"id\"])" 2>/dev/null)
    [ "$id" = "$EXPECT" ] && break
    sleep 30
done
echo "$(date "+%F %T") chain: $EXPECT is loaded, starting $P ($S)"
SAMPLING=$S ./aider/run_polyglot.sh "$P" > "logs/aider-polyglot-90-$P-$S.log" 2>&1
