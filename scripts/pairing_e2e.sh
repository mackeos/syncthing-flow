#!/bin/bash
# M3 pairing E2E: two REAL engines (v2.1.6) discover each other, one shares a
# folder, the other sees pending device + pending folder offers, accepts via
# the same REST calls the app UI will make, and both sync a file end-to-end.
set -u
B=/home/z/my-project/upstream/syncthing-host-binary
A_HOME=/home/z/my-project/engine-lab/verify-home
P_HOME=/home/z/my-project/engine-lab/peer-home
A_EP=http://127.0.0.1:8384
P_EP=http://127.0.0.1:8385
OUT=/home/z/my-project/logs/pairing-e2e.txt
: > "$OUT"

# reset homes
rm -rf "$A_HOME" "$P_HOME" /tmp/st-pair-data-a /tmp/st-pair-data-p /tmp/st-pair-data-a2
mkdir -p /tmp/st-pair-data-a /tmp/st-pair-data-p
"$B" generate --home="$A_HOME" >/dev/null 2>&1
"$B" generate --home="$P_HOME" >/dev/null 2>&1
# Distinct ports per engine (GUI 8385, BEP 23000) so both can bind on one host
sed -i 's/127.0.0.1:8384/127.0.0.1:8385/g; s|<listenAddress>default</listenAddress>|<listenAddress>tcp://0.0.0.0:23000</listenAddress>|g' "$P_HOME/config.xml"

"$B" serve --home="$A_HOME" --no-browser >> /home/z/my-project/logs/pair-a.log 2>&1 &
A_PID=$!
"$B" serve --home="$P_HOME" --no-browser >> /home/z/my-project/logs/pair-p.log 2>&1 &
P_PID=$!
trap "kill $A_PID $P_PID 2>/dev/null" EXIT
sleep 6

A_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$A_HOME/config.xml")
P_KEY=$(sed -n 's/.*<apikey>\(.*\)<\/apikey>.*/\1/p' "$P_HOME/config.xml")
A_ID=$(grep -oP '(?<=<device id=")[^"]+' "$A_HOME/config.xml" | head -1)
P_ID=$(grep -oP '(?<=<device id=")[^"]+' "$P_HOME/config.xml" | head -1)
echo "A_ID=$A_ID" | tee -a "$OUT"
echo "P_ID=$P_ID" | tee -a "$OUT"

A() { curl -s -H "X-API-Key: $A_KEY" "$@"; }
P() { curl -s -H "X-API-Key: $P_KEY" "$@"; }

# A adds P as device; then A creates a folder shared with P
A -X POST -H "Content-Type: application/json" -d "{\"deviceID\":\"$P_ID\",\"name\":\"Peer\",\"addresses\":[\"tcp://127.0.0.1:23000\"]}" "$A_EP/rest/config/devices"
echo "A added P as device" | tee -a "$OUT"
A -X POST -H "Content-Type: application/json" -d "{\"id\":\"pair-demo\",\"label\":\"Pair Demo\",\"path\":\"/tmp/st-pair-data-a\",\"devices\":[{\"deviceID\":\"$P_ID\"}]}" "$A_EP/rest/config/folders"
echo "A created+shared folder" | tee -a "$OUT"
echo "hello from A" > /tmp/st-pair-data-a/hello.txt

# wait for P to see pending offers
sleep 15
echo "--- P pending devices:" | tee -a "$OUT"
P "$P_EP/rest/cluster/pending/devices" | tee -a "$OUT"; echo | tee -a "$OUT"
echo "--- P pending folders:" | tee -a "$OUT"
P "$P_EP/rest/cluster/pending/folders" | tee -a "$OUT"; echo | tee -a "$OUT"

# P ACCEPTS: add A as device, then create the folder with same ID sharing back to A
P -X POST -H "Content-Type: application/json" -d "{\"deviceID\":\"$A_ID\",\"name\":\"Phone A\",\"addresses\":[\"tcp://127.0.0.1:22000\"]}" "$P_EP/rest/config/devices"
echo "P accepted device" | tee -a "$OUT"
P -X POST -H "Content-Type: application/json" -d "{\"id\":\"pair-demo\",\"label\":\"Pair Demo\",\"path\":\"/tmp/st-pair-data-p\",\"devices\":[{\"deviceID\":\"$A_ID\"}]}" "$P_EP/rest/config/folders"
echo "P accepted folder" | tee -a "$OUT"

# wait for sync
sleep 25
echo "--- P data dir:" | tee -a "$OUT"
ls /tmp/st-pair-data-p | tee -a "$OUT"
echo "--- P hello.txt content:" | tee -a "$OUT"
cat /tmp/st-pair-data-p/hello.txt 2>/dev/null | tee -a "$OUT" || echo "NOT SYNCED" | tee -a "$OUT"

# pending list after accept (accepted entries leave the pending map)
echo "--- P pending devices (after accept):" | tee -a "$OUT"
P "$P_EP/rest/cluster/pending/devices" | tee -a "$OUT"; echo | tee -a "$OUT"

# dismiss test: A shares a second folder, P dismisses the offer
A -X POST -H "Content-Type: application/json" -d "{\"id\":\"junk-folder\",\"label\":\"Junk\",\"path\":\"/tmp/st-pair-data-a2\",\"devices\":[{\"deviceID\":\"$P_ID\"}]}" "$A_EP/rest/config/folders"
sleep 12
echo "--- P pending folders (before dismiss):" | tee -a "$OUT"
P "$P_EP/rest/cluster/pending/folders" | tee -a "$OUT"; echo | tee -a "$OUT"
P -X DELETE "$P_EP/rest/cluster/pending/folders?folder=junk-folder&device=$A_ID"
echo "P dismissed junk-folder" | tee -a "$OUT"
sleep 2
echo "--- P pending folders (after dismiss):" | tee -a "$OUT"
P "$P_EP/rest/cluster/pending/folders" | tee -a "$OUT"; echo | tee -a "$OUT"
echo "E2E done" | tee -a "$OUT"
