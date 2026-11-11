# Milestone Plan v2 — five delivery milestones (ratified 2026-10-11)

Directive: keep a five-milestone delivery plan; every milestone ships its own APK + source ZIP + checksums + changelog + test report + build docs. Original proposal M0–M5 renumbered (mapping in `DECISIONS.md`). Never start the next milestone before the current gate is assessed.

---

## M1 — Engine integration proof (DELIVERED v1.0.0+1)
**Goal:** prove against the real engine — no mocks in production paths — that Syncthing v2.1.6 can start under app control, expose version + device ID, authenticate REST requests, and stop/restart safely, with existing data/config preserved.

Scope:
1. Toolchain bring-up in the build environment (JDK 17, Go 1.27.1, Android SDK, NDK 30.0.16248370, Flutter 3.47.7) — compatibility-checked before adoption.
2. Engine pinned: tag `v2.1.6`, provenance recorded (commit, toolchains, build command, per-ABI SHA-256).
3. **Host verification matrix** (on the build host, real binary): generate config → start → liveness endpoint → auth negative (no key) / positive (X-API-Key) → version → device ID (`myID`) → graceful SIGINT stop → exit-code observation. Executed on a linux-amd64 build of the *same commit*; results in `docs/REST-VERIFICATION.md`.
4. Android build of engine: `arm64-v8a` + `x86_64` (fork-proven recipe: CGO_ENABLED=1, NDK API-23 clang, `-checklinkname=0`), packaged as `jniLibs/<abi>/libsyncthing.so`. armeabi-v7a/x86 deferred to M2 (documented).
5. Kotlin host (clean-room, upstream-referenced): `EngineProcess` (launch/env/exit-code semantics), `EngineService` (foreground, `specialUse` type), bridge (MethodChannel control + state/log EventChannels), config bootstrap (`-generate` only when `config.xml` absent; never overwrite), SIGINT→SIGKILL stop, exit codes 0/137 clean · 1/3 restart · else ERROR.
6. Flutter M1 UI (Material 3, original branding per D6): engine state, version, device ID, REST auth indicator, start/stop/restart, live engine log console, loading/empty/error states, semantic labels.
7. Tests: Dart unit (REST client auth/timeout/malformed/pin-check), Dart widget (status states), Kotlin unit (exit-code mapping, env builder, PID-scan parsing). Static analysis + lint.
8. Release gate: debug APK (arm64+x86_64), source ZIP, SHA-256SUMS, CHANGELOG, TEST-REPORT (passed/failed/skipped/**blocked**), BUILD-AND-INSTALL with the device checklist (D8).

**Blocked-on-host items (declared up front):** on-device install/start/sync/reboot verification (no KVM/device here) → the checklist in `BUILD-AND-INSTALL.md` executes on the device.

## M2 — Core dashboard & lifecycle (DELIVERED v1.1.0+8; restart-notification fix in v1.0.5+7)
Live folder/device status via `/rest/db/status` + `/rest/system/connections` + events long-poll (endpoint set verified in M1 against pinned engine); first-run onboarding + POST_NOTIFICATIONS runtime flow hardening; richer notifications; remaining ABIs (armeabi-v7a, x86); settings skeleton; widget/unit tests for live states.

## M3 — Configuration CRUD & pairing (SAF per D4) (DELIVERED v1.2.0+9)
Shipped: folder CRUD (add/edit/remove/share/pause) via the verified modern config API; device CRUD (add/edit/remove/pause) with offline device-ID validation (Luhn-mod-32 port) + engine re-validation; pending pairing inbox (accept/ignore device + folder offers, E2E-verified); SAF folder picker with real-path resolution + persisted grants (D14); All-Files-Access flow + zero-permission app-storage option; local device ID card with QR + share sheet; activity-feed event collapsing (D16). NOT in M3 (honest): QR camera scanning (D15, deferred to M4), ignore-pattern editor and config import/export (moved to M4/M5 scope).

## M4 — Files & sync operations (DELIVERED v1.3.0+10)
File browser (`/rest/db/browse`), per-folder progress/completion, override/revert, rescan, full ignore-pattern editor, conflicts visibility, folder errors (`/rest/folder/errors`).

## M5 — Background hardening, polish & release pipeline (v1.4.0+11 — core shipped; store-facing gates OPEN, release deliberately held)
Shipped (M5 scope): background hardening per D18 (service-owned engine resume on sticky restart/boot/app-update, 30 s health watchdog with bounded auto-restart, persisted run intent, truthful notification), battery-optimization exemption flow, Web-GUI-in-browser action (verified against the real engine, D19), configuration export/import with inspect-first confirmation + rollback (D20), and the UX restructure — Files tab removed, per-folder file browsing with per-file detail (D21). Not in this delivery (deliberate — a UX-polish pass was planned before any release): run conditions (Wi-Fi/charging — no SSID per D4), a11y/i18n pass, signing documentation, distribution-channel doc (D5), targetSdk-35 gate (D3), FGS compliance matrix Android 6→15. These are listed in the project chronicle's "what remains" section; no external release was made for v1.4.0+11.

## M6 — "For everyone" UX, Node Ring identity, HugeIcons (DELIVERED v1.5.0+12, 2026-10-14)
- Decisions executed: D22 rename (Syncthing Flow), D23 appearance
  system (Theme + Colors dropdowns, 8 palettes, Flow tokens verbatim),
  D24 launcher-icon switcher (default dark), D25 FILTERED overflow mode,
  D26 identity aligned to the Node Ring azure, D27 HugeIcons migration.
- Node Ring living mark implemented per spec Rev 07 (model motion table,
  manual dash flow, pings, scan sweep, reduced-motion) + launcher icons in
  two finishes (adaptive + monochrome + legacy) + 4-tab shell wiring in the
  previously-orphaned Folders/Devices screens + hero Home + Diagnostics +
  Troubleshoot screens.
- Release: APK 74.5 MB (3 ABIs), forensics + dex wiring gate PASS. Packaged
  in download/syncthing-modern-milestone-6/. Device checklist in
  BUILD-AND-INSTALL.md.

## M7 — One-page Home, ring performance, self-device fixes (DELIVERED v1.6.0+13, 2026-10-14)
- UX round from v1.5.0+12 device feedback; no engine/Kotlin changes.
- Fixed: Node Ring repaints every frame now (ticker-driven repaint signal +
  RepaintBoundary) instead of jumping at the 3 s poll cadence; uptime
  interpolates every second with tabular figures (rebases on each snapshot);
  self device excluded from the living mark registry AND from "Known
  devices" (self = hub, only in the This-device card); brand ring inset.
- Home is ONE page: no bottom NavigationBar, no folder/device panels, no
  version line; brand header (mini mark + centered app name), mark at 82%
  width, one-row transfer panel (DOWNLOAD/UPLOAD/UPTIME, rate over total,
  100% safe width), Start/Stop/Restart pinned above the system nav bar.
- App bar carries navigation: Folders, Devices, QR sheet, Recent-activity
  sheet, Connection-details panel, Settings. Folders screen cards are
  full-featured live listings (status badge, size, file count, to-sync,
  progress bar, pull errors).
- Release: APK 74.5 MB (3 ABIs), forensics + dex wiring gate PASS; Dart
  180/180, analyze clean, Kotlin 59/59, lint 0 errors. Packaged in
  download/syncthing-modern-milestone-7/.

## M8 — Navigation shell returns, flush one-color screen, Onest type, directional ring (DELIVERED v1.7.0+14, 2026-10-14)
- Second UX round, correcting/extending the v1.6.0 one-pager; no
  engine/Kotlin code changes (res + Dart only).
- Bottom NavigationBar RESTORED (Home / Folders / Devices / Settings,
  build-12 four-option layout) over an IndexedStack (scroll positions and
  live refresh preserved) — with NO background of its own (transparent
  Material-3 navbar, icons only).
- Android system navigation bar (back/home/recent) matches the app: fully
  transparent status + system navigation bars over the app background
  (edge-to-edge, `systemNavigationBarContrastEnforced=false`, scrim-free
  launch themes incl. values-v29/values-night-v29 overlays). This is the
  Android-15+ future-proof path (per-app navbar colors removed in
  targetSdk 35); no deprecated color setters anywhere.
- Home top bar: app name LEFT (no icon; the ONLY place the name appears —
  the duplicate brand header is gone), QR · Recent activity · Connection
  details · Rescan-all-folders as icon actions; brand title Onest 600.
- Connection details opens as a BOTTOM SHEET (like QR/recent activity) —
  nothing on the page is ever pushed down (no-layout-shift rule).
- Engine read errors ("cannot reach engine: Broken pipe" while the engine
  restarts) moved OUT of the transfer panel into a FIXED-HEIGHT slot ABOVE
  it — appear/disappear moves nothing.
- Transfer panel: no background, one row, 100% safe width. QR sheet sizes
  to content (`isScrollControlled`) + per-axis QR cap — Copy/Share always
  visible without scrolling (a device defect).
- Typeface: Onest (Google-Fonts sans, OFL) app-wide; static 400/500/600/700
  bundled for exact weight resolution; brand title w600.
- Living mark: DIRECTIONAL dash flow (upload = hub→bead, download =
  bead→hub, decided by dominant rate or a syncing folder with silent
  rates) and an HONEST per-device progress arc — remote completion from
  /rest/db/completion (upload) or own byte-level completion (download);
  unknown progress draws no arc, a saturated value draws nothing.
- Launcher icon ring inset: adaptive foreground/monochrome scale
  1.08 → 0.75 (beads were at 39.4 dp on the 108 dp canvas — OUTSIDE the
  36 dp visible-mask radius; now 27.4 dp).
- Release: APK 73.1 MB (3 ABIs), libflutter.so M5-exact stripped sizes,
  Onest bundled, aliases + themed layer verified; Dart 184/184, analyze
  clean, Kotlin 59/59, lint 0 errors (21 pre-existing cosmetic warnings).
  Packaged in download/syncthing-modern-milestone-8/.

---

## Release history since M8 (v1.7.0+14)

The milestone-plan era ended at M8; since then the project ships one release
per UX/feature round. Full release notes live in
[`assets/CHANGELOG.md`](../assets/CHANGELOG.md); the release commit subjects:

| Version | Date | Subject |
|---|---|---|
| v1.8.0+15 | 2026-10-15 | UX polish round (Home icons, thousands-grouped file counts in v1.8.1+16) |
| v1.9.0+17 | 2026-10-20 | Native Syncthing settings surface (device name, addresses, limits) |
| v1.10.0+18 | 2026-10-21 | Brand glyph spoke-angle fixes |
| v1.11.0+19 | 2026-10-22 | Always-on run conditions (Wi-Fi-only / charging-only); committed debug keystore for install-base continuity |
| v1.11.1–v1.11.4+20–23 | 2026-10-22/24 | Regression fix train; engine upgraded v2.1.6 → v2.1.7; update checker + diagnostics log copy/save; single-source engine identity |
| v1.12.0+24 | 2026-10-25 | Share-into app (share target) |
| v1.13.0+25 | 2026-10-26 | Share single-instance fix (no second app instance) |
| v1.14.0+26 | 2026-10-27 | Data Safety release — file versioning (simple/trashcan/staggered/external) + conflict resolution (restore/delete, bulk) |
| v1.15.0+27 | 2026-10-28 | Per-folder advanced options + ignore presets + launcher shortcuts |
| v1.16.0+28 | 2026-10-29 | UX fix pack — collapsed Advanced tile, status-bar-safe sheets, two-tier licenses, connection transport badge; first release forensics |
| v1.17.0+29 | 2026-10-30 | Rescan knobs (watcher delay, min free disk), per-device KiB/s caps, always-on Advanced summary, licenses Core header |
| v1.18.0+31 | 2026-10-30 | Phase-R readiness — app lock (device credentials), verbatim licenses header, About rhythm, privacy statement, D30 release-signing rotation, update-feed go-live fixture |
| v1.18.1+32 | 2026-10-31 | Field-fix train — app-lock Settings row wired end-to-end, GUI-access transient-refusal self-heal, Libraries licenses header parallel to Core |
| v1.19.0+33 | 2026-11-07 | Correctness train — app-lock overlay gate + already-running REST handshake (device-reported engine-forgotten bug), pause/resume field preservation (F1), device form allowedNetworks + untrusted (live-verified on v2.1.7), shade UL/DL rates always-on, "Sync engine running" string, D33 usage-reporting ruling |

## Public roadmap (post-v1.18.0)

With v1.18.0+31 the last known feature gap versus the reference clients
closed (app lock). The ladder below is ranked by user impact — it is a
candidate list, not a commitment calendar:

1. **Conflict-resolution UX** — per-file conflict handling exists
   (restore-over-original / delete, bulk delete-all, conflicts filter); the
   differentiating step is a dedicated conflict manager with before/after
   context. Recurring pain point for Android users of the de-facto fork —
   the potential killer differentiator for Flow.
2. **Log-viewer depth** — the engine console has copy/save; filtering, level
   control and a bug-report export bundle are natural extensions.
3. **Run-conditions depth** — global Wi-Fi-only / charging-only exist;
   per D28, per-folder conditions stay rejected. Candidate
   depth: scheduled quiet hours, network-policy profiles.
4. **Observability surface** — recent-changes feed and diagnostics exist;
   transfer-trend graphs are the extension.
5. **Localization breadth** — English and Persian ship; the
   custom-language-map catalog makes community translations cheap to add.

**Explicit non-goals:** chasing one-to-one feature parity with any other
client (the unmodified engine plus the raw-config editor already remove any
capability ceiling); custom in-app PIN storage (the app deliberately stores
no secret of its own — the gate is the device's own screen lock); modifying
the pinned engine.
