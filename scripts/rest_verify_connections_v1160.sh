#!/bin/bash
# Root is overridable (SYNCFLOW_SANDBOX_ROOT); the default mirrors the
# original build layout.
SBX_ROOT=${SYNCFLOW_SANDBOX_ROOT:-/tmp/my-project}
# v1.16.0 REST verification: /rest/system/connections — the exact fields the
# device-card direct/relay badge and peer-version display are built on,
# executed against REAL v2.1.7 host builds of the pinned engine
# (built from ${SBX_ROOT}/upstream/syncthing source).
#
# Contract (paired A+B over loopback, direct TCP):
#   1. GET /rest/system/connections -> 200 envelope {connections:{...}, total:{...}}
#   2. A's entry for B: connected=true
#   3. A's `type` matches the engine v2 direct scheme: ^tcp-(client|server)$
#      (the relay shape "relay-server" was captured live in the m2
#      paired-session fixture; both classify ConnectionKind.direct/relay)
#   4. `address` is the loopback peer endpoint (127.0.0.1:<port>)
#   5. `clientVersion` = v2.1.7
#   6. shape stability: crypto, primary, isLocal, at, startedAt keys present
#   7. B's mirrored entry for A reports the complementary tcp type
#
# Transcript: ${SBX_ROOT}/logs/verify-connections-v1160.log
set -u
B=${SBX_ROOT}/upstream/syncthing/syncthing
HOME_A=${SBX_ROOT}/engine-lab/v1160-conn-home-a
HOME_B=${SBX_ROOT}/engine-lab/v1160-conn-home-b
EP_A=http://127.0.0.1:8396
EP_B=http://127.0.0.1:8397
DATA_A=/tmp/v1160-conn-data-a
DATA_B=/tmp/v1160-conn-data-b
OUT=${SBX_ROOT}/logs/verify-connections-v1160.log
: > "$OUT"

log() { echo "$@" | tee -a "$OUT"; }
pass() { PASS=$((PASS+1)); log "PASS $1"; }
fail() { FAIL=$((FAIL+1)); log "FAIL $1 -- $2"; }
PASS=0; FAIL=0

rm -rf "$HOME_A" "$HOME_B" "$DATA_A" "$DATA_B"
mkdir -p "$DATA_A" "$DATA_B" ${SBX_ROOT}/logs
"$B" generate --home="$HOME_A" >/dev/null 2>&1
"$B" generate --home="$HOME_B" >/dev/null 2>&1
# isolate + rewire ports: A gui 8396 / sync 23002, B gui 8397 / sync 23003
sed -i 's|127.0.0.1:8384|127.0.0.1:8396|g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23002</listenAddress>|g; s|<globalAnnounceEnabled>true</globalAnnounceEnabled>|<globalAnnounceEnabled>false</globalAnnounceEnabled>|g; s|<localAnnounceEnabled>true</localAnnounceEnabled>|<localAnnounceEnabled>false</localAnnounceEnabled>|g; s|<relaysEnabled>true</relaysEnabled>|<relaysEnabled>false</relaysEnabled>|g; s|<natEnabled>true</natEnabled>|<natEnabled>false</natEnabled>|g; s|<upnpEnabled>true</upnpEnabled>|<upnpEnabled>false</upnpEnabled>|g' "$HOME_A/config.xml"
sed -i 's|127.0.0.1:8384|127.0.0.1:8397|g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23003</listenAddress>|g; s|<globalAnnounceEnabled>true</globalAnnounceEnabled>|<globalAnnounceEnabled>false</globalAnnounceEnabled>|g; s|<localAnnounceEnabled>true</localAnnounceEnabled>|<localAnnounceEnabled>false</localAnnounceEnabled>|g; s|<relaysEnabled>true</relaysEnabled>|<relaysEnabled>false</relaysEnabled>|g; s|<natEnabled>true</natEnabled>|<natEnabled>false</natEnabled>|g; s|<upnpEnabled>true</upnpEnabled>|<upnpEnabled>false</upnpEnabled>|g' "$HOME_B/config.xml"

"$B" serve --home="$HOME_A" --no-browser >> "$SBX_ROOT/logs/v1160-conn-engine-a.log" 2>&1 &
PID_A=$!
"$B" serve --home="$HOME_B" --no-browser >> "$SBX_ROOT/logs/v1160-conn-engine-b.log" 2>&1 &
PID_B=$!
trap "kill $PID_A $PID_B 2>/dev/null" EXIT
for i in $(seq 1 30); do
  curl -s -o /dev/null "$EP_A/rest/noauth/health" && curl -s -o /dev/null "$EP_B/rest/noauth/health" && break
  sleep 1
done

KEY_A=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$HOME_A/config.xml")
KEY_B=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$HOME_B/config.xml")
ID_A=$(grep -oP '(?<=<device id=")[^"]+' "$HOME_A/config.xml" | head -1)
ID_B=$(grep -oP '(?<=<device id=")[^"]+' "$HOME_B/config.xml" | head -1)
A() { curl -s -H "X-API-Key: $KEY_A" "$@"; }
BB() { curl -s -H "X-API-Key: $KEY_B" "$@"; }
log "A=$ID_A B=$ID_B"

# --- pair + shared folder so a real TCP connection forms ---------------------
A -X POST -H 'Content-Type: application/json' -d '{"deviceID":"'"$ID_B"'","name":"B","addresses":["tcp://127.0.0.1:23003"]}' "$EP_A/rest/config/devices" >/dev/null
BB -X POST -H 'Content-Type: application/json' -d '{"deviceID":"'"$ID_A"'","name":"A","addresses":["tcp://127.0.0.1:23002"]}' "$EP_B/rest/config/devices" >/dev/null
A -X POST -H 'Content-Type: application/json' -d '{"id":"ctest","label":"conn lab","path":"'"$DATA_A"'","type":"sendreceive","paused":false,"devices":[{"deviceID":"'"$ID_A"'"},{"deviceID":"'"$ID_B"'"}]}' "$EP_A/rest/config/folders" >/dev/null
BB -X POST -H 'Content-Type: application/json' -d '{"id":"ctest","label":"conn lab","path":"'"$DATA_B"'","type":"sendreceive","paused":false,"devices":[{"deviceID":"'"$ID_A"'"},{"deviceID":"'"$ID_B"'"}]}' "$EP_B/rest/config/folders" >/dev/null
echo "hello" > "$DATA_A/doc.txt"
A -X POST "$EP_A/rest/db/scan?folder=ctest" >/dev/null
for i in $(seq 1 20); do
  st=$(A "$EP_A/rest/system/connections" | jq -r --arg id "$ID_B" '.connections[$id].connected // false')
  [ "$st" = "true" ] && break
  sleep 2
done

# --- 1. envelope -------------------------------------------------------------
code=$(curl -s -o /dev/null -w '%{http_code}' -H "X-API-Key: $KEY_A" "$EP_A/rest/system/connections")
CONN=$(A "$EP_A/rest/system/connections")
[ "$code" = "200" ] && echo "$CONN" | jq -e '.connections and .total' >/dev/null \
  && pass "1 envelope 200 {connections,total}" || fail "1 envelope" "code=$code"

# --- 2. connected ------------------------------------------------------------
c=$(echo "$CONN" | jq -r --arg id "$ID_B" '.connections[$id].connected')
[ "$c" = "true" ] && pass "2 A sees B connected" || fail "2 connected" "val=$c"

# --- 3. type scheme (direct TCP) ---------------------------------------------
t=$(echo "$CONN" | jq -r --arg id "$ID_B" '.connections[$id].type')
echo "$t" | grep -Eq '^tcp-(client|server)$' \
  && pass "3 A->B type '$t' matches tcp-(client|server)" || fail "3 type" "val=$t"
echo "$t" | grep -qi relay && fail "3b unexpected relay on direct link" "$t" \
  || pass "3b no relay marker on direct link"

# --- 4. address --------------------------------------------------------------
addr=$(echo "$CONN" | jq -r --arg id "$ID_B" '.connections[$id].address')
echo "$addr" | grep -q '127.0.0.1:23003' \
  && pass "4 address is the loopback peer ($addr)" || fail "4 address" "val=$addr"

# --- 5. clientVersion --------------------------------------------------------
cv=$(echo "$CONN" | jq -r --arg id "$ID_B" '.connections[$id].clientVersion')
[ "$cv" = "v2.1.7" ] && pass "5 clientVersion $cv" || fail "5 clientVersion" "val=$cv"

# --- 6. shape stability ------------------------------------------------------
missing=$(echo "$CONN" | jq -r --arg id "$ID_B" '.connections[$id] | ["crypto","primary","isLocal","at","startedAt"] | map(select((has(.) | not))) | join(",")')
[ -z "$missing" ] && pass "6 shape keys present (crypto,primary,isLocal,at,startedAt)" || fail "6 shape keys missing" "$missing"

# --- 7. B's mirrored entry ---------------------------------------------------
tB=$(BB "$EP_B/rest/system/connections" | jq -r --arg id "$ID_A" '.connections[$id].type')
echo "$tB" | grep -Eq '^tcp-(client|server)$' \
  && pass "7 B->A type '$tB' complementary tcp" || fail "7 B side type" "val=$tB"

log "RECORDED: A->B type=$t address=$addr clientVersion=$cv ; B->A type=$tB"
log "RESULT: PASS=$PASS FAIL=$FAIL"
[ "$FAIL" = "0" ]
