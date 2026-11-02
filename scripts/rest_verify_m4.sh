#!/bin/bash
# M4 REST verification: file browser, completion, folder errors, ignores,
# scan, override, revert — every endpoint the M4 UI drives, executed against
# TWO REAL paired engine instances (v2.1.6 host build of the pinned commit).
# Response shapes are captured verbatim into test/fixtures/m4-*.json for the
# parser unit tests, and the full transcript goes to logs/rest-verify-m4.txt.
#
# Prereq: host binary at /home/z/my-project/upstream/syncthing-host-binary
# (built from the pinned v2.1.6 commit; see docs/REST-VERIFICATION.md).
set -u
B=/home/z/my-project/upstream/syncthing-host-binary
A_HOME=/home/z/my-project/engine-lab/m4-home-a
P_HOME=/home/z/my-project/engine-lab/m4-home-b
A_EP=http://127.0.0.1:8384
P_EP=http://127.0.0.1:8385
DATA_A=/tmp/m4-data-a
DATA_B=/tmp/m4-data-b
FIX=/home/z/my-project/syncthing-modern/test/fixtures
OUT=/home/z/my-project/logs/rest-verify-m4.txt
: > "$OUT"
mkdir -p "$FIX"

log() { echo "$@" | tee -a "$OUT"; }
cap() { # cap <name> <curl-output> : save fixture + transcript
  local name="$1"; shift
  tee -a "$OUT"
  printf '%s' "$1" > "$FIX/m4-$name.json" 2>/dev/null
}
capv() { # like cap but takes the already-captured var
  local name="$1" body="$2"
  echo "$body" | tee -a "$OUT"
  printf '%s' "$body" > "$FIX/m4-$name.json"
}

rm -rf "$A_HOME" "$P_HOME" "$DATA_A" "$DATA_B"
mkdir -p "$DATA_A/docs" "$DATA_B"
"$B" generate --home="$A_HOME" >/dev/null 2>&1
"$B" generate --home="$P_HOME" >/dev/null 2>&1
sed -i 's/127.0.0.1:8384/127.0.0.1:8385/g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23000</listenAddress>|g' "$P_HOME/config.xml"

"$B" serve --home="$A_HOME" --no-browser >> /home/z/my-project/logs/m4-a.log 2>&1 &
A_PID=$!
"$B" serve --home="$P_HOME" --no-browser >> /home/z/my-project/logs/m4-b.log 2>&1 &
P_PID=$!
trap "kill $A_PID $P_PID 2>/dev/null" EXIT
sleep 6

A_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$A_HOME/config.xml")
P_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$P_HOME/config.xml")
A_ID=$(grep -oP '(?<=<device id=")[^"]+' "$A_HOME/config.xml" | head -1)
P_ID=$(grep -oP '(?<=<device id=")[^"]+' "$P_HOME/config.xml" | head -1)
log "A_ID=$A_ID"
log "P_ID=$P_ID"

A() { curl -s -H "X-API-Key: $A_KEY" "$@"; }
AC() { curl -s -o /dev/null -w '%{http_code}' -H "X-API-Key: $A_KEY" "$@"; } # status-code variant
P() { curl -s -H "X-API-Key: $P_KEY" "$@"; }
PC() { curl -s -o /dev/null -w '%{http_code}' -H "X-API-Key: $P_KEY" "$@"; }

wait_synced() { # wait until folder $1 on engine-endpoint $2(/key $3) reports inSync
  local ep=$1 key=$2 folder=$3 tries=${4:-30}
  for i in $(seq 1 "$tries"); do
    local st; st=$(curl -s -H "X-API-Key: $key" "$ep/rest/db/status?folder=$folder" | jq -r .state)
    [ "$st" = "idle" ] && return 0
    sleep 2
  done
  return 1
}

# ---------------------------------------------------------------- pairing ---
A -X POST -H "Content-Type: application/json" \
  -d "{\"deviceID\":\"$P_ID\",\"name\":\"PeerB\",\"addresses\":[\"tcp://127.0.0.1:23000\"]}" \
  "$A_EP/rest/config/devices" > /dev/null
P -X POST -H "Content-Type: application/json" \
  -d "{\"deviceID\":\"$A_ID\",\"name\":\"EngineA\",\"addresses\":[\"tcp://127.0.0.1:22000\"]}" \
  "$P_EP/rest/config/devices" > /dev/null
A -X POST -H "Content-Type: application/json" \
  -d "{\"id\":\"m4\",\"label\":\"M4 Verify\",\"path\":\"$DATA_A\",\"type\":\"sendreceive\",\"devices\":[{\"deviceID\":\"$P_ID\"}]}" \
  "$A_EP/rest/config/folders" > /dev/null
P -X POST -H "Content-Type: application/json" \
  -d "{\"id\":\"m4\",\"label\":\"M4 Verify\",\"path\":\"$DATA_B\",\"type\":\"sendreceive\",\"devices\":[{\"deviceID\":\"$A_ID\"}]}" \
  "$P_EP/rest/config/folders" > /dev/null
log "paired; folder m4 sendreceive both sides"

# ------------------------------------------------------- seed real files ---
echo "alpha content v1" > "$DATA_A/alpha.txt"
echo "report body" > "$DATA_A/docs/report.txt"
echo "nested" > "$DATA_A/docs/deep/leaf.txt" 2>/dev/null || { mkdir -p "$DATA_A/docs/deep"; echo "nested" > "$DATA_A/docs/deep/leaf.txt"; }
head -c 2048 /dev/urandom > "$DATA_A/image.bin"
touch "$DATA_A/.stfolder" 2>/dev/null
wait_synced "$A_EP" "$A_KEY" m4 30 || log "WARN: A not idle"
wait_synced "$P_EP" "$P_KEY" m4 45 || log "WARN: B not idle"
log "seeded 4 files (root, subdir, deep, binary); B data dir: $(ls $DATA_B | tr '\n' ' ')"

# ------------------------------------------------------------ 1. browse ---
log "--- [1] GET /rest/db/browse?folder=m4 (root)"
BODY=$(A "$A_EP/rest/db/browse?folder=m4"); capv browse-root "$BODY"; echo
log "--- [1b] prefix semantics: prefix=docs (no slash) vs prefix=/docs (slash)"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&prefix=docs"); capv browse-prefix-noslash "$BODY"; echo
BODY=$(A "$A_EP/rest/db/browse?folder=m4&prefix=/docs"); capv browse-prefix-slash "$BODY"; echo
log "--- [1c] prefix=docs/deep/ (nested)"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&prefix=docs/deep/"); capv browse-prefix-nested "$BODY"; echo
log "--- [1d] unknown folder error shape (expect non-200 + text)"
HTTP=$(AC "$A_EP/rest/db/browse?folder=nope"); BODY=$(A "$A_EP/rest/db/browse?folder=nope")
log "HTTP $HTTP"; capv browse-unknown-folder "$BODY"; echo

# ------------------------------------------------------- 2. file detail ---
log "--- [2] GET /rest/db/file?folder=m4&file=alpha.txt"
BODY=$(A "$A_EP/rest/db/file?folder=m4&file=alpha.txt"); capv file-alpha "$BODY"; echo
log "--- [2b] subdir file (URL-encoded slash)"
BODY=$(A -G --data-urlencode "folder=m4" --data-urlencode "file=docs/report.txt" "$A_EP/rest/db/file"); capv file-report "$BODY"; echo
log "--- [2c] missing file (expect error shape)"
HTTP=$(AC "$A_EP/rest/db/file?folder=m4&file=does-not-exist.txt"); BODY=$(A "$A_EP/rest/db/file?folder=m4&file=does-not-exist.txt")
log "HTTP $HTTP"; capv file-missing "$BODY"; echo

# --------------------------------------------------------- 3. completion ---
log "--- [3] GET /rest/db/completion?device=P&folder=m4 (after full sync; expect 100)"
BODY=$(A "$A_EP/rest/db/completion?device=$P_ID&folder=m4"); capv completion-synced "$BODY"; echo

# ------------------------------------------------------------ 4. ignores ---
log "--- [4] GET /rest/db/ignores?folder=m4 (empty state)"
BODY=$(A "$A_EP/rest/db/ignores?folder=m4"); capv ignores-empty "$BODY"; echo
log "--- [4b] POST /rest/db/ignores (save patterns) then GET back"
HTTP=$(AC -X POST -H "Content-Type: application/json" \
  -d '{"ignore":["*.tmp","!keep.tmp","# comment line stays ignored by engine? no: lines starting with # are comments in stignore syntax"]}' \
  "$A_EP/rest/db/ignores?folder=m4"); log "POST /rest/db/ignores -> HTTP $HTTP"
BODY=$(A "$A_EP/rest/db/ignores?folder=m4"); capv ignores-saved "$BODY"; echo
log "--- [4c] ignore actually respected: .tmp does not sync, keep.tmp does"
echo "scratch" > "$DATA_A/scratch.tmp"
echo "keeper" > "$DATA_A/keep.tmp"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null
sleep 10
log "B dir after 10s (expect NO scratch.tmp, WITH keep.tmp): $(ls $DATA_B | tr '\n' ' ')" | tee -a "$OUT"
log "--- [4d] reset ignores (POST empty list)"
HTTP=$(AC -X POST -H "Content-Type: application/json" -d '{"ignore":[]}' "$A_EP/rest/db/ignores?folder=m4"); log "POST ignores reset -> HTTP $HTTP"
rm -f "$DATA_A/scratch.tmp"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null

# -------------------------------------------------------------- 5. scan ---
log "--- [5] POST /rest/db/scan?folder=m4 (full) + &sub=docs (partial)"
HTTP=$(AC -X POST "$A_EP/rest/db/scan?folder=m4"); log "POST scan -> HTTP $HTTP"
echo "gamma content" > "$DATA_A/gamma.txt"
HTTP=$(AC -X POST "$A_EP/rest/db/scan?folder=m4"); log "POST scan after new file -> HTTP $HTTP"
sleep 8
log "B has gamma.txt after scan+sync: $(test -f $DATA_B/gamma.txt && echo YES || echo NO)" | tee -a "$OUT"
HTTP=$(AC -X POST "$A_EP/rest/db/scan?folder=m4&sub=docs"); log "POST scan sub=docs -> HTTP $HTTP"

# ----------------------------------------------------- 6. folder errors ---
log "--- [6] GET /rest/folder/errors?folder=m4 (empty state)"
BODY=$(A "$A_EP/rest/folder/errors?folder=m4"); capv folder-errors-empty "$BODY"; echo
log "--- [6b] inject a pull error on B: make B dir read-only, A edits alpha.txt"
chmod 555 "$DATA_B"
echo "alpha content v2 -> will fail to pull" > "$DATA_A/alpha.txt"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null
sleep 12
chmod 755 "$DATA_B"
BODY=$(P "$P_EP/rest/folder/errors?folder=m4"); capv folder-errors-present "$BODY"; echo
log "--- [6c] unknown folder error shape"
HTTP=$(AC "$A_EP/rest/folder/errors?folder=nope"); BODY=$(A "$A_EP/rest/folder/errors?folder=nope")
log "HTTP $HTTP"; capv folder-errors-unknown "$BODY"; echo

# ----------------------------------------------------------- 7. override ---
log "--- [7] switch A folder to sendonly, modify locally, POST /rest/db/override"
HTTP=$(AC -X PATCH -H "Content-Type: application/json" -d '{"type":"sendonly"}' "$A_EP/rest/config/folders/m4"); log "PATCH A->sendonly -> HTTP $HTTP"
sleep 3
echo "alpha content v3 (override will publish this)" > "$DATA_A/alpha.txt"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null
sleep 5
HTTP=$(AC -X POST "$A_EP/rest/db/override?folder=m4"); log "POST override -> HTTP $HTTP"
sleep 10
log "B alpha.txt after override: $(cat $DATA_B/alpha.txt 2>/dev/null || echo MISSING)" | tee -a "$OUT"

# ------------------------------------------------------------ 8. revert ---
log "--- [8] switch B folder to receiveonly, create local change, POST /rest/db/revert"
HTTP=$(PC -X PATCH -H "Content-Type: application/json" -d '{"type":"receiveonly"}' "$P_EP/rest/config/folders/m4"); log "PATCH B->receiveonly -> HTTP $HTTP"
sleep 3
echo "local-only edit on B" > "$DATA_B/local-edit.txt"
P -X POST "$P_EP/rest/db/scan?folder=m4" > /dev/null
sleep 5
log "B state with local change: $(P "$P_EP/rest/db/status?folder=m4" | jq -c '{state,receiveOnlyChangedFiles}')" | tee -a "$OUT"
HTTP=$(PC -X POST "$P_EP/rest/db/revert?folder=m4"); log "POST revert -> HTTP $HTTP"
sleep 8
log "B dir after revert (local-edit.txt should be gone/moved): $(ls -a $DATA_B | tr '\n' ' ')" | tee -a "$OUT"
BODY=$(P "$P_EP/rest/db/status?folder=m4"); capv status-receiveonly-after-revert "$BODY"; echo

# ------------------------------------------------- 9. conflict visibility ---
log "--- [9] conflict file appears in browse (name pattern *.sync-conflict-*)"
echo "conflicting edit" > "$DATA_A/alpha.sync-conflict-20260101-000000-alpha.txt"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null
sleep 3
BODY=$(A "$A_EP/rest/db/browse?folder=m4"); capv browse-with-conflict "$BODY"; echo
log "--- [9b] conflict file via /rest/db/file"
BODY=$(A -G --data-urlencode "folder=m4" --data-urlencode "file=alpha.sync-conflict-20260101-000000-alpha.txt" "$A_EP/rest/db/file"); capv file-conflict "$BODY"; echo

log "--- [10] GET /rest/db/status?folder=m4 full shape on sendonly A (progress fields)"
BODY=$(A "$A_EP/rest/db/status?folder=m4"); capv status-sendonly "$BODY"; echo

log "M4 REST verification script finished"
