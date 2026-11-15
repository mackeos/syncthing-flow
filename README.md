# Syncthing Flow

<p align="center">
  <img src="assets/branding/logo1.gif"
       width="140"
       alt="Syncthing Flow" />
</p>

<p align="center">
  <strong>A modern, independent Android client for Syncthing.</strong>
  <br />
  <sub>The real Syncthing engine. A native Android experience. No compromises.</sub>
</p>

<p align="center">
  <a href="https://github.com/mackeos/syncthing-flow/releases/latest">
    <img src="https://img.shields.io/github/v/release/mackeos/syncthing-flow?style=flat-square&label=Latest%20release" alt="Latest Release" />
  </a>
  <a href="https://github.com/mackeos/syncthing-flow/blob/master/LICENSE">
    <img src="https://img.shields.io/github/license/mackeos/syncthing-flow?style=flat-square" alt="License" />
  </a>
  <a href="https://github.com/mackeos/syncthing-flow/releases">
    <img src="https://img.shields.io/github/downloads/mackeos/syncthing-flow/total?style=flat-square&label=Downloads" alt="Downloads" />
  </a>
  <a href="https://github.com/mackeos/syncthing-flow">
    <img src="https://img.shields.io/github/stars/mackeos/syncthing-flow?style=flat-square" alt="GitHub Stars" />
  </a>
  <img src="https://img.shields.io/badge/Android-7.0%2B-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Android 7.0+" />
  <img src="https://img.shields.io/badge/Flutter-3.47.7-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
</p>

html
<p align="center">
  <a href="https://github.com/mackeos/syncthing-flow/releases/latest"><strong>Download</strong></a>
  ·
  <a href="https://github.com/mackeos/syncthing-flow/issues">Report a bug</a>
  ·
  <a href="https://github.com/mackeos/syncthing-flow/discussions">Discussions</a>
  ·
  <a href="docs/DONATIONS.md">Support</a>
</p>


---

Syncthing Flow brings the power of [Syncthing](https://syncthing.net/) to Android through a modern **Material 3 interface**, without compromising the integrity of the original synchronization engine.

The official Syncthing Android application was discontinued in December 2024. Syncthing Flow is an independent community-driven alternative, built to keep Syncthing running on Android.

Under the hood, it uses the **unmodified Syncthing engine v2.1.7**, embedded as a native child process, with a lightweight Kotlin host and a Flutter frontend.

No gomobile. No modified engine. No mocked production paths. Just Syncthing, running natively on your device.

> **Project independence:** Syncthing Flow is not affiliated with, endorsed by, or officially associated with the Syncthing project. The embedded Syncthing engine is unmodified and licensed under MPL-2.0. Its exact version, source commit, build recipe, and per-ABI checksums are documented in [`native/PROVENANCE.md`](native/PROVENANCE.md).

## Features

### Dashboard

- **Live synchronization overview** — transfer rates, uptime, and per-device synchronization progress, visualized through the Node Ring.
- **Recent activity** — keep track of synchronization events and recent changes.
- **Connection details** — inspect device connections and their status.
- **Engine controls** — start, stop, and restart the Syncthing engine.
- **Log console** — inspect engine logs, with options to copy and save them.

### Folder management

- Full folder lifecycle management: add, edit, and remove.
- Live synchronization status, progress, and pull errors.
- Folder controls: pause, resume, override, revert, and rescan.
- Folder types: Send Only and Receive Only.
- Advanced folder settings:
  - Pull order
  - Ignore permissions
  - Maximum conflict copies
  - Watcher delay
  - Minimum free disk space
- File versioning: Simple, Trash Can, Staggered, and External.
- Ignore-pattern editor with curated presets.
- Built-in file browser with per-file details.

### Device management

- **Pairing inbox** — review, accept, or decline incoming device and folder offers.
- **Device ID sharing** — QR code generation and native share sheet.
- Per-device upload and download limits (KiB/s; 0 means unlimited).
- Compression settings.
- Introducer configuration.
- Automatic folder acceptance.
- Per-device pause and resume controls.

### Background operation & security

- **Foreground service** with a persistent notification and boot-time resume.
- Configurable run conditions: Wi-Fi only and charging only.
- Guided battery-optimization exemption.
- **App lock** — protect the interface using your device's system authentication, including biometrics and PIN/pattern. No app-specific PIN is stored.
- **Configuration backup & restore** — export and import configurations with an inspect-first confirmation flow and rollback support.
- **TLS-pinned engine connection** — authenticated communication with the local Syncthing engine.
- **Raw JSON configuration editor** — access engine settings not yet exposed through the graphical interface.

### Built-in Web GUI

Access Syncthing's own Web GUI without leaving the app.

- Opens inside a certificate-pinned WebView.
- Restricted to the local engine address.
- External browser access remains available as an alternative.

### More

- **Share into Syncthing Flow** — send files directly from your gallery or file manager into a synchronized folder.
- Launcher shortcuts for quick access.
- Eight appearance palettes.
- Light and dark themes.
- Custom launcher icon selection.
- English and Persian (فارسی) interfaces.
- Technical strings remain in English for consistency.
- GitHub Releases update checker:
  - Manual checks by default.
  - Optional weekly automatic checks.
  - No background update-feed requests unless explicitly enabled.

## Privacy

**No analytics. No telemetry. No advertisements. No trackers.**

Syncthing Flow is designed to keep your data under your control.

- Your synchronization traffic goes wherever your Syncthing configuration directs it.
- The app communicates with its embedded engine locally through an authenticated, certificate-pinned connection.
- The only third-party endpoint the app can contact is `api.github.com`, exclusively for checking GitHub Releases when you manually request an update check or enable the optional weekly check.

Your files, your devices, your synchronization.

## Download & Installation

<badge color="success">Android 7.0+</badge> <badge>Universal APK</badge>

The universal APK supports:

- `arm64-v8a`
- `armeabi-v7a`
- `x86_64`

### 1. Download

Visit the [latest GitHub Release](https://github.com/mackeos/syncthing-flow/releases/latest) and download:

- `syncthing-flow-v<version>+<build>-universal-release.apk`
- `SHA256SUMS.txt`

### 2. Verify the APK checksum

Verify the downloaded APK against the accompanying SHA-256 checksums.

**Linux**
```bash
sha256sum syncthing-flow-v1.18.1+32-universal-release.apk
```

**macOS**
```bash
shasum -a 256 syncthing-flow-v1.18.1+32-universal-release.apk
```

**Windows (Command Prompt)**
```cmd
certutil -hashfile syncthing-flow-v1.18.1+32-universal-release.apk SHA256
```

Compare the resulting hash with the corresponding entry in `SHA256SUMS.txt`.

### 3. Verify the signing certificate (optional)

You can independently verify the APK's signing certificate fingerprint:

```bash
keytool -printcert -jarfile syncthing-flow-v1.18.1+32-universal-release.apk
```

The expected fingerprint is documented in [`docs/SIGNING.md`](docs/SIGNING.md).

### 4. Install

Install the APK using your preferred file manager or package installer.

Android may ask you to allow installation from your browser or file manager. This is normal for applications distributed outside Google Play.

**Your existing Syncthing configuration is safe.** On first launch, Syncthing Flow generates a new engine configuration only if one does not already exist. Existing configurations are never overwritten during initialization.

### Updating from an older version

Updates can be checked manually through:

`Settings → Updates → Check now`

**Important: Users upgrading from v1.17.0 or older must perform a one-time reinstall.**

The application signing identity changed in v1.18.0.

Before upgrading:

1. Export your configuration through `Settings → Backup & Restore`.
2. Uninstall the old version.
3. Install the latest APK.
4. Restore your configuration.

Your synchronized files are stored in shared storage and are not removed by this process.

See [`docs/SIGNING.md`](docs/SIGNING.md) for details.

## Background Sync & Battery Optimization

Syncthing Flow runs the engine through an Android foreground service with a persistent notification. However, some Android manufacturers apply aggressive background-process restrictions that can interrupt synchronization.

If synchronization stops when your screen turns off or the app is no longer visible, follow these steps.

### 1. Disable battery optimization

Open:

`Settings → Background`

Use the guided flow to request the battery-optimization exemption.

### 2. Check manufacturer-specific restrictions

Some manufacturers require additional configuration, even after granting the exemption.

| Manufacturer | Recommended configuration |
|---|---|
| **Samsung** | Remove Syncthing Flow from Sleeping Apps and Deep Sleeping Apps under Battery settings. |
| **Xiaomi / MIUI** | Enable Autostart, set Battery Saver to No Restrictions, and lock the app in Recents. |
| **Huawei / Honor** | Under Battery → App Launch, manage the app manually and enable Auto-launch, Secondary Launch, and Run in Background. |
| **OnePlus / Oppo / Realme** | Disable battery optimization and sleep standby restrictions for the app. |
| **Google Pixel / Stock Android** | The battery-optimization exemption is normally sufficient. |

Manufacturer settings and menu names may vary between Android versions.

For updated device-specific instructions, visit [dontkillmyapp.com](https://dontkillmyapp.com/).

### 3. Avoid force-stopping

**Do not force-stop the application to reset synchronization.**

Force-stopping can terminate the engine in the middle of a transfer.

Instead, pause individual folders or devices. This allows the engine to remain active and maintain a consistent synchronization state.

## Building from Source

### Requirements

| Dependency | Version |
|---|---|
| Flutter | 3.47.7 (stable) |
| Java / JDK | 17+ (JDK 21 tested) |
| Android SDK | Required |
| Android NDK | Not required for normal builds |

The Syncthing engine is distributed as prebuilt, checksummed native binaries. You do not need the Android NDK to build the application.

### 1. Clone the repository

```bash
git clone https://github.com/mackeos/syncthing-flow.git
cd syncthing-flow
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Run static analysis and tests

```bash
flutter analyze
flutter test
```

### 4. Build the release APK

```bash
flutter build apk --release
```

### Kotlin-side tests and lint

The Android host has its own test and lint gates:

```bash
cd android

./gradlew :app:testDebugUnitTest :app:lintRelease
```

### Release signing

Release builds use the dedicated signing identity when the appropriate `SYNCFLOW_RELEASE_*` environment variables or `-Psyncflow.release.*` Gradle properties are provided.

Without release credentials, the build falls back to debug signing.

See [`docs/SIGNING.md`](docs/SIGNING.md) for the complete signing configuration and release process.

### Rebuilding the Syncthing engine

The engine can also be rebuilt from source using:

```bash
native/build-syncthing.sh
```

This requires:

- Go 1.27.1
- Android NDK r30

The complete build recipe, source provenance, and per-ABI checksums are documented in [`native/PROVENANCE.md`](native/PROVENANCE.md).

## Repository Structure

```text
syncthing-flow/
├── android/       Kotlin host: engine process, service, bridge,
│                 native binaries, and unit tests
│
├── lib/           Flutter application: UI, engine REST client,
│                 security, settings, and localization (en/fa)
│
├── native/        Engine build scripts, version pinning,
│                 provenance records, and license texts
│
├── docs/          Architecture decisions, milestones, roadmap,
│                 REST verification, and signing policy
│
└── scripts/       Verification, forensics, and build tooling
```

## Documentation

Interested in the technical decisions behind Syncthing Flow?

| Document | Description |
|---|---|
| [Architecture & Design Decisions](docs/DECISIONS.md) | Design decisions and technical rulings (D1–D31). |
| [Milestones & Roadmap](docs/MILESTONES.md) | Development history, completed milestones, and public roadmap. |
| [REST Verification](docs/REST-VERIFICATION.md) | Evidence and verification of the Syncthing engine REST API contract. |
| [Engine Provenance](native/PROVENANCE.md) | Engine source, exact version, build recipe, and binary checksums. |
| [Signing Policy](docs/SIGNING.md) | APK signing identity, certificate fingerprints, and release signing. |

## License

Syncthing Flow is open-source software.

- **Syncthing Flow:** [Mozilla Public License 2.0](LICENSE).
- **Embedded Syncthing engine:** Mozilla Public License 2.0, unmodified. See [`native/licenses/`](native/licenses/).
- **Third-party dependencies:** See [`THIRD-PARTY-NOTICES.md`](THIRD-PARTY-NOTICES.md).
- **Typeface:** [Onest](https://fonts.google.com/specimen/Onest), licensed under the SIL Open Font License.

---

<p align="center">
  <strong>Built independently. Powered by Syncthing.</strong>
  <br />
  <sub>Keep your files in sync. Keep control of your data.</sub>
</p>
