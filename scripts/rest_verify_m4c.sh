#!/bin/bash
# M4 REST verification, run 3 — deterministic /rest/folder/errors capture.
# Race-free: B is PAUSED while A's change is indexed, dir perms are removed
# while B cannot pull, then B resumes and the pull fails into a read-only dir.
set -u
B=/home/z/my-project/upstream/syncthing-host-binary
A_HOME=/home/z/my-project/engine-lab/m4c-home-a
P_HOME=/home/z/my-project/engine-lab/m4c-home-b
A_EP=http://127.0.0.1:8384
P_EP=http://127.0.0.1:8385
DATA_A=/tmp/m4c-data-a
DATA_B=/tmp/m4c-data-b
FIX=/home/z/my-project/syncthing-modern/test/fixtures
OUT=/home/z/my-project/logs/rest-verify-m4c.txt
: > "$OUT"
log() { echo "$@" | tee -a "$OUT"; }
capv() { echo "$2" | tee -a "$OUT"; printf '%s' "$2" > "$FIX/m4-$1.json"; }

rm -rf "$A_HOME" "$P_HOME" "$DATA_A" "$DATA_B"
mkdir -p "$DATA_A" "$DATA_B"
echo "seed" > "$DATA_A/seed.txt"
"$B" generate --home="$A_HOME" >/dev/null 2>&1
"$B" generate --home="$P_HOME" >/dev/null 2>&1
sed -i 's/127.0.0.1:8384/127.0.0.1:8385/g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23000</listenAddress>|g' "$P_HOME/config.xml"
"$B" serve --home="$A_HOME" --no-browser >> /home/z/my-project/logs/m4c-a.log 2>&1 & A_PID=$!
"$B" serve --home="$P_HOME" --no-browser >> /home/z/my-project/logs/m4c-b.log 2>&1 & P_PID=$!
trap "kill $A_PID $P_PID 2>/dev/null" EXIT
sleep 6
A_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$A_HOME/config.xml")
P_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$P_HOME/config.xml")
A_ID=$(grep -oP '(?<=<device id=")[^"]+' "$A_HOME/config.xml" | head -1)
P_ID=$(grep -oP '(?<=<device id=")[^"]+' "$P_HOME/config.xml" | head -1)
A() { curl -s -H "X-API-Key: $A_KEY" "$@"; }
P() { curl -s -H "X-API-Key: $P_KEY" "$@"; }
A -X POST -H "Content-Type: application/json" -d "{\"deviceID\":\"$P_ID\",\"name\":\"B\",\"addresses\":[\"tcp://127.0.0.1:23000\"]}" "$A_EP/rest/config/devices" > /dev/null
P -X POST -H "Content-Type: application/json" -d "{\"deviceID\":\"$A_ID\",\"name\":\"A\",\"addresses\":[\"tcp://127.0.0.1:22000\"]}" "$P_EP/rest/config/devices" > /dev/null
A -X POST -H "Content-Type: application/json" -d "{\"id\":\"m4\",\"path\":\"$DATA_A\",\"devices\":[{\"deviceID\":\"$P_ID\"}]}" "$A_EP/rest/config/folders" > /dev/null
P -X POST -H "Content-Type: application/json" -d "{\"id\":\"m4\",\"path\":\"$DATA_B\",\"devices\":[{\"deviceID\":\"$A_ID\"}]}" "$P_EP/rest/config/folders" > /dev/null
for i in $(seq 1 30); do
  B=$(P "$P_EP/rest/db/status?folder=m4"); [ "$(echo "$B" | jq -r .localFiles)" = "1" ] && break; sleep 2
done
log "paired+synced: B=$(echo "$B" | jq -c '{state,localFiles}')"

# race-free injection: pause B, index the change on A, THEN remove perms, resume
P -X PATCH -H "Content-Type: application/json" -d '{"paused":true}' "$P_EP/rest/config/folders/m4" > /dev/null
echo "v2 content that will fail to land" > "$DATA_A/seed.txt"
A -X POST "$A_EP/rest/db/scan?folder=m4" > /dev/null
sleep 4
chmod 555 "$DATA_B"
P -X PATCH -H "Content-Type: application/json" -d '{"paused":false}' "$P_EP/rest/config/folders/m4" > /dev/null
sleep 15
log "B status during 555: $(P "$P_EP/rest/db/status?folder=m4" | jq -c '{state,pullErrors,errors}')"
BODY=$(P "$P_EP/rest/folder/errors?folder=m4"); capv folder-errors-perm-denied "$BODY"; echo
chmod 755 "$DATA_B"
sleep 15
log "B status after perms restored: $(P "$P_EP/rest/db/status?folder=m4" | jq -c '{state,pullErrors,errors,needFiles}')"
BODY=$(P "$P_EP/rest/folder/errors?folder=m4"); capv folder-errors-cleared "$BODY"; echo
log "run 3 finished"
