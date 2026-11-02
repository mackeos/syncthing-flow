#!/bin/bash
# M3 REST verification: exercise every endpoint the folder/device CRUD +
# pairing UI will call, against the REAL pinned engine v2.1.6 (host build).
# Captures exact request/response shapes for fixtures and docs.
set -u
BIN=/home/z/my-project/upstream/syncthing-host-binary
HOME_DIR=/home/z/my-project/engine-lab/verify-home
LOG=/home/z/my-project/logs/rest-verify.log
OUT=/home/z/my-project/logs/rest-verify-results.txt
API=http://127.0.0.1:8384

mkdir -p "$HOME_DIR"
if [ ! -f "$HOME_DIR/config.xml" ]; then
  "$BIN" generate --home="$HOME_DIR" >> "$LOG" 2>&1
  sleep 1
fi
"$BIN" serve --home="$HOME_DIR" --no-browser >> "$LOG" 2>&1 &
ENG_PID=$!
trap "kill $ENG_PID 2>/dev/null" EXIT

API_KEY=""
for i in $(seq 1 30); do
  sleep 1
  [ -f "$HOME_DIR/config.xml" ] && API_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$HOME_DIR/config.xml" | head -1)
  [ -n "$API_KEY" ] && code=$(curl -s -o /dev/null -w "%{http_code}" "http://127.0.0.1:8384/rest/noauth/health" || true)
  [ "${code:-}" = "200" ] && break
done
echo "engine up, key=$([ -n "$API_KEY" ] && echo yes || echo no)"

H=(-H "X-API-Key: $API_KEY" -H "Content-Type: application/json")
: > "$OUT"
run() { # run <label> <curl args...>
  local label="$1"; shift
  echo "=== $label" >> "$OUT"
  curl -s -w "\nHTTP %{http_code}\n" "${H[@]}" "$@" >> "$OUT" 2>&1
  echo >> "$OUT"
}

# 1. initial folders + devices
run "GET /rest/config/folders (initial)" "$API/rest/config/folders"
run "GET /rest/config/devices (initial)" "$API/rest/config/devices"

# 2. folder create via POST /rest/config/folders
run "POST /rest/config/folders (create test-folder)" -X POST -d '{"id":"test-folder","label":"Test Folder","path":"/tmp/st-verify/test-folder","type":"sendreceive","devices":[],"rescanIntervalS":3600,"fsWatcherEnabled":true,"paused":false}' "$API/rest/config/folders"
run "GET /rest/config/folders/test-folder" "$API/rest/config/folders/test-folder"

# 3. folder PATCH pause
run "PATCH /rest/config/folders/test-folder (paused=true)" -X PATCH -d '{"paused":true}' "$API/rest/config/folders/test-folder"
run "GET /rest/config/restart-required" "$API/rest/config/restart-required"

# 4. duplicate create (upsert semantics)
run "POST /rest/config/folders (duplicate id)" -X POST -d '{"id":"test-folder","label":"Renamed","path":"/tmp/st-verify/test-folder","devices":[]}' "$API/rest/config/folders"

# 5. invalid folder (no path)
run "POST /rest/config/folders (no path -> expect 500/400)" -X POST -d '{"id":"bad-folder","label":"Bad","path":"","devices":[]}' "$API/rest/config/folders"

# 6. device create (dummy but valid 52-char ID)
DUMMY="AIR6PZ2-YUWZ2SV-BMD2YDL-CE2MKQ5-7UXHLSS-GY6Zu5ee-EWJR6DQ-M7CUBQZ"
run "GET /rest/svc/deviceid (valid id)" "$API/rest/svc/deviceid?id=$DUMMY"
run "GET /rest/svc/deviceid (invalid id)" "$API/rest/svc/deviceid?id=NOTAVALID"
run "POST /rest/config/devices (create dummy)" -X POST -d "{\"deviceID\":\"$DUMMY\",\"name\":\"Test Peer\",\"addresses\":[\"dynamic\"],\"compression\":\"metadata\",\"introducer\":false,\"paused\":false}" "$API/rest/config/devices"
run "GET /rest/config/devices/$DUMMY" "$API/rest/config/devices/$DUMMY"
run "PATCH /rest/config/devices/$DUMMY (name)" -X PATCH -d '{"name":"Renamed Peer"}' "$API/rest/config/devices/$DUMMY"

# 7. share folder with device (PATCH folder devices)
run "PATCH /rest/config/folders/test-folder (share with dummy)" -X PATCH -d "{\"devices\":[{\"deviceID\":\"$DUMMY\"}]}" "$API/rest/config/folders/test-folder"

# 8. pending endpoints (empty state)
run "GET /rest/cluster/pending/devices (empty)" "$API/rest/cluster/pending/devices"
run "GET /rest/cluster/pending/folders (empty, no device param)" "$API/rest/cluster/pending/folders"
run "DELETE /rest/cluster/pending/devices?device=$DUMMY (nonexistent)" -X DELETE "$API/rest/cluster/pending/devices?device=$DUMMY"

# 9. system/browse for path validation UX
run "GET /rest/system/browse?current=/tmp/st-verify" "$API/rest/system/browse?current=/tmp/st-verify"

# 10. device delete + folder delete (cleanup + verify DELETE codes)
run "DELETE /rest/config/devices/$DUMMY" -X DELETE "$API/rest/config/devices/$DUMMY"
run "DELETE /rest/config/folders/test-folder" -X DELETE "$API/rest/config/folders/test-folder"
run "GET /rest/config/folders/test-folder (after delete -> 404)" "$API/rest/config/folders/test-folder"

echo "done" >> "$OUT"
echo "results at $OUT"
