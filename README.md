# Syncthing Flow

An independent, modern Android client for [Syncthing](https://syncthing.net) — the real sync engine, a native app, no compromises.

> Syncthing Flow is an independent community project. It is not affiliated
> with, nor endorsed by, the Syncthing project. The unmodified Syncthing
> engine (MPL-2.0) is embedded as a child process; its provenance — exact
> tag, commit, build recipe and per-ABI checksums — is documented in
> [`native/PROVENANCE.md`](native/PROVENANCE.md).

The official Syncthing Android app was discontinued in December 2024. Syncthing
Flow keeps the engine alive on Android with a Material 3 Flutter interface and
a thin Kotlin host: the pinned engine binary (v2.1.7, checksummed) runs as a
child process of the app — no gomobile, no modified engine, no mocks in
production paths.

## Features

**Dashboard**
- Live transfer rates, uptime and per-device sync progress (the Node Ring)
- Recent-activity feed and full connection details
- Start / stop / restart the engine; engine log console with copy & save

**Folders**
- Full add / edit / remove with live status, progress and pull errors
- Send-only & receive-only, pause / resume, override & revert, rescan
- Per-folder options: pull order, ignore permissions, max conflict copies,
  watcher delay, min free disk
- File versioning: simple, trash-can, staggered, external
- Ignore-pattern editor with curated presets
- Per-folder file browser with per-file detail

**Devices**
- Pairing inbox: accept or decline incoming device and folder offers
- Device ID card with QR code and share sheet
- Per-device upload / download caps in KiB/s (0 = unlimited), compression,
  introducer, auto-accept, pause

**Background & trust**
- Foreground service with a truthful persistent notification, boot resume,
  run conditions (Wi-Fi-only, charging-only)
- Guided battery-optimization exemption
- **App lock** — gate the app behind your device's own screen lock
  (biometric or system PIN/pattern); no PIN is stored by the app
- Config export / import with inspect-first confirmation and rollback
- TLS-pinned connection to the embedded engine; raw JSON config editor for
  everything the UI does not expose yet

**Extras**
- In-app Web GUI: the engine's own web interface, opened inside the app in
  a certificate-pinned WebView locked to the local engine address (an
  external-browser shortcut stays available as a secondary action)
- Open the engine's Web GUI in an external browser
- Share-into app: send files from gallery / file manager into a folder
- Launcher shortcuts, 8 appearance palettes, light & dark, launcher-icon
  switcher
- English and Persian (فارسی) interfaces; technical strings stay English
- Update check against GitHub Releases (manual by default; the app never
  contacts the feed unless you ask or opt into the weekly auto-check)

## Privacy

No analytics. No telemetry. No ads. No trackers.

- Sync traffic goes only where **your** Syncthing configuration sends it.
- The app talks to the embedded engine on your device over an
  authenticated, certificate-pinned local connection.
- The **only** third-party endpoint the app can contact is
  `api.github.com`, and only when you (or the opt-in weekly auto-check)
  look for updates.

## Install

Requirements: Android 7.0 or newer. The universal APK ships
`arm64-v8a`, `armeabi-v7a` and `x86_64`.

1. Download the latest
   [`syncthing-flow-v<version>+<build>-universal-release.apk`](https://github.com/mackeos/syncthing-flow/releases/latest)
   and the accompanying `SHA256SUMS.txt`.
2. Verify the checksum:

   ```sh
   sha256sum syncthing-flow-v1.18.1+32-universal-release.apk      # Linux
   shasum -a 256 syncthing-flow-v1.18.1+32-universal-release.apk  # macOS
   certutil -hashfile syncthing-flow-v1.18.1+32-universal-release.apk SHA256  # Windows
   ```

3. Optionally verify the signer certificate fingerprint
   (`keytool -printcert -jarfile <apk>` — expected value in
   [`docs/SIGNING.md`](docs/SIGNING.md)).
4. Install the APK (Android will ask for permission to install from your
   browser or file manager — this is normal for direct APK distribution).

First run generates an engine configuration **only when none exists** — an
existing Syncthing setup is never overwritten.

**Updating:** the app checks GitHub Releases (Settings ▸ Updates ▸ Check now).
Users upgrading from v1.17.0 or older must do a **one-time reinstall** (the
signing identity rotated in v1.18.0): export the config backup first
(Settings ▸ Backup & Restore), uninstall, install the new APK, restore —
your synchronized files live in shared storage and are untouched.

## Battery optimization & background sync

Syncthing Flow runs the engine inside a foreground service with a persistent
notification, which Android permits — but several vendors kill long-running
apps anyway. If sync stalls when the screen is off or the app leaves view:

1. **Grant the battery-optimization exemption** — Settings ▸ Background has a
   guided flow that requests it.
2. **Vendor-specific killing** (do these even after step 1):
   - **Samsung:** Settings ▸ Battery ▸ Background usage limits — remove the
     app from "Sleeping apps" / "Deep sleeping apps".
   - **Xiaomi (MIUI):** app info ▸ Autostart ON; Battery saver ▸ No
     restrictions; and lock the app in the recents screen.
   - **Huawei / Honor (EMUI):** Battery ▸ App launch ▸ Manage manually —
     allow all three (auto-launch, secondary launch, run in background).
   - **OnePlus / Oppo / Realme:** Battery ▸ optimize battery usage ▸ Don't
     optimize; disable "sleep standby optimization" for the app.
   - **Pixel / stock Android:** the exemption from step 1 is normally enough.
   - Vendor policies change between updates —
     [dontkillmyapp.com](https://dontkillmyapp.com) tracks the current
     workarounds per manufacturer.
3. **Do not force-stop the app** to "reset" it — that kills the engine
   mid-transfer. Pause folders or devices instead; the engine stays consistent.

## Building from source

Prerequisites: Flutter **3.47.7** (stable), JDK 17 or newer (JDK 21 is the
tested toolchain), Android SDK. The NDK is
**not** required — the engine ships as prebuilt, checksummed binaries.

```sh
git clone https://github.com/mackeos/syncthing-flow.git
cd syncthing-flow
flutter pub get
flutter analyze          # must be clean
flutter test             # full Dart suite
flutter build apk --release
```

Kotlin-side gates (used by CI):

```sh
cd android
./gradlew :app:testDebugUnitTest :app:lintRelease
```

The release build uses the dedicated signing identity when the
`SYNCFLOW_RELEASE_*` environment variables (or `-Psyncflow.release.*`
properties) are provided; without them it falls back to debug signing —
see [`docs/SIGNING.md`](docs/SIGNING.md). To rebuild the engine itself from
source: `native/build-syncthing.sh` (Go 1.27.1 + Android NDK r30; the recipe
and provenance chain are documented in
[`native/PROVENANCE.md`](native/PROVENANCE.md)).

## Repository layout

```
android/   Kotlin host: engine process/service/bridge + unit tests;
           prebuilt engine binaries (jniLibs/<abi>/libsyncthing.so)
lib/       Flutter app: UI screens, engine REST client (TLS-pinned),
           security (app lock), settings, l10n (en/fa)
native/    engine build script, version pin, provenance, license texts
docs/      decision log (D1–D31), milestones & roadmap, REST verification
           matrix, signing policy
scripts/   verification, forensics and build tooling
```

More reading: [`docs/DECISIONS.md`](docs/DECISIONS.md) records the rulings
behind the design; [`docs/MILESTONES.md`](docs/MILESTONES.md) has the
delivery history and the public roadmap;
[`docs/REST-VERIFICATION.md`](docs/REST-VERIFICATION.md) holds the live
engine-contract evidence.

## License

- This project: [MPL-2.0](LICENSE).
- The embedded Syncthing engine: MPL-2.0, unmodified —
  [`native/licenses/`](native/licenses/).
- Third-party notices: [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md).
- The app's typeface is [Onest](https://fonts.google.com/specimen/Onest) (SIL OFL).
