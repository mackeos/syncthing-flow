#!/bin/bash
# M4 REST verification, run 2 — characterizes browse/file on a SETTLED index
# (files seeded BEFORE folder creation) and injects a deterministic pull error
# (directory where a file must land) with the folder paused so the conflict is
# guaranteed to exist before the puller runs. Companion to rest_verify_m4.sh.
set -u
B=/home/z/my-project/upstream/syncthing-host-binary
A_HOME=/home/z/my-project/engine-lab/m4b-home-a
P_HOME=/home/z/my-project/engine-lab/m4b-home-b
A_EP=http://127.0.0.1:8384
P_EP=http://127.0.0.1:8385
DATA_A=/tmp/m4b-data-a
DATA_B=/tmp/m4b-data-b
FIX=/home/z/my-project/syncthing-modern/test/fixtures
OUT=/home/z/my-project/logs/rest-verify-m4b.txt
: > "$OUT"

log() { echo "$@" | tee -a "$OUT"; }
capv() { echo "$2" | tee -a "$OUT"; printf '%s' "$2" > "$FIX/m4-$1.json"; }

rm -rf "$A_HOME" "$P_HOME" "$DATA_A" "$DATA_B"
mkdir -p "$DATA_A/docs/deep" "$DATA_B"
# seed BEFORE folder creation -> initial scan sees everything atomically
echo "alpha content v1" > "$DATA_A/alpha.txt"
echo "report body" > "$DATA_A/docs/report.txt"
echo "nested" > "$DATA_A/docs/deep/leaf.txt"
head -c 2048 /dev/urandom > "$DATA_A/image.bin"
"$B" generate --home="$A_HOME" >/dev/null 2>&1
"$B" generate --home="$P_HOME" >/dev/null 2>&1
sed -i 's/127.0.0.1:8384/127.0.0.1:8385/g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23000</listenAddress>|g' "$P_HOME/config.xml"

"$B" serve --home="$A_HOME" --no-browser >> /home/z/my-project/logs/m4b-a.log 2>&1 &
A_PID=$!
"$B" serve --home="$P_HOME" --no-browser >> /home/z/my-project/logs/m4b-b.log 2>&1 &
P_PID=$!
trap "kill $A_PID $P_PID 2>/dev/null" EXIT
sleep 6

A_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$A_HOME/config.xml")
P_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$P_HOME/config.xml")
A_ID=$(grep -oP '(?<=<device id=")[^"]+' "$A_HOME/config.xml" | head -1)
P_ID=$(grep -oP '(?<=<device id=")[^"]+' "$P_HOME/config.xml" | head -1)
A() { curl -s -H "X-API-Key: $A_KEY" "$@"; }
AC() { curl -s -o /dev/null -w '%{http_code}' -H "X-API-Key: $A_KEY" "$@"; }
P() { curl -s -H "X-API-Key: $P_KEY" "$@"; }
PC() { curl -s -o /dev/null -w '%{http_code}' -H "X-API-Key: $P_KEY" "$@"; }

A -X POST -H "Content-Type: application/json" \
  -d "{\"deviceID\":\"$P_ID\",\"name\":\"PeerB\",\"addresses\":[\"tcp://127.0.0.1:23000\"]}" "$A_EP/rest/config/devices" > /dev/null
P -X POST -H "Content-Type: application/json" \
  -d "{\"deviceID\":\"$A_ID\",\"name\":\"EngineA\",\"addresses\":[\"tcp://127.0.0.1:22000\"]}" "$P_EP/rest/config/devices" > /dev/null
# folders start PAUSED so no scan/pull races the pre-pause injection setup
A -X POST -H "Content-Type: application/json" \
  -d "{\"id\":\"m4\",\"label\":\"M4B\",\"path\":\"$DATA_A\",\"type\":\"sendreceive\",\"paused\":true,\"devices\":[{\"deviceID\":\"$P_ID\"}]}" "$A_EP/rest/config/folders" > /dev/null
P -X POST -H "Content-Type: application/json" \
  -d "{\"id\":\"m4\",\"label\":\"M4B\",\"path\":\"$DATA_B\",\"type\":\"sendreceive\",\"paused\":true,\"devices\":[{\"deviceID\":\"$A_ID\"}]}" "$P_EP/rest/config/folders" > /dev/null
log "paired, folders paused; seeded 4 files pre-creation"

# resume both; wait until B truly has all 5 index entries (4 files + docs dir)
A -X PATCH -H "Content-Type: application/json" -d '{"paused":false}' "$A_EP/rest/config/folders/m4" > /dev/null
P -X PATCH -H "Content-Type: application/json" -d '{"paused":false}' "$P_EP/rest/config/folders/m4" > /dev/null
for i in $(seq 1 45); do
  GF=$(A "$A_EP/rest/db/status?folder=m4" | jq -r '.globalFiles')
  LB=$(P "$P_EP/rest/db/status?folder=m4")
  BSTATE=$(echo "$LB" | jq -r '.state'); BLOCAL=$(echo "$LB" | jq -r '.localFiles')
  [ "$GF" = "5" ] && [ "$BSTATE" = "idle" ] && [ "$BLOCAL" = "5" ] && break
  sleep 2
done
log "settled: A globalFiles=$GF, B state=$BSTATE localFiles=$BLOCAL (B dir: $(ls $DATA_B | tr '\n' ' '))"

log "--- [B1] browse root on settled index"
BODY=$(A "$A_EP/rest/db/browse?folder=m4"); capv browse-root-settled "$BODY"; echo
log "--- [B2] prefix=docs"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&prefix=docs"); capv browse-prefix-docs "$BODY"; echo
log "--- [B2b] prefix=docs/"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&prefix=docs/"); capv browse-prefix-docs-slash "$BODY"; echo
log "--- [B2c] prefix=/docs (leading slash)"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&prefix=/docs"); capv browse-prefix-leadingslash "$BODY"; echo
log "--- [B3] prefix=docs/deep"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&prefix=docs/deep"); capv browse-prefix-deep "$BODY"; echo
log "--- [B4] levels=1"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&levels=1"); capv browse-levels1 "$BODY"; echo
log "--- [B5] dirsonly=true"
BODY=$(A "$A_EP/rest/db/browse?folder=m4&dirsonly=true"); capv browse-dirsonly "$BODY"; echo
log "--- [B6] file alpha.txt (settled)"
BODY=$(A "$A_EP/rest/db/file?folder=m4&file=alpha.txt"); capv file-alpha-settled "$BODY"; echo
log "--- [B6b] file docs/report.txt (settled, subdir)"
BODY=$(A -G --data-urlencode "folder=m4" --data-urlencode "file=docs/report.txt" "$A_EP/rest/db/file"); capv file-subdir-settled "$BODY"; echo

log "--- [B7] watcher lag probe: new file, NO manual scan, browse at +2s/+10s/+state-idle"
echo "late arrival" > "$DATA_A/late.txt"
sleep 2
BODY=$(A "$A_EP/rest/db/browse?folder=m4"); log "+2s: $(echo "$BODY" | jq -r '[.[].name] | join(",")')"
sleep 8
BODY=$(A "$A_EP/rest/db/browse?folder=m4"); log "+10s: $(echo "$BODY" | jq -r '[.[].name] | join(",")')"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null; sleep 4
BODY=$(A "$A_EP/rest/db/browse?folder=m4"); log "after scan: $(echo "$BODY" | jq -r '[.[].name] | join(",")')"

log "--- [B8] deterministic pull error: pause B, A adds blocked.txt, B mkdirs blocked.txt, resume B"
P -X PATCH -H "Content-Type: application/json" -d '{"paused":true}' "$P_EP/rest/config/folders/m4" > /dev/null
echo "will fail to land" > "$DATA_A/blocked.txt"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null
sleep 3
rm -f "$DATA_B/blocked.txt" 2>/dev/null; mkdir -p "$DATA_B/blocked.txt"
P -X PATCH -H "Content-Type: application/json" -d '{"paused":false}' "$P_EP/rest/config/folders/m4" > /dev/null
sleep 12
log "B status: $(P "$P_EP/rest/db/status?folder=m4" | jq -c '{state,pullErrors,errors}')"
BODY=$(P "$P_EP/rest/folder/errors?folder=m4"); capv folder-errors-pull-error "$BODY"; echo
log "--- [B8b] after clearing the conflict (rm dir, rescan): errors clear?"
rmdir "$DATA_B/blocked.txt" && echo "removed conflict"
P -X POST "$P_EP/rest/db/scan?folder=m4" > /dev/null
sleep 12
log "B status after fix: $(P "$P_EP/rest/db/status?folder=m4" | jq -c '{state,pullErrors,errors}')"
BODY=$(P "$P_EP/rest/folder/errors?folder=m4"); capv folder-errors-after-fix "$BODY"; echo
log "run 2 finished"
