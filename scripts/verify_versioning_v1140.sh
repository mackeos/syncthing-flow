#!/bin/bash
# Root is overridable (SYNCFLOW_SANDBOX_ROOT); the default mirrors the
# original build layout.
SBX_ROOT=${SYNCFLOW_SANDBOX_ROOT:-/tmp/my-project}
# v1.14.0 REST verification: folder versioning — the exact contract the
# versioning UI will drive, executed against REAL v2.1.7 host builds of the
# pinned engine (built from ${SBX_ROOT}/upstream/syncthing source).
#
# Config contract (single engine A):
#   1.  POST create folder without versioning -> normalized empty versioning
#   2.  POST create folder WITH versioning inline (simple keep) -> round-trip
#   3.  PATCH versioning simple        {params.keep}          -> round-trip
#   4.  PATCH versioning trashcan      {params.cleanoutDays}  -> round-trip
#   5.  PATCH versioning staggered     {params.maxAge}        -> round-trip
#   6.  PATCH that OMITS versioning    -> versioning KEPT (merge semantics)
#   7.  PATCH versioning type "" empty -> versioning disabled
#   8.  cleanupIntervalS clamp         -> accepted + clamped to max
#   9.  GET /rest/folder/versions      -> 200 (JSON map, {} when none)
#
# Behavioral (paired A+B, like real sync):
#  10. remote overwrite on B -> A archives the previous content (simple keep=3)
#  11. remote delete on B    -> A captures the deleted file (trashcan)
#
# NOTE: versioning hooks the PULL path by design — a locally-modified file is
# NOT versioned on its own device; that is why the behavioral checks need a
# paired remote writer.
#
# Transcript: ${SBX_ROOT}/logs/verify-versioning-v1140.log
set -u
B=${SBX_ROOT}/upstream/syncthing/syncthing
HOME_A=${SBX_ROOT}/engine-lab/v1140-ver-home-a
HOME_B=${SBX_ROOT}/engine-lab/v1140-ver-home-b
EP_A=http://127.0.0.1:8394
EP_B=http://127.0.0.1:8395
DATA_A=/tmp/v1140-ver-data-a
DATA_B=/tmp/v1140-ver-data-b
OUT=${SBX_ROOT}/logs/verify-versioning-v1140.log
: > "$OUT"

log() { echo "$@" | tee -a "$OUT"; }
pass() { PASS=$((PASS+1)); log "PASS $1"; }
fail() { FAIL=$((FAIL+1)); log "FAIL $1 -- $2"; }
PASS=0; FAIL=0

rm -rf "$HOME_A" "$HOME_B" "$DATA_A" "$DATA_B"
mkdir -p "$DATA_A" "$DATA_B"
"$B" generate --home="$HOME_A" >/dev/null 2>&1
"$B" generate --home="$HOME_B" >/dev/null 2>&1
# isolate + rewire ports: A gui 8394 / sync 23000, B gui 8395 / sync 23001
sed -i 's|127.0.0.1:8384|127.0.0.1:8394|g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23000</listenAddress>|g; s|<globalAnnounceEnabled>true</globalAnnounceEnabled>|<globalAnnounceEnabled>false</globalAnnounceEnabled>|g; s|<localAnnounceEnabled>true</localAnnounceEnabled>|<localAnnounceEnabled>false</localAnnounceEnabled>|g; s|<relaysEnabled>true</relaysEnabled>|<relaysEnabled>false</relaysEnabled>|g; s|<natEnabled>true</natEnabled>|<natEnabled>false</natEnabled>|g; s|<upnpEnabled>true</upnpEnabled>|<upnpEnabled>false</upnpEnabled>|g' "$HOME_A/config.xml"
sed -i 's|127.0.0.1:8384|127.0.0.1:8395|g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23001</listenAddress>|g; s|<globalAnnounceEnabled>true</globalAnnounceEnabled>|<globalAnnounceEnabled>false</globalAnnounceEnabled>|g; s|<localAnnounceEnabled>true</localAnnounceEnabled>|<localAnnounceEnabled>false</localAnnounceEnabled>|g; s|<relaysEnabled>true</relaysEnabled>|<relaysEnabled>false</relaysEnabled>|g; s|<natEnabled>true</natEnabled>|<natEnabled>false</natEnabled>|g; s|<upnpEnabled>true</upnpEnabled>|<upnpEnabled>false</upnpEnabled>|g' "$HOME_B/config.xml"

"$B" serve --home="$HOME_A" --no-browser >> "$SBX_ROOT/logs/v1140-ver-engine-a.log" 2>&1 &
PID_A=$!
"$B" serve --home="$HOME_B" --no-browser >> "$SBX_ROOT/logs/v1140-ver-engine-b.log" 2>&1 &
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
AC() { curl -s -o /dev/null -w '%{http_code}' -H "X-API-Key: $KEY_A" "$@"; }
BB() { curl -s -H "X-API-Key: $KEY_B" "$@"; }
log "A=$ID_A B=$ID_B"

rescanB() { BB -X POST "$EP_B/rest/db/scan?folder=vtest" >/dev/null; }
wait_synced_A() {
  for i in $(seq 1 30); do
    st=$(A "$EP_A/rest/db/status?folder=vtest" | jq -r .state)
    [ "$st" = "idle" ] && return 0
    sleep 2
  done
  return 1
}
vtver() { A "$EP_A/rest/folder/versions?folder=vtest"; }
vtcfg() { A "$EP_A/rest/config/folders/vtest"; }

# --- 1. create WITHOUT versioning -------------------------------------------
code=$(AC -X POST -H 'Content-Type: application/json' -d '{"id":"vtest","label":"ver lab","path":"'"$DATA_A"'","type":"sendreceive","paused":false}' "$EP_A/rest/config/folders")
[ "$code" = "200" ] && pass "1 create plain folder (200)" || fail "1 create plain folder" "code=$code"
v=$(vtcfg | jq -c '.versioning')
[ "$v" = '{"type":"","params":{},"cleanupIntervalS":3600,"fsPath":"","fsType":"basic"}' ] \
  && pass "1b plain folder versioning normalized empty" || fail "1b plain folder versioning" "$v"

# --- 2. create folder WITH versioning inline --------------------------------
code=$(AC -X POST -H 'Content-Type: application/json' -d '{"id":"vinline","label":"ver inline","path":"'"$DATA_A"'-inline","type":"sendreceive","paused":false,"versioning":{"type":"simple","params":{"keep":"3"}}}' "$EP_A/rest/config/folders")
[ "$code" = "200" ] && pass "2 create folder with inline versioning (200)" || fail "2 create with versioning" "code=$code"
v=$(A "$EP_A/rest/config/folders/vinline" | jq -c '.versioning')
echo "$v" | grep -q '"type":"simple"' && echo "$v" | grep -q '"keep":"3"' \
  && pass "2b inline versioning round-trip" || fail "2b inline versioning round-trip" "$v"

# --- 3. PATCH simple ---------------------------------------------------------
code=$(AC -X PATCH -H 'Content-Type: application/json' -d '{"versioning":{"type":"simple","params":{"keep":"3"}}}' "$EP_A/rest/config/folders/vtest")
[ "$code" = "200" ] && pass "3 PATCH simple (200)" || fail "3 PATCH simple" "code=$code"
v=$(vtcfg | jq -c '.versioning')
echo "$v" | grep -q '"type":"simple"' && echo "$v" | grep -q '"keep":"3"' \
  && pass "3b simple round-trip" || fail "3b simple round-trip" "$v"

# --- 4. PATCH trashcan -------------------------------------------------------
code=$(AC -X PATCH -H 'Content-Type: application/json' -d '{"versioning":{"type":"trashcan","params":{"cleanoutDays":"14"}}}' "$EP_A/rest/config/folders/vtest")
v=$(vtcfg | jq -c '.versioning')
echo "$v" | grep -q '"type":"trashcan"' && echo "$v" | grep -q '"cleanoutDays":"14"' \
  && pass "4 trashcan round-trip" || fail "4 trashcan round-trip" "$v"

# --- 5. PATCH staggered ------------------------------------------------------
code=$(AC -X PATCH -H 'Content-Type: application/json' -d '{"versioning":{"type":"staggered","params":{"maxAge":"31536000"}}}' "$EP_A/rest/config/folders/vtest")
v=$(vtcfg | jq -c '.versioning')
echo "$v" | grep -q '"type":"staggered"' && echo "$v" | grep -q '"maxAge":"31536000"' \
  && pass "5 staggered round-trip" || fail "5 staggered round-trip" "$v"

# --- 6. PATCH WITHOUT versioning key keeps it --------------------------------
code=$(AC -X PATCH -H 'Content-Type: application/json' -d '{"label":"ver lab"}' "$EP_A/rest/config/folders/vtest")
v=$(vtcfg | jq -c '.versioning.type')
[ "$v" = '"staggered"' ] && pass "6 omit-key keeps versioning ($v)" || fail "6 omit-key keeps versioning" "$v"

# --- 7. disable via empty type ----------------------------------------------
code=$(AC -X PATCH -H 'Content-Type: application/json' -d '{"versioning":{"type":"","params":{}}}' "$EP_A/rest/config/folders/vtest")
v=$(vtcfg | jq -c '.versioning.type')
[ "$code" = "200" ] && [ "$v" = '""' ] && pass "7 empty type disables (200)" || fail "7 empty type disables" "code=$code type=$v"

# --- 8. cleanupIntervalS clamp -----------------------------------------------
code=$(AC -X PATCH -H 'Content-Type: application/json' -d '{"versioning":{"type":"simple","params":{"keep":"2"},"cleanupIntervalS":99999999}}' "$EP_A/rest/config/folders/vtest")
v=$(vtcfg | jq -r '.versioning.cleanupIntervalS')
[ "$code" = "200" ] && [ "$v" -le 31536000 ] && pass "8 cleanupIntervalS clamped to $v" || fail "8 cleanupIntervalS clamp" "code=$code val=$v"

# --- 9. GET /rest/folder/versions (empty -> {}) ------------------------------
code=$(AC "$EP_A/rest/folder/versions?folder=vtest")
body=$(vtver)
[ "$code" = "200" ] && pass "9 GET folder/versions 200 (shape: $body)" || fail "9 GET folder/versions" "code=$code"

# --- pairing + shared folder (B writes, A versions) --------------------------
A -X POST -H 'Content-Type: application/json' -d '{"deviceID":"'"$ID_B"'","name":"B","addresses":["tcp://127.0.0.1:23001"]}' "$EP_A/rest/config/devices" >/dev/null
BB -X POST -H 'Content-Type: application/json' -d '{"deviceID":"'"$ID_A"'","name":"A","addresses":["tcp://127.0.0.1:23000"]}' "$EP_B/rest/config/devices" >/dev/null
A -X PATCH -H 'Content-Type: application/json' -d '{"devices":[{"deviceID":"'"$ID_A"'"},{"deviceID":"'"$ID_B"'"}],"versioning":{"type":"simple","params":{"keep":"3"}}}' "$EP_A/rest/config/folders/vtest" >/dev/null
BB -X POST -H 'Content-Type: application/json' -d '{"id":"vtest","label":"ver lab","path":"'"$DATA_B"'","type":"sendreceive","paused":false,"devices":[{"deviceID":"'"$ID_A"'"},{"deviceID":"'"$ID_B"'"}]}' "$EP_B/rest/config/folders" >/dev/null
sleep 6

# --- 10. BEHAVIORAL simple keep: remote overwrites produce versions ----------
echo "one" > "$DATA_B/doc.txt"; rescanB; wait_synced_A; sleep 2
echo "two" > "$DATA_B/doc.txt"; rescanB; wait_synced_A; sleep 2
echo "three" > "$DATA_B/doc.txt"; rescanB; wait_synced_A; sleep 2
n=$(vtver | jq '[.["doc.txt"] // [] | .[]] | length')
[ "$n" -ge 2 ] && pass "10 simple versioner archived $n versions of doc.txt" || fail "10 simple versioner" "versions=$n body=$(vtver | head -c 300)"
[ "$(cat "$DATA_A/doc.txt")" = "three" ] && pass "10b current content synced through" || fail "10b current content" "val=$(cat "$DATA_A/doc.txt" 2>/dev/null)"

# --- 11. BEHAVIORAL trashcan: remote delete captures version -----------------
A -X PATCH -H 'Content-Type: application/json' -d '{"versioning":{"type":"trashcan","params":{"cleanoutDays":"14"}}}' "$EP_A/rest/config/folders/vtest" >/dev/null
sleep 4
rm -f "$DATA_B/doc.txt"; rescanB; wait_synced_A; sleep 2
n=$(vtver | jq '[.["doc.txt"] // [] | .[]] | length')
[ "$n" -ge 3 ] && pass "11 trashcan captured the deletion (doc.txt, $n versions total)" || fail "11 trashcan delete capture" "versions=$n body=$(vtver | head -c 300)"
[ ! -f "$DATA_A/doc.txt" ] && pass "11b file removed from A" || fail "11b file still on A" ""

log "RESULT: PASS=$PASS FAIL=$FAIL"
[ "$FAIL" = "0" ]
