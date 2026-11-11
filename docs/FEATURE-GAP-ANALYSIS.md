# Feature Gap Analysis — Syncthing Flow vs the official Syncthing surface

**Scope:** whole-app gap map with a devices-section deep dive (owner question: "we built out folders but not devices — does devices actually need work?").
**Method:** static audit of `lib/` at v1.18.1+32 (commit e292f8d) + **live REST verification against the pinned engine v2.1.7** (official linux-amd64 release asset, host build) following the D8 honesty discipline. Every claim below is code-referenced or engine-proven; nothing is asserted from memory of v1-era semantics.

---

## 1. Devices section — inventory (what already exists)

| Capability | Status | Evidence |
|---|---|---|
| Add/edit/remove device, full CRUD | ✔ | `devices_screen.dart` (`_DeviceFormSheet`, `_removeDevice`), `rest_client.dart:331-348` |
| Device ID form validation (canonical form, inline errors) | ✔ | `devices_screen.dart:739-748`, `engine/device_id.dart` |
| Camera QR scan for device ID | ✔ | `devices_screen.dart:753-758`, `qr_scanner_screen.dart` (`mobile_scanner`) |
| Local device card: QR display + system share sheet | ✔ | `devices_screen.dart:359-502` (`_LocalDeviceCard`, `QrCodeView`, pure-Dart `qr` painter) |
| **Incoming pairing requests** (accept/ignore, badge count) | ✔ | `devices_screen.dart:302-316, 529-580` (`_PairingCard`, `pendingDevices`) |
| Edit form: addresses, compression (metadata/all/off), introducer, auto-accept folders | ✔ | `devices_screen.dart:692-975` |
| Per-device send/recv bandwidth caps (v1.17.0, engine-verified) | ✔ | `devices_screen.dart:700-772`, `sync_models.dart:572-573` |
| Per-device pause/resume + pause-all/resume-all (self excluded) | ✔ | `devices_screen.dart:79-129, 207-228` |
| Connection status, address, client version on card | ✔ | `devices_screen.dart:582-680` (`DeviceConnection` from `/rest/system/connections`) |
| Pending-folder offers surfaced in Folders (accept prefills form / dismiss) | ✔ | `folders_screen.dart:207, 322-333, 395, 513-562` |

**Verdict on the owner's hypothesis:** half right. Folders did get the richer feature work (advanced options, ignore presets, versioning editor), but the devices section is *not* thin — it covers pairing, CRUD, throttling, pausing and pending requests. Its remaining issues are one real defect (§2) and a handful of small field-level gaps (§4), not a missing feature area.

## 2. Verified defect F1 — pause/resume wipes per-device bandwidth caps

The pause paths rebuild `DeviceConfig` without `maxSendKbps`/`maxRecvKbps` (constructor defaults `0`), and `toPatchJson()` always serializes both fields:

- Affected call sites: `devices_screen.dart:213-222` (`_togglePause`), `devices_screen.dart:98-107` (`_setAllDevicesPaused`). The edit form path is unaffected (`devices_screen.dart:807-808` carries the values).
- Serialization: `sync_models.dart:634-644` (`toPatchJson` unconditionally includes both caps).

**Live-proven on the pinned engine v2.1.7** (host build, isolated config, discovery/relays off):

```
POST /rest/config/devices (maxSendKbps=1234, maxRecvKbps=5678) -> 200
  engine log: Device is rate limited (send="limit is 1234 KiB/s" recv="limit is 5678 KiB/s")
GET  -> maxSendKbps=1234 maxRecvKbps=5678 paused=False
PATCH with the app's exact pause payload (caps omitted -> 0/0) -> 200
  engine log: Device is rate limited (send="is unlimited" recv="is unlimited")
GET  -> maxSendKbps=0 maxRecvKbps=0 paused=True          <-- caps silently wiped
PATCH carrying caps alongside paused:true               -> 200
GET  -> maxSendKbps=1234 maxRecvKbps=5678 paused=True    <-- fix preserves caps
```

**User impact:** set caps → pause a device (e.g. overnight on metered data) → resume → caps silently reset to unlimited.
**Resolution (v1.19.0+33):** fixed via `DeviceConfig.copyWith` — both pause call sites now carry every field (caps, allowedNetworks, untrusted); regression-tested.

## 3. Verified non-gap — "persistent ignore" is impossible on engine v2

Static reading suggested a gap: dismissing a pending pairing only DELETEs `/rest/cluster/pending/devices`, while v1 had a persistent `/rest/config/ignored-devices` surface. **Live verification on v2.1.7 refutes the gap:**

| Probe | Result |
|---|---|
| `GET /rest/config/ignored-devices` | **404** (endpoint removed in v2) |
| `GET /rest/config/ignored-folders` | **404** |
| `GET /rest/config` top-level keys | `defaults, devices, folders, gui, ldap, options, remoteIgnoredDevices, version` — the legacy field survives **read-only** |
| `PATCH /rest/config` with `remoteIgnoredDevices` | **405** (whole-config PATCH not allowed) |
| `PUT /rest/config` carrying `remoteIgnoredDevices` | 200 but the field is **silently dropped** on write |

So on the pinned engine, DELETE-pending is the *only* dismissal semantics available to any client, Web GUI included; a dismissed request may re-appear while the remote keeps proposing — an engine-level v2 limitation, not an app gap. The app's implementation is correct as-is.

## 4. Remaining true gaps (ranked; all small)

1. **Per-device `allowedNetworks`** — present in v2 config (`devices[]`), valuable for strict LAN-only per device. **Done in v1.19.0+33** (model + form, live-verified).
2. **Per-device `untrusted`** — present in v2 config; niche but relevant for privacy-conscious setups. **Done in v1.19.0+33** (model + form).
3. **New-device/new-folder defaults** (`/rest/config/defaults`) — v2 templates for future creations; the app hard-codes form defaults (`'dynamic'`, `'metadata'`). Nice-to-have.
4. **Usage-reporting consent** — the app never surfaces `options.urAccepted` (engine default stays `-1`, reporting off). **Recorded as a decided non-feature in DECISIONS D33 (2026-11-07)**; the raw-JSON options editor remains the escape hatch.
5. **Niche device fields** (`group`, `introducedBy`, `skipIntroductionRemovals`, `remoteGUIPort`, `maxRequestKiB`, `certName`) — exist in v2 config; justified to leave out of the form. No action proposed.

## 5. Folder side — tail confirmed covered

The earlier "folder-side tail" concerns are all already shipped: versioning editor incl. staggered parameter handling (`folders_screen.dart:794-862`), ignore editor (`ignore_editor_screen.dart`, `/rest/db/ignores`), failed-items drill-down (`folder_detail_screen.dart`, `/rest/folder/errors`), override/revert (`/rest/db/override`, `/rest/db/revert`), per-folder advanced options + ignore presets (v1.15.0).

## 6. Recommendation

1. **Now:** fix F1 as v1.18.2 (two-line fix + regression test + gate run). This is the only correctness item found.
2. **Next devices release (e.g. v1.19.0):** `allowedNetworks` + `untrusted` in the device form (small, engine-verified fields); decide to *record* usage-reporting silence as an owner ruling (DECISIONS entry) so it is never treated as an accidental omission.
3. **Desktop (post-v1.19):** unaffected by §2 once fixed; device-level `addresses`/`allowedNetworks` support it directly.

## Appendix — verification environment

- Engine: `syncthing-linux-amd64-v2.1.7.tar.gz` official release asset, `v2.1.7 "Hafnium Hornet" go1.27.3`, isolated `--home` configs, GUI bound to `127.0.0.1:18384`, global/local discovery, relays and NAT disabled for the probe; second generated instance supplied a syntactically real device ID; all probe state under `/tmp` and destroyed afterwards.
- Probe scripts: `scripts/verify_device_gaps.py`, `scripts/run_verify_device_gaps.sh` (sandbox-local, not part of the app build).
- Static evidence paths are at commit `e292f8d` (`v1.18.1+32`).

## Post-release addendum (v1.19.0+33, 2026-11-07)

A device-reported regression found after this audit belongs to the same
"devices section honesty" theme and shipped with the fixes above: with the
app lock enabled, backgrounding the app unmounted the whole navigator
(the lock gate swapped itself in place of the child) and the remounted
bootstrap skipped the engine's REST handshake, so a running engine showed
as stopped with empty Devices/Folders. The gate is now an overlay (the
navigator never unmounts) and the bootstrap state pull drives the same
handshake as a stream transition. See `assets/CHANGELOG.md` v1.19.0+33.
