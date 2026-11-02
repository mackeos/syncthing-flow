#!/bin/bash
# M3 experiment: observe ListenAddressesChanged events from the REAL pinned
# engine v2.1.6 (host build) with the default generated config, and record
# which listener URI churns. Read-only observation; nothing is fabricated.
set -u
export PATH=/home/z/my-project/toolchain/go/bin:$PATH
BIN=/home/z/my-project/upstream/syncthing-host-binary
HOME_DIR=/home/z/my-project/engine-lab/home
LOG=/home/z/my-project/logs/engine-lab.log
OUT=/home/z/my-project/logs/listen-events.jsonl

mkdir -p "$HOME_DIR"
if [ ! -f "$HOME_DIR/config.xml" ]; then
  "$BIN" generate --home="$HOME_DIR" >> "$LOG" 2>&1
  echo "generated config rc=$?" >> "$LOG"
  sleep 1
fi

# Start engine (serve) in background of THIS script session
"$BIN" serve --home="$HOME_DIR" --no-browser >> "$LOG" 2>&1 &
ENG_PID=$!
echo "engine pid=$ENG_PID" | tee -a "$LOG"

# Wait for config to exist, then read the API key
for i in $(seq 1 15); do [ -f "$HOME_DIR/config.xml" ] && break; sleep 1; done
API_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$HOME_DIR/config.xml" | head -1)
echo "api key read: $([ -n "$API_KEY" ] && echo yes || echo no)" | tee -a "$LOG"
UP=0
for i in $(seq 1 60); do
  sleep 1
  code=$(curl -s -o /dev/null -w "%{http_code}" -H "X-API-Key: $API_KEY" http://127.0.0.1:8384/rest/noauth/health || true)
  if [ "$code" = "200" ]; then UP=1; echo "REST up after ${i}s" | tee -a "$LOG"; break; fi
done
if [ "$UP" != "1" ]; then echo "REST never came up" | tee -a "$LOG"; kill $ENG_PID 2>/dev/null; exit 1; fi

# Stream events for 150 seconds, filtering ListenAddressesChanged
SINCE=0
: > "$OUT"
END=$((SECONDS+150))
CYCLES=0
while [ $SECONDS -lt $END ]; do
  CYCLES=$((CYCLES+1))
  # long-poll 3s per request
  RESP=$(curl -s --max-time 5 -H "X-API-Key: $API_KEY" "http://127.0.0.1:8384/rest/events?since=$SINCE&timeout=3" || true)
  if [ -n "$RESP" ] && [ "$RESP" != "null" ]; then
    echo "$RESP" | python3 -c "
import json,sys
try:
  evs=json.load(sys.stdin)
except Exception:
  sys.exit(0)
for e in evs:
  if e.get('type')=='ListenAddressesChanged':
    print(json.dumps(e), flush=True)
" >> "$OUT"
    LAST=$(echo "$RESP" | python3 -c "
import json,sys
try:
  evs=json.load(sys.stdin)
  print(evs[-1]['id'] if evs else 0)
except Exception:
  print(0)
" 2>/dev/null)
    if [ -n "$LAST" ] && [ "$LAST" != "0" ]; then SINCE=$LAST; fi
  fi
done
echo "cycles=$CYCLES" >> "$LOG"
echo "total ListenAddressesChanged: $(wc -l < "$OUT")" | tee -a "$LOG"
kill $ENG_PID 2>/dev/null
wait $ENG_PID 2>/dev/null
echo "engine stopped" | tee -a "$LOG"
