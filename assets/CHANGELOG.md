## v1.19.0+33 — 2026-11-07

### Fixed — the app no longer forgets the engine after an unlock
- **Coming back to the app showed the engine as stopped with empty Devices
  and Folders, while the engine was actually running.** With the app lock
  enabled, backgrounding the app swapped the whole navigator out for the
  lock screen; unlocking rebuilt it from scratch, and the rebuilt state
  machine missed the "engine already running" handshake — the REST
  authentication state never reached `authenticated`, so the dashboard and
  both list screens stayed empty. The lock screen is now an overlay: the
  app underneath never rebuilds, and the "already running at startup" path
  performs the same REST handshake as a normal engine transition (this also
  heals the reboot-resume path). Reproduced with a real device report and
  covered by regression tests.

### Fixed — pausing a device no longer erases its limits
- Pausing/resuming a device (or Pause All / Resume All) silently reset its
  transfer caps, allowed networks and trust flag, because the pause action
  rebuilt the device record from defaults. The pause now carries every
  configured value through; regression-tested.

### Added — device form: allowed networks and untrusted flag
- The device form grows the two engine-v2 fields: **allowed networks** (a
  CIDR list restricting where the device may connect from) and the
  **untrusted** flag (its introductions and folder proposals require
  explicit approval). Both are live-verified against the pinned engine
  v2.1.7 and localized (English + Persian).

### Improved — the status notification carries live speeds always
- The notification now shows the UL/DL speed pair whenever a status poll
  has succeeded — including when no folders are configured — instead of
  only alongside the folder count. Values stay honest: nothing is shown
  before the first successful poll.

### Changed — shorter shade text
- "Synchronization engine running" is now "Sync engine running" (Persian
  shortened to match).

### Documented — deliberate non-features
- The app never prompts about usage reporting; the engine's reporting
  stays off unless edited through the raw-config editor (recorded as
  decision D33).

## v1.18.1+32 — 2026-10-30

### Fixed — the app lock is now actually reachable
- **"Require screen unlock" was not there.** The Settings ▸ Security row
  existed in code but was never handed to the screen the shell builds — the
  last wiring hop (Home shell → Settings) was missing, so the row silently
  never rendered on device. Wired through, and a regression test now pumps
  the real shell so the hop cannot be dropped again.

### Improved — the Security panel heals transient engine races
- The "Could not read GUI access state: Cannot reach engine: Connection
  refused" card with its Retry button could appear once in a while and stay
  until a manual retry: the read fired while the engine's Web-GUI listener
  was still coming up and nothing re-read when the engine became reachable.
  The read now self-heals on a bounded 1/3/6-second ladder while the engine
  is starting or active; a stopped engine keeps the honest error card (no
  background retries).

### Changed — parallel licenses headers
- The Libraries page now opens with the same identity header as the Core
  page — "Powered by Syncthing · Built with Flutter" — instead of the
  stock "Powered by Flutter" line, which is hardcoded in the Flutter SDK
  and cannot be changed. The package list renders from the same license
  registry the stock page used, so nothing is lost.

## v1.18.0+31 — 2026-10-30

### New — app lock (device-credential gate)
- Settings ▸ Security gains "Require screen unlock": the app surface locks
  behind the device's own screen lock — a biometric prompt with the device
  PIN/pattern as the fallback. The app stores no secret of its own; a
  device without a screen lock cannot arm the gate (the toggle says so,
  and arming runs one live credential check). Auto-lock is immediate when
  the app is backgrounded; the sync engine keeps running underneath.

### Improved — licenses Core header moved, not restyled
- The Core page opens with the stock license page's identity header,
  verbatim: the app name in the stock headline size, the version line,
  and "Powered by Syncthing · Built with Flutter" in the stock
  "Powered by Flutter" slot — same fonts, same rhythm as the Libraries
  page (an earlier attempt restyled it; that was reverted).
- The About footer's identity lines (tagline, credit, version, engine)
  now carry one even spacing rhythm.

### Fixed — folder Advanced polish
- The explanation lines under Max conflict copies / Watch delay / Min
  free disk wrap to a second line instead of being cut off mid-sentence.
- The Watch delay and Min free disk fields no longer touch the text above
  them.

### Privacy — the public-release statement
- The About footer now states it plainly: no analytics, no telemetry; the
  app contacts api.github.com only when you check for updates; sync
  traffic follows your Syncthing configuration.

### Distribution — new release signing identity
- v1.18.0 is signed with a dedicated release keystore stored outside the
  repository (the v1.11.0-era committed debug keystore guarded a private
  repo; a public repo must not publish its signing key). One-time
  reinstall is required when coming from <= v1.17.0: export the engine
  config backup first, reinstall, then restore — synced files themselves
  are untouched.

## v1.17.0+29 — 2026-10-30

### New — watcher delay and min free disk join Advanced
- Folder forms gain the two remaining rescan knobs: watch delay (seconds
  between a detected change and a rescan, default 10, decimals allowed)
  and min free disk (pause syncing when the folder's free space falls
  below this floor — a value with a % / KiB / MiB / GiB unit dropdown,
  default 1%). Both were live-verified against the pinned v2.1.7 engine
  before the UI was written — including the fact that engine v2 did NOT
  rename these fields, contrary to what the migration chatter suggested.

### New — per-device bandwidth limits
- The device form gains max receive / max send rate fields in KiB/s.
  0 (or an empty field) means unlimited. The caps ride into create and
  PATCH calls and were round-trip verified against the real binary
  (2048/1024 read back verbatim).

### Improved — the Advanced summary line never hides state
- The collapsed Advanced tile now always lists every inner setting with
  its current value, defaults included: "Pull order: Random · Ignore
  permission (off) · Max conflicts (10) · Watch delay (10 s) · Min free
  disk (1 %)". Typing updates the line immediately — the max-conflicts
  field no longer waits for another setting to change before refreshing.

### Fixed — small polish round
- The pull-order dropdown's floating label is no longer clipped by the
  Advanced tile's top edge, and a gap now separates the versioning
  dropdown from the Advanced divider.
- The licenses screen's Core tier opens with a centered header — the app
  name above "Powered by Syncthing · Built with Flutter" (on very narrow
  screens each statement sits on its own centered line, mid-dot dropped).
- The About footer reads: mark, name, tagline, credit line, version.
- Bandwidth labels corrected to KiB/s — the engine's kibibyte convention
  — everywhere, including the global bandwidth settings.

## v1.16.0+28 — 2026-10-29

### New — the folder form gets its Advanced section back (collapsed)
- Pull order, ignore permissions, and max conflict copies now live under
  an expandable "Advanced" tile: the Add Folder flow is short again. The
  tile opens pre-expanded when you edit a folder whose values differ from
  the engine defaults, and the collapsed tile carries a one-line summary
  of the differences — real state is never hidden.

### Fixed — sheets no longer paint under the status bar
- The folder form, the device form, and the file detail sheet now reserve
  the top system inset (the same mechanism the status screen's sheets
  already used). No more titles under the clock on full-height sheets.

### New — a licenses screen that names what the app is made of
- Settings ▸ About ▸ Licenses now opens a two-tier screen: Core cards
  with the full license texts of the Syncthing engine (MPL-2.0), Flutter
  (BSD-3-Clause), and the Go runtime, followed by the standard library
  list one tap below. The About footer gains a compact
  "Powered by Syncthing · Built with Flutter" credit line.

### New — see how each device is connected
- Device cards now show whether the live connection is direct or relayed
  (read from the engine's own connection type), plus the peer's engine
  version — useful when hunting version-mismatch quirks.

## v1.15.0+27 — 2026-10-28

### New — per-folder advanced options
- Every folder gains an Advanced section in its form: pull order (Random,
  Alphabetic, Newest first, Oldest first, Smallest first, Largest first),
  ignore permissions (recommended on Android storage, where permission
  bits are meaningless), and max conflict copies (0 disables conflict
  files entirely, -1 keeps every copy, the engine default is 10). All
  three were verified against the pinned engine binary before the UI was
  written — including a silent rename the engine v2 made to the pull
  order field that older integrations would never have noticed.

### New — ignore-pattern presets
- The ignore editor's quick-add row is joined by three categorized
  preset groups: version control internals (.git/, .svn/, .hg/), temp &
  lock files, and caches. Every preset chip now de-duplicates against
  the active patterns (comments never count) and offers Undo, so
  experimenting costs nothing. Saving still shows exactly what the
  engine stored, as before.

### New — launcher shortcuts
- Long-press the app icon on your home screen or app drawer for three
  new actions: Pause all folders, Resume all folders, and Add folder.
  They work from a cold start too — the app comes up, and a paused
  engine reports honestly instead of pretending; a bulk pause that
  partially fails says exactly how many folders were paused and why.

## v1.14.0+26 — 2026-10-27

### New — folder file versioning (the Data Safety release)
- Folders can now keep safe copies of files that syncing overwrites or
  deletes. Until now such changes were permanent; now you choose what is
  kept. Edit a folder (or create one) and pick a versioning mode: Simple
  (keep N versions), Trash can (deleted files kept for N days), Staggered
  (long-tail retention), or an external command — the same options the
  official Web GUI offers, each one verified against the pinned engine.
- Versioning protects changes ARRIVING from other devices (that is how
  the engine itself is designed); leave a field empty to use the engine
  default.

### New — conflict resolution
- Conflict copies (the ".sync-conflict-" files that two-device edits
  produce) could only be VIEWED until now. Every conflict file in the
  browser now has an actions menu: restore its content over the original
  file, or delete the copy. The conflicts-only view gains a "delete all
  conflict copies" action. Both are confirmed first; deleting a copy
  never touches the original file.

### New — config backup, renamed and dated
- Exported configuration archives are now named
  syncthing-flow-config-v<version>-<date>-<time>.zip (previously
  syncthing-modern-... with only a build number) and the archive's
  manifest says Syncthing Flow. Old exports import unchanged.

### Fixed — cold-start share finishing touches (v1.13.0 follow-up)
- A share into a freshly started (force-stopped) app no longer claims
  "no sync folders yet" when folders exist but the engine is still down:
  the share screen shows your folders from the last run, an honest
  "engine isn't running" banner with a Start button, and imports work
  from the cached list (syncing begins once the engine runs).
- Opening the app from the launcher after a cold share start now lands
  on the main screen instead of showing the share screen as if it were
  the whole app.
- The last residual way to end up with two app instances in the recents
  is gone: every launchable component now shares one task identity, so
  a cold share followed by a launcher tap can no longer fork a second
  task.

## v1.13.0+25 — 2026-10-26

### Fixed — share no longer opens a second app
- Sharing into Syncthing Flow used to spawn a second app instance in the
  recents: the fresh copy showed "no sync folders yet", and creating a
  folder there crashed with "Null check operator used on a null value".
  Root cause: the share launch mode never routed intents into the running
  app, so Android started a second copy of everything. Now a share always
  lands in the app you already have open, and every configuration action
  reports an honest "engine is not ready" state instead of ever hitting
  that crash again — under any timing.

### New — GUI protection (Settings › Security)
- The engine's web interface now has an optional username + password.
  Anyone on your Wi-Fi network could open the Web GUI in a browser; with
  credentials set they must sign in. The in-app Web GUI asks for them once
  and then stays signed in.
- Set them under the new Security section in Settings (username, password,
  confirm). Changing the username later keeps the current password unless
  you type a new one. Remove disables protection — confirmed first, and it
  doubles as the recovery path if you ever forget the Web GUI password.
- The password is hashed by the engine itself (bcrypt); the app never
  stores or logs it. The app's own connection to the engine keeps using
  its built-in key and is unaffected.

### New — Web GUI in the connection details sheet
- The connection details sheet (tap the ring on Home) now ends with one
  full-width "Open Web GUI" button, right under the connection info.

## v1.12.0+24 — 2026-10-25

### New — share into Syncthing Flow
- The app is now a share target: use your gallery, file manager or any
  other app's Share sheet and pick Syncthing Flow. Shared files (one or
  many) are copied into a sync folder of your choice, and the engine picks
  them up on its next scan — the classic "camera roll → synced folder"
  flow, without any cloud in between.
- Shared text lands as a timestamped .txt note in the folder you pick.
- Name collisions are safe: an existing file is never overwritten; the
  copy lands as "name (1).ext" instead.

### New — Web GUI inside the app
- Settings › Web GUI now opens the engine's own web interface in an
  in-app browser view. The connection is pinned to the engine's exact
  certificate (the same pin the app's REST client uses) and navigation
  stays locked to the engine's local address; links the GUI offers to the
  outside (docs, forum) open in your normal browser instead.
- The external-browser option from previous releases stays available —
  both as the second button in Settings and inside the in-app screen's
  app bar.

### New — updates, reworked
- The big Updates card in About is gone. In its place: a "Check for
  update" button next to Changelog, opening a proper dialog — what the
  last check found (release name, date, notes, expected SHA-256, browser
  download), the weekly auto-check toggle, and the info about what the
  check does.
- The button itself changes once an update has been found — by a manual
  check or the weekly auto-check — and stays that way across restarts
  until you are on the new version. A failed check never un-finds an
  update: the release is still on the feed.

### Fixed — About section
- The About buttons now fill the width in even rows: Changelog next to
  Check for update, mackeos.com next to GitHub, Licences below.
- The GitHub button points at the project repository
  (github.com/mackeos/syncthing-flow) instead of the personal profile.

### Fixed — light themes
- In the About glyph (and the empty-screen watermark), the three arms
  matched the outer ring color in light themes, visually detaching them
  from the hub they connect. Arms now share the hub ink in every palette,
  so hub, arms and the connected beads read as one piece. The animated
  mark and the launcher icon are untouched.

# Changelog — Syncthing Flow

All notable changes per release. Opened from Settings › About › Changelog.

## v1.11.4+23 — 2026-10-24

### Fixed — the engine identity can no longer go stale
- **Settings ▸ Engine ▸ Pinned showed the wrong version.** The row displayed
  "Syncthing v2.1.6 (MPL-2.0)" even though v1.11.2 had bumped the shipped
  engine to v2.1.7 — the identity was a hardcoded string that nobody
  remembered to move. The version row next to it was correct because it
  reads the running engine, which is exactly what made the mismatch
  confusing.
- **Diagnostics showed the wrong engine version too** — a second copy of
  the same stale string in the "This device" card.
- The fix is structural, not cosmetic: the pinned-engine identity (name,
  version, license) now lives in exactly one place, both screens render
  from it, and the test suite fails if that constant ever drifts from the
  build-side pin file (`native/ENGINE-VERSION`). Diagnostics prefers the
  live engine-reported version and falls back to the pin when the engine
  has not reported yet.

### Added — update checker (off by default, honest by design)
- Settings › About now has an Updates card with a "Check now" button and an
  optional weekly auto-check that is OFF by default — the app never
  contacts the release feed unless you turn the toggle on yourself.
- A check reports what the feed actually says: "up to date", the newer
  version with its release notes and release date, and the expected
  SHA-256 so you can verify the download afterwards. The Download button
  opens the release APK in your browser — the app does not install
  anything on its own, and a failed check says so instead of pretending.

### Added — engine log: copy and save
- The Diagnostics log console gained Copy and Save actions under the log,
  spanning the full panel width. Copy puts the log plus a small header
  (app build, engine version, device ID, REST state, timestamp) on the
  clipboard; Save writes a `syncthing-flow-engine-log-<date>.log` file
  through the system file picker. Engine log text is never modified or
  translated.
- Every string on the Diagnostics screen is now registered in the language
  map catalog as an English-only technical key (technical strings are never
  translated), so custom language maps can translate them for anyone who
  wants that.

## v1.11.3+22 — 2026-10-24

### Fixed — Backup & Restore state converges (no restarts needed)
- **The export button stayed disabled after the first start.** The gate
  behind it ("Nothing to export yet: the engine configuration is created on
  first start") read a snapshot captured once at app cold start — before
  onboarding generated the configuration — so the button could stay dead
  for the entire session even with the engine running. The snapshot is now
  re-probed when the app resumes, when the settings tab becomes visible,
  and when the engine reaches STARTING/ACTIVE; completing onboarding
  refreshes it immediately; and the export action re-checks freshly at the
  moment of the tap (regression on v1.11.2+21).
- **A configuration import no longer breaks authentication until the next
  app restart.** An imported config.xml can carry a different Web GUI
  address, API key and certificate; the app kept the OLD credentials and
  every REST read failed until a full restart. The bootstrap is now
  re-run after a successful import, rebuilding the REST client from the
  engine's new configuration.

### Added — official-style default folder IDs
- The Add Folder sheet now opens with a generated folder ID in the same
  style the official Web GUI uses: ten characters of the engine's
  unambiguous random charset in two 5-char groups (e.g. `a1b2c-3d4e5`),
  instead of an empty field. A refresh button next to the field draws a
  new ID, and if a generated ID is already taken it is re-drawn
  automatically before the sheet even opens. Accepting a folder offer
  still keeps the offered ID — that one is the protocol identity and must
  not change.

### Hardened — backup archive handling
- A backup ZIP is user-supplied untrusted input: archive entries are now
  read with the same 4 MiB bound the engine-config scanner uses, so an
  absurdly oversized entry is refused with "nothing was changed" instead
  of being slurped into memory. Both the pre-import inspection and the
  staging pass are guarded, and the behavior is pinned by new JVM tests.

## v1.11.2+21 — 2026-10-23

### Changed — engine upgraded to Syncthing v2.1.7
- The embedded sync engine moves from v2.1.6 to **v2.1.7** (upstream release
  of 2026-10-21). This is a patch-level bugfix release with
  no configuration or protocol changes; folders, devices and the database
  carry over untouched.
- What it fixes, from upstream: a SQLite defect that could grow unbounded
  prepared statements on long-running instances (directly relevant to an
  always-on Android client), a garbage-collection edge case that could
  resurrect deleted receive-encrypted files, missing max-sequence file
  entries, protocol panics on malformed peer data (now handled as protocol
  errors), and three sync-correctness fixes (local-change verification
  before metadata shortcuts, parent ownership copying, receive-only block
  comparison).
- Provenance: built from the pinned `v2.1.7` source (commit `d6d0181f…`,
  verified against the upstream tag) with the same pinned toolchain as
  before; `native/PROVENANCE.md` records the new per-ABI checksums, and a
  second rebuild of the arm64 binary was byte-identical (reproducibility
  re-proven for this release).

### Fixed — permission state converges on its own (no more tab flips)
- **The battery-optimization card kept its pre-grant state.** After
  answering the system exemption dialog, the card updated only after
  switching to another tab and back: the app re-read the state exactly
  once, two seconds after raising the dialog — before it was answered at
  all. The card now polls the state on a short bounded schedule after the
  request (and again whenever the app returns to the foreground), so it
  settles as soon as the OS commits the exemption.
- **The Add-folder storage dialog replayed after a successful grant.**
  The Folders screen read the storage state once at startup; the re-read
  after the settings round-trip ran while you were still inside the system
  settings page, so the next Add tap replayed the dialog once before
  proceeding. The screen now re-checks the CURRENT state at the moment of
  the decision (the dialog only appears when access is still denied), and
  re-reads on app resume like the Settings screen already did.
- The notification-permission tile's post-dialog re-read uses the same
  bounded poll, closing the last member of this bug class found in the
  settings/folders sweep.

### Fixed — housekeeping
- The Background section header no longer carries the internal development
  milestone tag ("M5") in its title; it is now simply "Background"
  (Persian: پس‌زمینه).

## v1.11.1+20 — 2026-10-22

### Fixed — settings tiles no longer freeze stale state
- The Web GUI tile in Settings could show **"Web GUI unavailable:
  config.xml does not exist yet"** even though the engine was running
  fine. Cause: the home screen keeps every tab mounted in an IndexedStack,
  so the Settings screen read its status tiles exactly once — at app cold
  start, before the first-run configuration generation had finished — and
  never re-read. The tile now re-reads when the engine reaches
  STARTING/ACTIVE (the config exists by definition from that moment),
  when the app returns to the foreground, when the Settings tab becomes
  visible again, and via a new **Retry** button shown inside the error
  state itself.
- The notification-permission and storage tiles had the same one-shot
  read: a permission granted after app start (e.g. during onboarding)
  kept showing "not granted" until its Ask button was tapped. They now
  refresh on the same triggers, so the displayed state is always the
  current one.
- The Background card's suspension line (run conditions actually applied
  natively) also refreshes on those triggers instead of showing the value
  from when the screen was first mounted.

### Fixed — background enforcement (settings & engine audit, v1.11.1)
- **Stop All could silently undo itself.** The notification drawer's
  "Stop All" pauses every folder, but the next network or power event
  (with no run-conditions configured) evaluated "conditions satisfied"
  and resumed all folders again — the manual pause was silently reverted
  without any user action. A manual suspension is now only ever lifted by
  the drawer's "Resume All", never by automatic condition evaluation.
- **Folders with special characters in their IDs** (spaces, non-ASCII)
  could not be paused or resumed by the run conditions or the drawer
  buttons: the native enforcement built the engine REST path from the raw
  ID while the Dart client has always URL-encoded it. The native side now
  encodes folder IDs exactly like the Dart client.

### Audit — settings & engine work (v1.11.1)
- Reviewed the settings screens and the engine subsystem end to end
  (lifecycle, foreground service, run conditions, status poller, folder
  suspension, event notifications, permission and battery flows, boot
  resume, Web GUI URL handling). The stale-state reads fixed above and
  the two enforcement bugs listed above were the found defect class; the
  Web GUI error branch was the only tile that offered no way to recover
  without leaving the screen (it now has a Retry button).

## v1.11.0+19 — 2026-10-22

### Added — "Always-on"
- **Run conditions** (Settings › Background): two independent switches,
  **Sync only on Wi-Fi** and **Sync only while charging**, both default OFF.
  Enforced natively — while the app is closed, the engine host watches the
  network and power state and pauses/resumes all folders through the engine
  config API, so sync waits for Wi-Fi or the charger without the app ever
  opening. Resumption is surgical: only folders that the condition paused
  are resumed — folders paused manually are never touched. Every background
  decision is written to the engine log.
- **Live status notification**: the engine notification now shows the real
  aggregate while syncing — up-to-date folder count (x/y), transfer rates,
  and the time of the last finished sync — refreshed natively every ~15 s
  even when the app UI is long gone.
- **Event notifications** (new `sync_events` channel, separate from the
  quiet engine-status channel): sync completed, engine restarted
  automatically by the watchdog, and new device waiting for approval. Can
  be turned off independently in Settings › Background.
- **Notification drawer buttons**: **Resume All** / **Stop All** /
  **Exit**, right on the engine notification. Stop All pauses every folder
  (the engine stays warm and discoverable); Exit stops the engine, clears
  the persisted running flag and closes the app — no resume path brings it
  back.
- **Explicit resume-after-boot toggle** (Settings › Background, default
  ON): the engine resumes after a reboot or app update only when it was
  running before AND this switch is on.
- **Manufacturer background-restrictions guidance** (Settings ›
  Background): explains the OEM battery-killer problem in plain language
  and opens the manufacturer's autostart screen directly on Xiaomi/Redmi/
  POCO, Huawei/Honor, Oppo/OnePlus/Realme, Vivo/iQOO, Samsung and Asus —
  with the app's system page as the honest fallback.

### Fixed
- The notification title said the pre-release name ("Syncthing Modern");
  it now reads **Syncthing Flow**.

### Delivery notes — first universal release
- This build ships as a single **universal release APK** (~72 MB) covering
  arm64-v8a, armeabi-v7a and x86_64, replacing the previous ~129 MB debug
  build. Code shrinking (R8) remains deliberately off.
- **One-time reinstall required.** The machine that signed every build up
  to v1.10.0 was lost, so the signing key had to change. Android refuses
  to update an installed app across a key change, therefore: open
  Syncthing Flow, export your configuration (Settings › Backup & restore),
  uninstall the old build, install this one, and import the backup. After
  this one-time step, future updates install in place — the new key is
  pinned inside the build configuration.

## v1.10.0+18 — 2026-10-21

### Fixed
- **Brand glyph spoke angles** (defect report): the static brand glyph
  (About hero, empty states) and the status-bar notification icon drew their
  three spokes at 0/120/240° while the launcher icon — the design canon —
  draws 60/120/240°. Both surfaces now match the launcher, and a new
  drift-pin test suite parses the launcher foreground XMLs and locks every
  copy (angles and inks) together so they cannot drift again.
- **Brand glyph bead colors** (defect report): the three beads at the
  spoke ends now share the hub's ink — hub, spokes and their beads read as
  one connected piece, exactly like the launcher icon. The free beads keep
  their own ink (launcher-pinned `#0DBCE3` for the Flow family; the palette
  tint elsewhere), exposed as a new `freeBead` palette token.
- **Breadcrumb jump on the folder detail screen** (defect report):
  the folder root rendered a bare "Root" text ~10dp shorter than the pill
  shown inside subfolders, shifting the whole listing on every navigation.
  The current segment now carries the same vertical geometry box in both
  states, pinned by a height-equality widget test.
- **QR code not appearing** (defect report): the Show-QR button on the
  Devices screen flipped its flag without `setState`, so the QR only showed
  after leaving and re-opening the sheet. The toggle now rebuilds
  immediately.

### Added
- **Localization pipeline** (Settings › Language): the full interface is
  catalog-based (flutter gen-l10n). English ships built-in; the engine log,
  diagnostics output, technical strings and the changelog intentionally
  stay English (by design).
- **Persian** built-in language with right-to-left layout, shipped with the
  Vazirmatn typeface (OFL, subset) for Arabic-script text. Text inputs,
  raw JSON, paths, IDs and device IDs always render left-to-right
  (by design).
- **Custom language maps** (Settings › Language › Custom language maps):
  export the example map — the complete app string catalog in English —
  edit any values offline in a text editor, and import it back to run the
  app in ANY language without a server or an app update. Import validates
  every key (unknown keys, plural keys and placeholder mismatches are
  reported and skipped; valid entries install), and the maps screen shows
  coverage per map. Resolution chain: your map → built-in translation →
  English.
- **Layout direction toggle** (Settings › Appearance): force the whole app
  left-to-right or right-to-left regardless of language — useful for
  testing translations and for readers who prefer a fixed direction.

## v1.9.0+17 — 2026-10-20

### Added
- **Native Syncthing settings** (Settings › Syncthing settings): device name,
  global/local discovery, relays, NAT traversal, LAN bandwidth limiting,
  listen addresses, send/receive rate caps — saved straight to the engine's
  modern config API (PATCH, only changed keys are written). A raw JSON
  editor covers the full options object with replace semantics.
- **About section** at the bottom of Settings: giant living-mark identity,
  app + engine version, changelog button, project links, third-party
  notices.
- **Changelog dialog** (this dialog) — the complete release history, one tap
  away from About.
- **Share-back on folder offers** (official behavior): accepting an offer
  now pre-checks the offering device so the folder is shared back
  automatically. Toggle in Syncthing settings › Folder offers.
- **Per-device auto-accept** ("Always accept folders from this device") in
  the device editor, matching the engine's `autoAcceptFolders`.
- **Ignore-pattern presets** in the .stignore editor: node_modules/,
  .DS_Store, Thumbs.db, build/, Office lock files.
- **Pause all / Resume all devices** from the Devices screen menu.
- **Empty-state watermark**: the living mark now also signs empty screens.

### Fixed
- **Living mark follows the theme**: the ring previously kept the Flow ink
  no matter which palette was selected in Settings › Colors; it now always
  renders with the active palette.

### Changed
- **Application ID**: `org.syncthing.modern` → `com.mackeos.syncflow`
  (independent-client identity; done pre-release so no
  install base is affected). Dart package renamed to `syncthing_flow`.
- Internal channel names intentionally unchanged (invisible contract).

## v1.8.1+16 — 2026-10-16

### Fixed
- File counts use thousands grouping (`1,024 / 2,048 files`) on the Folders
  card and folder details (locked design form).
- Dash-direction pinning: extracted `RingGeom.dashWalkStart` with three
  unit tests that fail on the pre-v1.8.0 formula (which visually swapped
  upload/download directions).

### Added
- Gradle wrapper restored in-tree (`./gradlew` works out of the box).

## v1.8.0+15 — 2026-10-15

### Added / changed (UX polish round)
- New Home icons: Rescan-all → folder-sync glyph; Connection details → info.
- Uptime: wall-aligned ticking (no more skipped/double seconds), anchor
  taken at the actual status read, tiered format
  (45s / 12m 34s / 3h 12m / 2d 5h), long-press tooltip with full precision.
- Zero layout shift on Home: state chip + detail live in constant-height
  slots; the living mark can never move or resize when state UI appears.
- Bigger living mark: 90% screen width + uniform 1.18× paint scale
  (≈ +29% visible size vs v1.7.0).
- Ring palettes rebuilt: one spectrum per theme, pure-neutral gray for
  disconnected beads (fixes the Abyss idle/disconnected confusion).
- Dash flow re-anchored so upload and download visibly run in the correct
  directions.
- Progress arc: rides the bead's animated radius with a constant gap
  ("breathes with the beads"), rounded caps, eased fill, nothing drawn
  when unknown or complete.
- Folders screen: rich cards with error chips, size/file counts, progress.
- Folder details rework: pause/edit/delete top bar, PAUSED chip, rescan
  row, breadcrumb pills, Override/Revert rows.
- New status-bar living-mark icon (replaces the launcher-squircle defect).
- QR sheet fits small screens without scrolling; copy/share always visible.
- Long-press uptime tooltip; tapping the mark opens connection details.

## v1.7.0+14 — 2026-10-14

- Bottom navigation bar restored (Home / Folders / Devices / Settings) over
  an IndexedStack — scroll positions and live refresh preserved.
- Edge-to-edge: fully transparent status + system navigation bars matching
  the app background (Android 15+ future-proof).
- Home top bar simplified (name left, icon actions right); connection
  details became a bottom sheet — nothing on the page is ever pushed down.
- Engine read errors moved to a fixed-height slot (no layout shift).
- Onest typeface app-wide; directional dash flow; honest per-device
  progress arc from remote completion; launcher icon ring inset fix.

## v1.6.0+13 — 2026-10-14

- One-page Home: no bottom bar, no panels — brand header, living mark,
  transfer row, pinned Start/Stop/Restart.
- The living mark repaints every frame (ticker + RepaintBoundary) instead
  of jumping at the 3-second poll cadence; uptime interpolates each second.
- Self-device removed from the ring registry and Known Devices.

## v1.5.0+12 — 2026-10-14

- Renamed to **Syncthing Flow**; new appearance system (Theme + Colors
  dropdowns), launcher-icon switcher (dark/light), FILTERED overflow mode.
- **Node Ring living mark** introduced per spec Rev 07: breathing beads,
  transfer pings, scan sweep, reduced-motion support.
- Icon system migrated to HugeIcons; 4-tab shell re-wiring.

## v1.4.0+11 — 2026-10-13

- Background hardening: foreground service resumes the engine after boot /
  app update / service restart; 30-second health watchdog with bounded
  auto-restart; persisted run intent.
- Battery-optimization exemption flow.
- Web GUI opens in the external browser (pinned-TLS, API key never in the
  URL).
- Configuration export/import with inspect-first confirmation and rollback.
- Files tab removed in favor of per-folder browsing with file detail.

## v1.3.0+10 — 2026-10-13

- File browser per folder (`/rest/db/browse`), per-folder progress,
  override/revert, full ignore-pattern editor, conflicts visibility,
  folder errors.

## v1.2.0+9 — 2026-10-12

- Folder CRUD (add/edit/remove/share/pause) on the modern config API.
- Device CRUD with offline device-ID validation (Luhn mod-32) + engine
  re-validation.
- Pending pairing inbox: accept/ignore devices AND folder offers
  (verified end-to-end with two real engines).
- SAF folder picker with persisted grants; All-Files-Access opt-in;
  zero-permission app-storage option.
- Local device ID card with QR + share sheet.

## v1.1.0+8 — 2026-10-12

- Live dashboard: folders/devices status via the verified REST surface,
  events long-poll, onboarding flow, notification permission hardening,
  all four ABIs (arm64-v8a, armeabi-v7a, x86_64, x86).

## v1.0.5+7 — 2026-10-12

- Restart-notification fix.

## v1.0.0+1 — 2026-10-11

- First delivery: embedded Syncthing v2.1.6 engine (pinned, provenance
  recorded), Kotlin host process management, 16-case REST verification
  matrix, engine state UI, start/stop/restart, live log console.
