# REST Verification Matrix — engine v2.1.6 (pinned)

**Executed:** 2026-10-11 on the build host, against the real pinned engine (`v2.1.6` @ commit `4461a1ce354d3990660966ad70176e00246adb61`) built for the host platform (linux-amd64, Go 1.27.1) — the same commit shipped in the APK for Android.
**Raw log:** build-environment `logs/verify-results.txt`; this summary is contract evidence for decision D1 ("verify REST API and runtime behavior with v2 before relying on them").

| # | Check | Result | Consequence for the app |
|---|---|---|---|
| 1 | `syncthing generate --home=<dir>` creates `config.xml` + `cert.pem` + `key.pem` | ✅ exit 0, files present | Bootstrap command shape (v2 subcommand style) |
| 2 | Default GUI config | `127.0.0.1:8384`, apikey 32 chars | REST base URL default |
| 3 | `--device-id` CLI flag | ❌ `unknown flag` (exit 80) | **v1 bootstrap path is gone**; device ID read from REST `myID` |
| 4 | `/rest/noauth/health` (no auth) | ✅ 200 `{"status":"OK"}` | Liveness poll gate for ACTIVE state |
| 5 | `/rest/system/ping` without API key | ✅ **403** (v1 returned 401) | Client treats 401 **and** 403 as auth failure |
| 6 | `/rest/system/ping` with `X-API-Key` | ✅ 200 `{"ping":"pong"}` | Auth mechanism confirmed |
| 7 | `/rest/system/version` with key | ✅ full version JSON (`v2.1.6 "Hafnium Hornet"`) | Version display |
| 8 | `/rest/system/status` with key | ✅ contains `myID` (valid device-ID format) | Device-ID source in v2 |
| 9 | `/rest/config` with key | ✅ config JSON (`version: 52`, devices[0].deviceID) | Modern config API available |
| 10 | Legacy `/rest/system/config` | ✅ 200 (alias retained in v2.1.6) | Upstream client endpoints still resolve; we still use modern `/rest/config` |
| 11 | `/rest/db/status?folder=default` | 404 (folder not configured) | Re-verify with a real configured folder in M2 |
| 12 | SIGINT stop | ✅ exit code **0**, clean shutdown logged | Stop-path exit semantics |
| 13 | SIGTERM stop (`kill -TERM`) | ✅ exit code **0** | Justifies `Process.destroy()` as primary stop (upstream used SIGINT first) |
| 14 | Restart after stop | ✅ health OK again, `config.xml`/keys unchanged | Config preserved across restarts (D1) |
| 15 | Android-parity env (`STNOUPGRADE=1`, `STMONITORED=1`, `STHASHING=minio`) | ✅ engine starts normally | Environment proven |
| 16 | Exit codes 0/137/1/3 mapping (upstream `SyncthingRunnable`) | 0 confirmed live; 137/1/3 semantics kept from upstream source + unit-tested | Exit-code state machine |

**Known gaps (honest):** migration of an existing v1.x config/database (leveldb→sqlite) was **not** exercised — the pinned engine's fresh-generate path was. Per D1, importing existing configurations from the discontinued app is explicit, tested work scheduled as a dedicated task, not silent behavior.

---

# M2 Addendum — dashboard endpoint verification (2026-10-12)

Executed against the same pinned engine (v2.1.6 @ commit `4461a1ce…`, host
linux-amd64 build of the exact shipped commit). Two phases: single-engine
fixture capture, then a **two-engine pairing run** — both engines on one
host, paired over the modern REST config API, one shared folder, one real
file synced end-to-end. Raw responses are committed as test fixtures
(`test/fixtures/m2-*.json`) and the Dart parser tests read those exact files.

| # | Check | Result | Consequence for the app |
|---|---|---|---|
| 17 | `PUT /rest/config/folders/vx` (create folder, modern config API) | ✅ HTTP 200, applied live (no restart required) | Config-API write semantics proven early (folder/device CRUD is M3 scope) |
| 18 | `GET /rest/db/status?folder=vx` with a real configured folder | ✅ full shape: `state`/`stateChanged`, `global*/local*/need*` counters, `pullErrors`, `invalid`, `error` | Closes M1 row 11; FolderStatus model + dashboard folder cards |
| 19 | `GET /rest/system/connections` | ✅ `{connections:{id:{connected,address,clientVersion,crypto,inBytesTotal,outBytesTotal,isLocal,paused,primary,startedAt,type}}, total:{at,inBytesTotal,outBytesTotal}}` | **v2.1.6 removed the v1-era `inBytesRate`/`outBytesRate` fields** — the app computes rates from byte-total deltas between consecutive polls (DashboardController) |
| 20 | `GET /rest/events?since=…&limit=…&timeout=…` | ✅ array of `{id, globalID, time, type, data}`; empty array on timeout; ids monotonic | Events long-poll drives the activity feed; last id reused as `since` |
| 21 | Two-engine pairing end-to-end | ✅ paired via `PUT /rest/config/devices`; shared folder on both; real 39-byte file synced to the peer (`db/status`: idle, needBytes 0); connection entry `connected=true`, `clientVersion v2.1.6` | The whole dashboard data path verified against real sync traffic, not empty shapes |
| 22 | GUI scheme behavior (fresh config, `<gui tls="false">`) | ✅ engine serves BOTH http and https on the GUI port (scheme auto-detect; log advertises `http://`) | The app keeps its `https://` + pinned-cert model; unchanged on default configs |
| 23 | `SOURCE_DATE_EPOCH=0` rebuild reproducibility (engine) | ✅ x86 rebuild byte-identical (`68893bde…`) | Engine builds are reproducible on the pinned toolchain (same machine + fixed toolchain versions) |

**Known gaps (honest):** per-device rate fields cannot be exercised against a
device beyond the localhost pairing (no second network on the build host); the
connected-device fixture shape comes from the real localhost peer. v1.x
config/database migration remains deferred (M1 note unchanged).

---

# M3 Addendum — config CRUD + pairing endpoint verification (2026-10-13)

Executed against the same pinned engine (v2.1.6 @ `4461a1ce…`, host
linux-amd64 build of the exact shipped commit). Two scripts, both committed
under `scripts/` for reproducibility:

* `scripts/rest_verify_m3.sh` — every endpoint the CRUD UI calls, including
  the negative cases (raw capture: build-environment
  `logs/rest-verify-results.txt`).
* `scripts/pairing_e2e.sh` — a full two-engine pairing lifecycle on one host:
  device offer → pending maps → accept via config API → **real file synced
  end-to-end** → second folder offer → dismiss (raw capture:
  `logs/pairing-e2e.txt`).
* `scripts/listen_addr_experiment.sh` — the 150 s event-stream observation
  that explains the "listen address changes every ~10 seconds" observation
  (raw capture: `logs/listen-events.jsonl`).

| # | Check | Result | Consequence for the app |
|---|---|---|---|
| 24 | `GET /rest/config/folders` / `devices` | ✅ 200 list (empty `[]` on fresh config) | Existing read path unchanged |
| 25 | `POST /rest/config/folders` | ✅ 200, **empty body**; upsert by `id`; the engine merges the payload over its default-folder base and ALWAYS re-adds the local device to `devices` | Create flow sends only the fields it manages; the UI treats `devices` as "self + shared partners" |
| 26 | `PATCH /rest/config/folders/{id}` | ✅ 200; partial update (provided fields overwrite, rest preserved); applied live (`requiresRestart=false`) | Edit/pause/share flows use PATCH |
| 27 | `DELETE /rest/config/folders/{id}` | ✅ 200; subsequent GET → 404 `No folder with given ID` | Remove flow; files on disk are KEPT (engine default) — dialog wording reflects this |
| 28 | `POST /rest/config/folders` with empty path | ✅ **500** with plain-text body `folder "bad-folder": folder has empty path` | Error bodies are plain text; client surfaces them verbatim (`RestStatusFailure`) |
| 29 | `POST /rest/config/devices` | ✅ 200 (empty body); hand-mangled device IDs → **400** `device ID invalid: incorrect length` | Client validates IDs locally with a faithful port of the engine's Luhn-mod-32 check (`lib/engine/device_id.dart`) AND the engine re-validates |
| 30 | `PATCH /rest/config/devices/{id}` / `DELETE …/{id}` | ✅ 200 both | Device edit/remove flows |
| 31 | `GET /rest/cluster/pending/devices` | ✅ `map[deviceID] → {time, name, address}`; `{}` when none | Pairing inbox (verified populated by a real unknown-device hello) |
| 32 | `GET /rest/cluster/pending/folders` | ✅ `map[folderID] → {offeredBy: {deviceID → {time, label, receiveEncrypted, remoteEncrypted}}}`; offers appear only AFTER the offering device is accepted | Folder-offer inbox; the UI re-polls after accepting a device |
| 33 | `DELETE /rest/cluster/pending/devices?device=…` and `DELETE /rest/cluster/pending/folders?folder=…&device=…` | ✅ 200; entries leave the pending maps | Ignore flows |
| 34 | `GET /rest/config/restart-required` | ✅ `{requiresRestart: bool}`; folder/device CRUD returned `false` (live apply) | Banner only when the engine actually requires a restart |
| 35 | `POST /rest/system/restart` | ✅ accepted; engine exits with its restart exit code and the supervisor relaunches | Restart action goes through the engine's own endpoint |
| 36 | Pairing E2E (two engines, one host) | ✅ pending device offer → accept → pending folder offer → accept → `hello.txt` synced byte-for-byte; dismiss removes the offer | The exact call sequence the M3 UI implements |
| 37 | Listen-address event cadence | ✅ engine v2.1.6 emits `ListenAddressesChanged` when a listener's resolved set changes; the relay-pool listener re-checks its joined relay **every 10 s** (upstream `lib/connections/relay_listen.go`, `time.After(10 * time.Second)`) | Upstream-normal behavior (VPN/relay churn amplifies it on phones); UI now shows WHICH listener resolved and collapses repeats with a truthful ×N counter |

**Known gaps (honest):** pending-device/folder offers were exercised between
two host engines; on-device behavior with real phones (LAN discovery reachability,
Android Doze effects) is part of the on-device checklist. QR *scanning*
(camera) is NOT in M3 — QR *display* of the local ID is.

---

# M4 Addendum — files & sync operations (2026-10-13)

Executed against the same pinned engine (v2.1.6 @ commit `4461a1ce…`, host
linux-amd64 build of the exact shipped commit — rebuilt in a fresh environment
and pinned by the same tag/commit verification). Three scripted runs:
`scripts/rest_verify_m4.sh` (two paired engines, full lifecycle),
`rest_verify_m4b.sh` (settled-index characterization + deterministic
conflict), `rest_verify_m4c.sh` (race-free error injection). Raw responses
are committed as `test/fixtures/m4-*.json`; transcripts in
`logs/rest-verify-m4*.txt`.

| # | Check | Result | Consequence for the app |
|---|---|---|---|
| 38 | `GET /rest/db/browse?folder=…` (settled index) | ✅ 200, **nested tree**: `[{name, modTime, size, type, children?}]`, type enum `FILE_INFO_TYPE_FILE/DIRECTORY` | The Files tab renders top-level entries and navigates on directory tap |
| 39 | `prefix` semantics | ✅ the engine appends the trailing `/` itself: `prefix=docs` and `prefix=docs/` are equivalent; a **leading slash returns `[]`** | The client never sends a leading slash; prefix = path segments joined by `/` |
| 40 | `levels=1` / `dirsonly=true` | ✅ both honored; `levels=1` returns the listing plus one attached child level | Bounded responses; the UI renders only the top level of each response |
| 41 | `browse` on unknown folder | ✅ **500** plain text `no such folder` | Surfaced verbatim (`RestStatusFailure` carries the body) |
| 42 | Global-index lag | ⚠️ verified: the global set used by browse/file can lag on-disk changes by **2–10 s** (watcher → global-set propagation); run 1 additionally showed a longer gap right after first sync | An empty listing is NEVER shown as "folder is empty" — the Files tab says "the engine reports no entries yet… the index can take a few seconds" with Refresh |
| 43 | `GET /rest/db/file?folder=…&file=…` | ✅ 200 `{global: FileInfo, local: FileInfo, availability: [{id, fromTemporary}]}` (verified keys incl. deleted/ignored/invalid, size, modified, modifiedBy, numBlocks, sequence) | Per-file detail sheet (global vs local version, sync state, availability) |
| 44 | `db/file` on a missing file | ✅ **404** plain text `No such object in the index` | `_getJson` now surfaces plain-text error bodies verbatim (M4 change) |
| 45 | `GET /rest/db/completion?device=…&folder=…` | ✅ `{completion: 100, globalBytes, globalItems, needBytes, needDeletes, needItems, remoteState: "unknown", sequence}` for a fully-synced peer | Completion semantics: how much of the folder THE GIVEN DEVICE has |
| 46 | `GET/POST /rest/db/ignores?folder=…` | ✅ GET `{ignore: [...] \| null, expanded: [...] \| null, error: null}` (nulls when no `.stignore` exists); POST `{"ignore": [...]}` → 200; **E2E**: after POST + rescan, `*.tmp` files stopped syncing and `!keep.tmp` still synced; comment (`#`) lines are preserved verbatim; `expanded` is the engine's derived pattern set | The ignore editor saves the user's lines verbatim, re-reads what the engine stored, and can display the engine-expanded set read-only |
| 47 | `POST /rest/db/scan?folder=…[&sub=…]` | ✅ 200 both forms; the scan itself runs asynchronously | "Rescan accepted…" wording; listing is refreshed after acceptance |
| 48 | `POST /rest/db/override?folder=…` (send-only with local change) | ✅ 200 **immediately, execution async** (pinned source: `go m.Override(folder)`); **E2E**: the peer received the overridden content | The dialog states what an override does; the result says "requested — the engine is publishing", never "done" |
| 49 | `POST /rest/db/revert?folder=…` (receive-only with local change) | ✅ 200 + async; **E2E**: `receiveOnlyChangedFiles` was 1 with a local edit and **0 after the revert**; the local-only file was gone | The controller observes the verified counter (bounded wait) and reports observed completion vs still-running |
| 50 | `GET /rest/folder/errors?folder=…` | ✅ `{folder, errors: null \| [{path, error}], page, perpage}` — `errors` is **null** (not `[]`) when there are none; unknown folder → 404 `no such folder` | Parser handles null/absent/entries; the panel says errors clear when the affected file syncs successfully |
| 51 | Live per-file pull-error entry capture | ⚠️ **not achieved on the build host** (honest): (a) chmod-555 dir injection lost a timing race — the pull completed before the perms dropped; (b) a directory where a file must land is NOT a pull error — the engine auto-resolves the type conflict into a `*.sync-conflict-…` copy (captured in `logs/m4b-b.log`); (c) a race-free pause→index→555→resume run still synced (write landed despite read-only dir). The entry contract is taken from the pinned source's Go struct `FileError{Path string json:"path"; Err string json:"error"}` (`folder_sendrecv.go`) | Parser is defensive (path/error default to empty strings, never fabricated text); on-device testing can confirm rendering with real-world error text |
| 52 | Conflict visibility | ✅ a `*.sync-conflict-…` file lists in `browse` as a normal FILE and `/rest/db/file` answers for it; the engine ALSO auto-generates conflict copies on pull conflicts (name pattern verified live: `blocked.sync-conflict-20261013-072242-NMXIKVB.txt`) | Conflicts banner counts engine-flagged entries; the filter shows only conflict copies; the detail sheet explains what a conflict copy is |

**Known gaps (honest):** `remoteState: "unknown"` semantics and
completion-100-with-globalBytes-0 (empty folder) come from the captured
payloads and are displayed as-is, not interpreted. On-device QR scanning
(camera hardware, permission flow) and real pull-error rendering are part of
the on-device checklist.

---

# M5 Web GUI verification (2026-10-13) — decision D19

Executed against a fresh host build of the pinned engine
(syncthing **v2.1.6**, commit `4461a1ce354d3990660966ad70176e00246adb61`,
`go run build.go -no-upgrade`, linux-amd64) — the same commit shipped in
`jniLibs`. Script: `scripts/webgui_verify_m5.sh`; raw captures:
`dist/milestone-5/reports/webgui-*.out|.err` + transcript.

| # | Case | Result | Consequence for the app |
|---|------|--------|------------------------|
| W1 | `GET https://127.0.0.1:8384/` (browser session, no API key) | ✅ **200**, full GUI HTML (MPL-2.0 header, engine web app) | The external-browser action (Settings → Web GUI) works against the engine's own session model — no key needs to be embedded anywhere |
| W2 | `GET /rest/system/version` without credentials | ✅ **403 "CSRF Error"** | The REST API stays protected for non-browser callers; the GUI page itself is not the API |
| W3 | Browser session flow: `GET /` → cookie `CSRF-Token-<unique>` → `GET /rest/system/version` with header `X-CSRF-Token-<unique>` | ✅ **200** version JSON | Verified the engine's own login mechanism (`lib/api/api_csrf.go`: cookie name carries a per-instance suffix; the header must carry the SAME suffix). A real browser does exactly this; the app never needs the API key for the Web GUI |
| W4 | `GET /rest/noauth/health` | ✅ **200** `{"status":"OK"}` | Same endpoint the M5 watchdog probes (30 s cadence, cert-pinned) |

Additional design rules verified in this milestone (D19): the GUI URL is
built from the engine config with wildcard binds rewritten to `127.0.0.1`
(loopback only — `WebGuiUrls`, unit tested), the API key is never part of
any URL, and the browser's self-signed-certificate warning is expected and
explained in the app's confirmation dialog (the app's own REST path pins the
exact certificate — D7 model unchanged).

**Watchdog note (D18):** `healthOnce` reuses the noauth health endpoint with
the engine certificate pinned, 3 s timeouts; the auto-restart decision table
is unit tested (`WatchdogPolicyTest`).

# v1.16.0 connections verification (2026-10-29)

Executed against the pinned engine **v2.1.7** host build
(`/tmp/my-project/upstream/syncthing/syncthing`, same source pin as the
shipped jniLibs binaries). Script:
`scripts/rest_verify_connections_v1160.sh`; transcript:
`/tmp/my-project/logs/verify-connections-v1160.log`. **8/8 PASS.**

Paired A+B over loopback (direct TCP, relays/announcement disabled), shared
folder to force a real connection, then `GET /rest/system/connections` on
both sides:

| # | Case | Result | Consequence for the app |
|---|------|--------|-------------------------|
| C1 | Envelope | ✅ 200 `{connections, total}` | `ConnectionsSnapshot` shape unchanged in v2.1.7 |
| C2 | A's entry for B | ✅ `connected=true` | Live connection state drives the badge |
| C3 | A→B `type` | ✅ `tcp-client` (matches `^tcp-(client\|server)$`) | `ConnectionKind.direct` rule (`tcp*`/`quic*`) engine-verified |
| C4 | `address` | ✅ `127.0.0.1:23003` (the loopback peer endpoint) | The card's "via <address>" line shows the real transport endpoint; for relayed peers the m2 paired-session fixture captured `relay-server` + the relay's `host:22067` |
| C5 | `clientVersion` | ✅ `v2.1.7` | Peer engine version on the device card is real engine output |
| C6 | Shape keys | ✅ `crypto, primary, isLocal, at, startedAt` all present | Model fields stay honest; no rate fields in v2 (byte totals only) |
| C7 | B→A `type` | ✅ `tcp-server` (complementary) | Dialer/listener roles both classify `direct` |

Classifier contract after this run: `relay* → relay`, `tcp*/quic* → direct`,
anything else → `unknown` (rendered as nothing — never a guess). Unit tests:
`test/v1160_features_test.dart`; widget wiring: `test/widget/v1160_widgets_test.dart`.
