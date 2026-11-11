#!/bin/bash
# Root is overridable (SYNCFLOW_SANDBOX_ROOT); the default mirrors the
# original build layout.
SBX_ROOT=${SYNCFLOW_SANDBOX_ROOT:-/tmp/my-project}
# v1.17.0 REST contract verification: the exact fields the new UI will
# drive, executed against the REAL v2.1.7 host build of the pinned engine.
#
# Areas under contract:
#   1. Folder watcher block: field names in v2 (pre-v2: fsWatcherDelayS)
#   2. Folder minDiskFree shape (value+unit? bare float?)
#   3. Folder maxConflicts + pull order field name
#   4. Device maxSendKbps / maxRecvKbps (bandwidth caps, 0=unlimited)
#   5. Round-trip PATCH to prove writability of each
#
# Transcript: ${SBX_ROOT}/logs/verify-v1170-config.log
set -u
B=${SBX_ROOT}/upstream/syncthing/syncthing
HOME_A=${SBX_ROOT}/engine-lab/v1170-config-home
EP_A=http://127.0.0.1:8398
OUT=${SBX_ROOT}/logs/verify-v1170-config.log
: > "$OUT"

log() { echo "$@" | tee -a "$OUT"; }

rm -rf "$HOME_A"
mkdir -p ${SBX_ROOT}/logs
"$B" generate --home="$HOME_A" >/dev/null 2>&1
sed -i 's|127.0.0.1:8384|127.0.0.1:8398|g; s|<globalAnnounceEnabled>true</globalAnnounceEnabled>|<globalAnnounceEnabled>false</globalAnnounceEnabled>|g; s|<localAnnounceEnabled>true</localAnnounceEnabled>|<localAnnounceEnabled>false</localAnnounceEnabled>|g; s|<relaysEnabled>true</relaysEnabled>|<relaysEnabled>false</relaysEnabled>|g; s|<natEnabled>true</natEnabled>|<natEnabled>false</natEnabled>|g' "$HOME_A/config.xml"

"$B" serve --home="$HOME_A" --no-browser >> "$SBX_ROOT/logs/v1170-config-engine.log" 2>&1 &
PID_A=$!
trap "kill $PID_A 2>/dev/null" EXIT
for i in $(seq 1 30); do
  curl -s -o /dev/null "$EP_A/rest/noauth/health" && break
  sleep 1
done

KEY_A=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$HOME_A/config.xml")
A() { curl -s -H "X-API-Key: $KEY_A" "$@"; }

log "=== engine: $("$B" --version 2>/dev/null | head -1) ==="

# --- 0. fresh generate has zero folders: create one, then inspect ----------
# NOTE (live-verified): PUT /rest/config/folders REPLACES the whole list —
# the body must be an ARRAY, not a single object (object -> 400 unmarshal).
mkdir -p /tmp/v1170-contract-data
code=$(A -X PUT -H "Content-Type: application/json" \
  -d '[{"id":"contract","label":"contract","path":"/tmp/v1170-contract-data","type":"sendreceive"}]' \
  "$EP_A/rest/config/folders" -o /dev/null -w '%{http_code}')
log "PUT folder (array body) -> HTTP $code"

log "--- folder[0] interesting keys ---"
A "$EP_A/rest/config/folders" | python3 -c '
import json,sys
folders = json.load(sys.stdin)
f = folders[0] if folders else {}
for k in ["id","fsWatcherEnabled","fsWatcherDelayS","watcher","minDiskFree","maxConflicts","order","pullOrder"]:
    if k in f: print(" ", k, "=", json.dumps(f[k]))
    else: print(" ", k, "= <absent>")
' | tee -a "$OUT"

CFG=$(A "$EP_A/rest/config")
echo "$CFG" > ${SBX_ROOT}/logs/v1170-config-snapshot.json

log "--- device[0] bandwidth keys ---"
echo "$CFG" | python3 -c '
import json,sys
c = json.load(sys.stdin)
d = c["devices"][0] if c["devices"] else {}
for k in ["deviceID","maxSendKbps","maxRecvKbps"]:
    print(" ", k, "=", json.dumps(d.get(k, "<absent>")))
' | tee -a "$OUT"

log "--- round-trip PATCH ---"
FID=$(echo "$CFG" | python3 -c 'import json,sys; print(json.load(sys.stdin)["folders"][0]["id"])')
DID=$(echo "$CFG" | python3 -c 'import json,sys; print(json.load(sys.stdin)["devices"][0]["deviceID"])')

# flat float seconds, fractional accepted (live-verified; pre-v2 name kept)
code=$(A -X PATCH -H "Content-Type: application/json" -d '{"fsWatcherDelayS":7.5}' "$EP_A/rest/config/folders/$FID" -o /dev/null -w '%{http_code}')
log "PATCH folder fsWatcherDelayS=7.5 -> HTTP $code"
code=$(A -X PATCH -H "Content-Type: application/json" -d '{"minDiskFree":{"value":5,"unit":"%"}}' "$EP_A/rest/config/folders/$FID" -o /dev/null -w '%{http_code}')
log "PATCH folder minDiskFree={5,%} -> HTTP $code"
code=$(A -X PATCH -H "Content-Type: application/json" -d '{"maxConflicts":3}' "$EP_A/rest/config/folders/$FID" -o /dev/null -w '%{http_code}')
log "PATCH folder maxConflicts=3 -> HTTP $code"
code=$(A -X PATCH -H "Content-Type: application/json" -d '{"maxRecvKbps":2048,"maxSendKbps":1024}' "$EP_A/rest/config/devices/$DID" -o /dev/null -w '%{http_code}')
log "PATCH device maxRecvKbps=2048 maxSendKbps=1024 -> HTTP $code"

A "$EP_A/rest/config" | python3 -c '
import json,sys
c = json.load(sys.stdin)
f = c["folders"][0]; d = c["devices"][0]
print("after: fsWatcherDelayS =", f.get("fsWatcherDelayS"), "| minDiskFree =", json.dumps(f.get("minDiskFree")), "| maxConflicts =", f.get("maxConflicts"))
print("after: maxRecvKbps =", d.get("maxRecvKbps"), "| maxSendKbps =", d.get("maxSendKbps"))
' | tee -a "$OUT"

# restore defaults to keep the lab clean
A -X PATCH -H "Content-Type: application/json" -d '{"fsWatcherDelayS":10}' "$EP_A/rest/config/folders/$FID" -o /dev/null
A -X PATCH -H "Content-Type: application/json" -d '{"minDiskFree":{"value":1,"unit":"%"}}' "$EP_A/rest/config/folders/$FID" -o /dev/null
A -X PATCH -H "Content-Type: application/json" -d '{"maxConflicts":10}' "$EP_A/rest/config/folders/$FID" -o /dev/null
A -X PATCH -H "Content-Type: application/json" -d '{"maxRecvKbps":0,"maxSendKbps":0}' "$EP_A/rest/config/devices/$DID" -o /dev/null
log "=== restored defaults, done ==="
