#!/usr/bin/env bash
# M5 Web GUI verification matrix (decision D7): prove against the REAL
# pinned engine v2.1.6 (host build of the same commit) that the
# external-browser Web GUI action works WITHOUT the API key:
#   1. GET /                      -> 200 HTML (GUI served to a browser session)
#   2. GET /rest/system/version   -> 403 without key (API stays protected)
#   3. GUI session flow: GET / -> CSRF token from the HTML -> REST call with
#      cookie + X-CSRF-Token -> 200 (the engine's own login mechanism; the
#      browser gets exactly this, no key in any URL)
#   4. GET /rest/noauth/health    -> 200 (unauthenticated liveness, used by
#      the app's watchdog)
# Raw captures land in dist/milestone-5/reports/ (gitignored) for the
# TEST-REPORT evidence chain.
set -uo pipefail

SBX_ROOT=${SYNCFLOW_SANDBOX_ROOT:-/tmp/my-project}
BIN="$SBX_ROOT/engine-build/src/github.com/syncthing/syncthing/bin/syncthing"
LAB="$SBX_ROOT/engine-lab/m5-webgui"
REPORT_DIR=${1:-/home/z/my-project/syncthing-modern/dist/milestone-5/reports}
mkdir -p "$LAB" "$REPORT_DIR"

echo "== engine: $("$BIN" --version)"

if [ ! -f "$LAB/config.xml" ]; then
  echo "== generating fresh config in $LAB"
  HOME="$LAB" "$BIN" generate --home="$LAB" > "$LAB/generate.log" 2>&1
  echo "generate exit: $?"
fi

GUI_ADDR=$(awk '/<gui /,/<\/gui>/' "$LAB/config.xml" | sed -n 's/.*<address>\(.*\)<\/address>.*/\1/p' | head -1)
[ -z "$GUI_ADDR" ] && GUI_ADDR=127.0.0.1:8384
echo "== gui address from generated config: $GUI_ADDR"

HOME="$LAB" "$BIN" serve --home="$LAB" --no-browser --no-restart > "$LAB/serve.log" 2>&1 &
ST_PID=$!
trap 'kill -TERM $ST_PID 2>/dev/null; wait $ST_PID 2>/dev/null' EXIT

# Wait for the GUI to come up.
for i in $(seq 1 60); do
  CODE=$(curl -sk -o /dev/null -w '%{http_code}' "https://$GUI_ADDR/rest/noauth/health" || true)
  [ "$CODE" = "200" ] && break
  sleep 1
done
echo "== liveness after ${i}s: HTTP $CODE"

run_case() { # name, curl args...
  local name="$1"; shift
  curl -sk "$@" > "$REPORT_DIR/webgui-$name.out" 2> "$REPORT_DIR/webgui-$name.err"
  echo "$name -> $(head -c 200 "$REPORT_DIR/webgui-$name.out" | tr '\n' ' ')"
  echo "   http-code: $(curl -sk -o /dev/null -w '%{http_code}' "$@" 2>/dev/null)"
}

echo "== [1] GET / (browser session, no key)"
run_case root "https://$GUI_ADDR/"
FILE_TYPE=$(file -b "$REPORT_DIR/webgui-root.out" 2>/dev/null)
echo "   content: $FILE_TYPE"
rg -o 'csrf-token' "$REPORT_DIR/webgui-root.out" | head -1 || echo "   (no csrf-token marker found)"

echo "== [2] GET /rest/system/version WITHOUT key"
run_case version-nokey "https://$GUI_ADDR/rest/system/version"

echo "== [3] GUI session flow: CSRF cookie from / (the engine's own login mechanism)"
CJ="$LAB/cookies.txt"
curl -sk -c "$CJ" -o /dev/null "https://$GUI_ADDR/"
# The engine (lib/api/api_csrf.go) issues cookie `CSRF-Token-<unique>` and
# expects the SAME token back in header `X-CSRF-Token-<unique>` — the GUI
# JavaScript derives the suffix from the cookie name at runtime.
PAIR=$(awk '$6 ~ /^CSRF-Token-/ {name=$6; val=$7} END {sub(/^CSRF-Token-/, "", name); print name" "val}' "$CJ" | tail -1)
CSRF_ID=${PAIR%% *}
CSRF=${PAIR##* }
echo "   csrf cookie present: $([ -n "$CSRF" ] && echo yes || echo NO) (instance suffix present: $([ -n "$CSRF_ID" ] && echo yes || echo NO))"
run_case version-csrf -b "$CJ" -H "X-CSRF-Token-$CSRF_ID: $CSRF" "https://$GUI_ADDR/rest/system/version"

echo "== [4] GET /rest/noauth/health (watchdog endpoint)"
run_case health "https://$GUI_ADDR/rest/noauth/health"

echo "== [5] GUI asset sanity: the served HTML references the GUI app bundle"
rg -c 'syncthing' "$REPORT_DIR/webgui-root.out" || true

echo "== done; captures in $REPORT_DIR"
