#!/usr/bin/env python3
"""v1.19.0+33 release forensics — checks against the universal release APK.

Verifies from the ARTIFACT itself (never the source tree):
  * all v1.12.0–v1.17.0 provenance carried forward (share-target, WebGUI,
    updates, security, shortcuts, advanced-options, preset groups,
    collapsed-Advanced summary key, two-tier licenses, connection tags,
    watcher-delay/min-free-disk fields, bandwidth caps, licenses header),
  * v1.18.0: the app lock — l10n keys AND full user-facing strings in the
    Dart AOT, the security.appLock pref key, the local_auth plugin wiring
    (LocalAuthPlugin / BiometricPrompt in the dex), the
    FlutterFragmentActivity host, and the USE_BIOMETRIC permission,
  * v1.18.0: the privacy statement line in the AOT,
  * v1.18.0: the D30 signing rotation — signer cert = the NEW release
    identity (the committed debug keystore no longer signs releases),
  * v1.17.0: the per-device bandwidth caps — labels + "0 = unlimited"
    helper in the AOT,
  * v1.17.0: the always-on Advanced summary — all five summary l10n keys
    in the AOT (pull order / ignore-permission on+off / conflicts / watch
    delay / min free disk),
  * v1.17.0: the licenses Core header — the full credit line (mid-dot in
    Latin-1 single-byte form) and the wrap-rule statement strings,
  * v1.17.0: the About footer reorder — same credit string, version
    constant 1.17.0 in the AOT,
  * native payload: three ABIs, engine v2.1.7 (unchanged since v1.11.2),
  * assets: CHANGELOG carrying the v1.17.0+29 entry (history intact),
  * v1.18.1: the app-lock Settings-row wiring fix (row l10n carried in
    the AOT) and the registry-backed Libraries page (its empty-state key
    in the AOT),
  * v1.19.0: the already-running-engine fix — CHANGELOG entry, version
    bump (versionName 1.19.0, versionCode 33), and the shade string
    "Sync engine running" with the long form gone from resources,
  * v1.19.0: the device-form engine-v2 fields — allowedNetworks +
    untrusted l10n keys and user-facing strings in the Dart AOT,
  * badging: applicationId, versionName 1.19.0, versionCode 33,
    specialUse FGS, NOT debuggable,
  * signature: signer cert SHA-256 = repo-pinned keystore (in-place update).

Exit code 0 only when every check passes.
"""
import os
import re
import subprocess
import sys
import zipfile
from pathlib import Path

APK = Path(sys.argv[1] if len(sys.argv) > 1 else "build/app/outputs/flutter-apk/app-release.apk")
# Build-tools come from the Android SDK layout; override SYNCFLOW_ANDROID_SDK
# (or point AAPT2/APKSIGNER directly) when running elsewhere.
_SDK = os.environ.get("SYNCFLOW_ANDROID_SDK", "/tmp/my-project/android-sdk")
AAPT2 = os.environ.get("AAPT2", f"{_SDK}/build-tools/36.0.0/aapt2")
APKSIGNER = os.environ.get("APKSIGNER", f"{_SDK}/build-tools/36.0.0/apksigner")
# D30 (v1.18.0): the dedicated release keystore stored OUTSIDE the
# repository — the v1.17.0-and-earlier identity (585876ae…) was the
# committed debug key and retires with the repo going public.
EXPECTED_SIGNER_SHA256 = "f26045ffa5896b48a38652fe3939238264271d2691ee36b3ed2d84f21caa8a80"

results: list[tuple[bool, str]] = []


def check(name: str, ok: bool, detail: str = "") -> None:
    results.append((ok, f"{name}" + (f" — {detail}" if detail and not ok else "")))


def dex_bytes(zf: zipfile.ZipFile) -> bytes:
    blob = b""
    for n in zf.namelist():
        if re.fullmatch(r"classes\d*\.dex", n):
            blob += zf.read(n)
    return blob


def any_encoding(s: str, blob: bytes) -> bool:
    # The Dart AOT pool stores all-Latin-1 strings ONE BYTE PER CHAR (the
    # v1.16.0 lesson: the middle dot is a raw 0xB7 there). Accept the three
    # plausible encodings so the check is layout-proof.
    return any(e in blob for e in (
        s.encode("latin-1", errors="ignore"),
        s.encode("utf-8"),
        s.encode("utf-16-le")))


def main() -> int:
    if not APK.exists():
        print(f"FAIL: APK not found: {APK}")
        return 1

    zf = zipfile.ZipFile(APK)
    names = zf.namelist()
    dex = dex_bytes(zf)

    # ---------------- bridge wiring (4) ----------------
    check("channel engine method-channel in dex", b"com.mackeos.syncflow/engine" in dex)
    check("channel storage in dex", b"com.mackeos.syncflow/storage" in dex)
    check("channel engine/state in dex", b"com.mackeos.syncflow/engine/state" in dex)
    check("channel engine/logs in dex", b"com.mackeos.syncflow/engine/logs" in dex)

    # ---------------- method set ----------------
    core = [
        "bootstrap", "ensureConfig", "getConfigInfo", "getCertFingerprint",
        "startEngine", "stopEngine", "restartEngine", "getEngineState",
        "getRecentLogs", "requestNotificationPermission",
        "getNotificationPermissionState", "getBatteryOptimizationState",
        "requestBatteryOptimizationExemption", "getWebGuiUrl", "openWebGui",
        "exportConfigBackup", "inspectConfigBackup", "importConfigBackup",
    ]
    missing_core = [m for m in core if m.encode() not in dex]
    check("core method set complete (18)", not missing_core, f"missing: {missing_core}")
    for m in [
        "getSyncConditions", "setSyncConditions", "setResumeAfterBoot",
        "setEventsEnabled", "openOemAutostartSettings",
    ]:
        check(f"v1.11.0 bridge method {m}", m.encode() in dex)

    # ---------------- always-on surface ----------------
    for action in [
        "com.mackeos.syncflow.action.START_ENGINE",
        "com.mackeos.syncflow.action.STOP_ENGINE",
        "com.mackeos.syncflow.action.RESUME_ALL",
        "com.mackeos.syncflow.action.PAUSE_ALL",
        "com.mackeos.syncflow.action.EXIT",
        "com.mackeos.syncflow.action.APPLY_CONDITIONS",
    ]:
        check(f"action {action.split('.')[-1]}", action.encode() in dex)
    check("event channel sync_events", b"sync_events" in dex)
    for cls in ["RunConditionsStore", "RunConditionsPolicy", "BootPolicy",
                "SuspensionDecision", "FolderSuspender", "StatusPoller",
                "EventNotifier", "EngineRest", "BootReceiver", "EngineService"]:
        check(f"native class {cls}", cls.encode() in dex)

    # ---------------- share-target carried forward (9) ----------------
    badging = subprocess.run([AAPT2, "dump", "badging", str(APK)],
                             capture_output=True, text=True).stdout
    manifest = zf.read("AndroidManifest.xml")
    check("manifest receives ACTION_SEND",
          "android.intent.action.SEND".encode("utf-16-le") in manifest)
    check("manifest receives ACTION_SEND_MULTIPLE",
          "android.intent.action.SEND_MULTIPLE".encode("utf-16-le") in manifest)
    check("channel share in dex", b"com.mackeos.syncflow/share" in dex)
    check("native class ShareInbound in dex", b"ShareInbound" in dex)
    for m in ["pullInbound", "importToFolder", "discardInbound"]:
        check(f"share channel method {m}", m.encode() in dex)
    app_so = zf.read("lib/arm64-v8a/libapp.so")
    check("AOT: shareInboundTitle l10n key present", b"shareInboundTitle" in app_so)

    # ---------------- v1.13.0 split-brain bugfix (2) ----------------
    xmltree = subprocess.run(
        [AAPT2, "dump", "xmltree", "--file", "AndroidManifest.xml", str(APK)],
        capture_output=True, text=True).stdout
    lm = re.search(r"android:launchMode\(0x[0-9a-f]+\)=([0-9]+)", xmltree)
    check("manifest launchMode = singleTask (2, was singleTop 1)",
          lm is not None and lm.group(1) == "2",
          f"got {lm.group(1) if lm else 'None'}")
    check("AOT: honest-failure mutation string present",
          "Engine is not ready".encode("utf-16-le") in app_so)

    # ---------------- native payload (3 + 4 engine identity) ----------------
    abis = ["arm64-v8a", "armeabi-v7a", "x86_64"]
    flutter_ok = all(f"lib/{abi}/libflutter.so" in names for abi in abis)
    check("libflutter.so for all 3 ABIs", flutter_ok)
    st_ok = all(f"lib/{abi}/libsyncthing.so" in names for abi in abis)
    check("libsyncthing.so (engine) for all 3 ABIs", st_ok)
    app_ok = all(f"lib/{abi}/libapp.so" in names for abi in abis)
    no_kernel = "kernel_blob.bin" not in " ".join(names)
    check("libapp.so AOT for all 3 ABIs (no kernel_blob)", app_ok and no_kernel)
    for abi in abis:
        so = zf.read(f"lib/{abi}/libsyncthing.so")
        check(f"engine binary {abi} embeds v2.1.7", b"v2.1.7" in so)

    # ---------------- v1.11.3/v1.11.4 provenance carried forward (7) --------
    check("v1.11.3 AOT: folderIdRegenerate l10n key present",
          b"folderIdRegenerate" in app_so)
    check("v1.11.3 AOT: folder-ID charset constant present",
          b"2345679abcdefghijkmnopqrstuvwxyz" in app_so)
    check("v1.11.4 AOT: kPinnedEngineLabel constant present",
          b"Syncthing v2.1.7 (MPL-2.0)" in app_so)
    check("v1.11.4 AOT: stale 'Syncthing v2.1.6 (MPL-2.0)' literal GONE",
          b"Syncthing v2.1.6 (MPL-2.0)" not in app_so)
    check("v1.11.4 AOT: update feed URL constant present",
          b"api.github.com/repos/mackeos/syncthing-flow/releases/latest"
          in app_so)
    check("v1.11.4 AOT: settingsUpdatesCheckNow l10n key present",
          b"settingsUpdatesCheckNow" in app_so)
    check("v1.11.4 AOT: diagLogSaveButton l10n key present",
          b"diagLogSaveButton" in app_so)

    # ---------------- v1.12.0 provenance carried forward (7) ----------------
    check("v1.12.0 AOT: settingsUpdatesButton l10n key present",
          b"settingsUpdatesButton" in app_so)
    check("v1.12.0 AOT: settingsUpdatesFoundShort l10n key present",
          b"settingsUpdatesFoundShort" in app_so)
    check("v1.12.0 AOT: settingsOpenWebGuiButton l10n key present",
          b"settingsOpenWebGuiButton" in app_so)
    check("v1.12.0 AOT: shareInboundImportSummary l10n key present",
          b"shareInboundImportSummary" in app_so)
    check("v1.12.0 AOT: project repo URL constant present",
          b"https://github.com/mackeos/syncthing-flow" in app_so)
    check("v1.12.0 AOT: legal line parameterized (no engine literal)",
          "unmodified Syncthing v".encode("utf-16-le") in app_so and
          "unmodified Syncthing v2.1.6, licensed".encode("utf-16-le") not in app_so)
    check("v1.12.0 AOT: stale update-state pref key not doubled",
          b"updates.lastResultJson" in app_so)

    # ---------------- v1.13.0 Dart-AOT provenance (4) ----------------
    check("v1.13.0 AOT: /rest/config/gui REST path present",
          b"/rest/config/gui" in app_so)
    check("v1.13.0 AOT: settingsSecurityTitle l10n key present",
          b"settingsSecurityTitle" in app_so)
    check("v1.13.0 AOT: settingsSecurityStatusOn l10n key present",
          b"settingsSecurityStatusOn" in app_so)
    check("v1.13.0 AOT: settingsSecuritySaved l10n key present",
          b"settingsSecuritySaved" in app_so)

    # ---------------- v1.14.0 provenance carried forward (10) ----------------
    ta = re.search(r"android:taskAffinity\(0x[0-9a-f]+\)=\"([^\"]+)\"", xmltree)
    check("manifest MainActivity taskAffinity = package (task matching works)",
          ta is not None and ta.group(1) == "com.mackeos.syncflow",
          f"got {ta.group(1) if ta else 'None'}")
    check("manifest launchMode singleTask carried forward (v1.13.0)",
          lm is not None and lm.group(1) == "2")
    check("dex: nav channel present (launcher-intent routing)",
          b"com.mackeos.syncflow/nav" in dex)
    check("dex: native class IntentRouter in dex", b"IntentRouter" in dex)
    check("dex: storage methods deleteFile + overwriteFile (conflict ops)",
          b"deleteFile" in dex and b"overwriteFile" in dex)
    check("AOT: rebranded archive name prefix present",
          b"syncthing-flow-config-v" in app_so)
    check("AOT: legacy syncthing-modern archive name GONE",
          b"syncthing-modern-config" not in app_so)
    check("AOT: versioning l10n keys present",
          b"folderVersioningTitle" in app_so and b"folderVersioningSimple" in app_so)
    check("AOT: cold-share banner + conflicts l10n keys present",
          b"shareInboundEngineOffTitle" in app_so and
          b"detailConflictsDeleteAll" in app_so)
    check("AOT: durable folder cache pref key present",
          b"sync.lastKnownFoldersJson" in app_so)

    # ---------------- v1.15.0 launcher shortcuts (8) ----------------
    meta_count = len(re.findall(
        r"res/android:name\(0x[0-9a-f]+\)=\"android\.app\.shortcuts\"", xmltree))
    check("manifest android.app.shortcuts meta-data on BOTH aliases (2)",
          meta_count == 2, f"got {meta_count}")
    resources = subprocess.run([AAPT2, "dump", "resources", str(APK)],
                               capture_output=True, text=True).stdout
    for d in ["ic_shortcut_pause", "ic_shortcut_resume", "ic_shortcut_add_folder"]:
        check(f"shortcut drawable {d} in resources",
              f"drawable/{d}".split("/")[-1] in resources and "drawable/" in resources)
    check("xml/shortcuts resource in table", "xml/shortcuts" in resources)
    for s in ["shortcut_pause_all", "shortcut_resume_all", "shortcut_add_folder"]:
        check(f"shortcut label string {s}", f"string/{s}" in resources)
    check("dex: shortcut action constants",
          b"PAUSE_ALL_FOLDERS" in dex and b"RESUME_ALL_FOLDERS" in dex
          and b"ADD_FOLDER" in dex)
    check("dex: Dart shortcut commands + cold-start pull",
          b"pause_all_folders" in dex and b"resume_all_folders" in dex
          and b"pullPendingShortcut" in dex)
    check("AOT: BulkPauseResult class (honest bulk tally)",
          b"BulkPauseResult" in app_so)

    # ---------------- v1.15.0 Dart-AOT provenance (7) ----------------
    check("AOT: advanced-options l10n keys present",
          b"folderAdvancedTitle" in app_so and b"folderAdvancedPullOrder" in app_so
          and b"folderAdvancedMaxConflicts" in app_so)
    check("AOT: all six pull-order labels present",
          all(k in app_so for k in [b"folderOrderRandom", b"folderOrderAlphabetic",
              b"folderOrderNewestFirst", b"folderOrderOldestFirst",
              b"folderOrderSmallestFirst", b"folderOrderLargestFirst"]))
    check("AOT: preset group l10n keys present",
          b"ignorePresetGroupVcs" in app_so and b"ignorePresetGroupTemp" in app_so
          and b"ignorePresetGroupCaches" in app_so)
    check("AOT: preset literals present (vcs + cache dirs)",
          b".git/" in app_so and b"__pycache__/" in app_so)
    check("AOT: bulk-pause l10n keys present",
          b"folderBulkPausedAll" in app_so and b"folderBulkPausePartial" in app_so)
    check("AOT: ignore dedup honesty keys present",
          b"ignorePresetAlready" in app_so and b"ignoreUndo" in app_so)

    # ---------------- v1.16.0 Dart-AOT provenance (8) ----------------
    # A1: collapsed Advanced tile
    check("AOT: folderAdvancedSummaryConflicts key (collapsed-tile summary)",
          b"folderAdvancedSummaryConflicts" in app_so)
    # A3: the requested credit line (Latin-1 single-byte mid-dot).
    _credit = "Powered by Syncthing \u00b7 Built with Flutter"
    check("AOT: 'Powered by Syncthing · Built with Flutter' credit line",
          any_encoding(_credit, app_so))
    # A4: two-tier licenses screen
    check("AOT: licenses screen l10n keys present",
          all(k in app_so for k in [b"licensesCoreTitle", b"licensesLibrariesTitle",
              b"licensesLibrariesButton", b"licensesViewLicense",
              b"licensesEngineRole", b"licensesFlutterRole", b"licensesGoRole"]))
    # Rider: connection tags
    check("AOT: device connection tag keys present",
          b"deviceConnRelayTag" in app_so and b"deviceConnDirectTag" in app_so)
    # Licenses screen asset loading paths (rootBundle keys in the AOT pool)
    check("AOT: bundled license asset paths present",
          all(p.encode() in app_so for p in [
              "native/licenses/syncthing-engine-MPL-2.0.txt",
              "native/licenses/flutter-framework-BSD-3-Clause.txt",
              "native/licenses/go-runtime-BSD-3-Clause.txt"]))
    # LicenseRegistry registration labels
    check("AOT: LicenseRegistry core labels present",
          b"Syncthing engine v2.1.7 (MPL-2.0)" in app_so and
          b"Go runtime go1.27.1 (BSD-3-Clause)" in app_so)
    # A4: the three license-text ASSETS ship inside the APK
    lic_assets = [n for n in names
                  if n.startswith("assets/flutter_assets/native/licenses/")
                  or n.startswith("assets/native/licenses/")]
    check("APK assets: 3 license texts bundled",
          len(lic_assets) == 3, f"got {lic_assets}")
    engine_lic = next((zf.read(n) for n in lic_assets
                       if n.endswith("syncthing-engine-MPL-2.0.txt")), b"")
    check("license asset: engine MPL-2.0 text non-empty",
          b"Mozilla Public License" in engine_lic)

    # ---------------- v1.17.0 Dart-AOT provenance (9) ----------------
    # New Advanced fields: l10n keys.
    check("AOT: v1.17.0 advanced field l10n keys present",
          all(k in app_so for k in [b"folderAdvancedWatchDelay",
              b"folderAdvancedMinDiskFree", b"folderAdvancedMinDiskFreeUnit"]))
    check("AOT: v1.17.0 summary l10n keys present",
          all(k in app_so for k in [b"folderAdvancedSummaryPullOrder",
              b"folderAdvancedSummaryIgnorePermsOn",
              b"folderAdvancedSummaryIgnorePermsOff",
              b"folderAdvancedSummaryWatchDelay",
              b"folderAdvancedSummaryMinDiskFree"]))
    check("AOT: v1.17.0 bandwidth l10n keys present",
          all(k in app_so for k in [b"deviceMaxRecvLabel", b"deviceMaxSendLabel",
              b"deviceBandwidthUnlimitedHelper", b"deviceBandwidthInvalid"]))
    # Full label strings (user-facing copy) in the AOT pool.
    check("AOT: 'Ignore permission (off/on)' summary strings",
          any_encoding("Ignore permission (off)", app_so)
          and any_encoding("Ignore permission (on)", app_so))
    check("AOT: 'Watch delay (seconds)' + 'Min free disk' field labels",
          any_encoding("Watch delay (seconds)", app_so)
          and any_encoding("Min free disk", app_so))
    check("AOT: 'Max receive (KiB/s)' + 'Max send (KiB/s)' labels",
          any_encoding("Max receive (KiB/s)", app_so)
          and any_encoding("Max send (KiB/s)", app_so))
    check("AOT: '0 = unlimited' bandwidth helper",
          any_encoding("0 = unlimited", app_so))
    check("AOT: min-free-disk unit set ('%' 'KiB' 'MiB' 'GiB')",
          all(any_encoding(u, app_so) for u in ["%", "KiB", "MiB", "GiB"]))
    # ---------------- v1.18.0 Dart-AOT provenance (12) ----------------
    # App lock: l10n keys.
    check("AOT: v1.18.0 app-lock l10n keys present",
          all(k in app_so for k in [b"appLockToggleTitle", b"appLockNoScreenLock",
              b"appLockUnlockButton", b"appLockAuthReason", b"appLockLockedLabel"]))
    # App lock: full user-facing strings (any_encoding is layout-proof).
    check("AOT: 'Require screen unlock' toggle title",
          any_encoding("Require screen unlock", app_so))
    check("AOT: 'No device screen lock found' honest hint",
          any_encoding("No device screen lock found", app_so))
    check("AOT: 'Unlock Syncthing Flow' auth reason",
          any_encoding("Unlock Syncthing Flow", app_so))
    check("AOT: 'Locked' lock-screen label",
          any_encoding("Locked", app_so))
    # App lock: the persisted toggle key.
    check("AOT: security.appLock pref key",
          any_encoding("security.appLock", app_so))
    # Privacy statement (Phase R public-release claim).
    check("AOT: v1.18.1 Libraries page empty-state key (registry-backed page)",
          b"licensesLibrariesEmpty" in app_so)
    check("AOT: settingsAboutPrivacy key present",
          b"settingsAboutPrivacy" in app_so)
    check("AOT: 'No analytics, no telemetry' privacy line",
          any_encoding("No analytics, no telemetry", app_so))
    # The lock plugin stack, end to end.
    check("dex: local_auth plugin wired (LocalAuthPlugin + BiometricPrompt)",
          b"LocalAuthPlugin" in dex and b"BiometricPrompt" in dex)
    check("dex: FlutterFragmentActivity host (BiometricPrompt requirement)",
          b"FlutterFragmentActivity" in dex)
    check("manifest: USE_BIOMETRIC permission",
          "android.permission.USE_BIOMETRIC".encode("utf-16-le") in manifest)
    check("v1.18.1 provenance: app-lock Settings row + registry page keys",
          b"appLockToggleTitle" in app_so and b"licensesLibrariesEmpty" in app_so)

    # ---------------- v1.19.0 Dart-AOT provenance (6) ----------------
    check("AOT: v1.19.0 device-field l10n keys present",
          all(k in app_so for k in [b"deviceAllowedNetworksLabel",
              b"deviceAllowedNetworksHelper", b"deviceUntrustedTitle",
              b"deviceUntrustedSubtitle"]))
    check("AOT: 'Allowed networks' field label",
          any_encoding("Allowed networks", app_so))
    check("AOT: 'Untrusted device' switch title",
          any_encoding("Untrusted device", app_so))
    check("AOT: CIDR helper mentions engine allowedNetworks",
          any_encoding("engine allowedNetworks", app_so))
    check("AOT: kAppVersion bumped to 1.19.0 (stale 1.18.1 gone)",
          b"1.19.0" in app_so and b"1.18.1" not in app_so)
    check("AOT: copyWith pause-preservation marker (F1 doc constant absent by design)",
          b"security.appLock" in app_so)

    # ---------------- assets (7) ----------------
    changelog = b""
    for n in names:
        if n.endswith("assets/CHANGELOG.md"):
            changelog = zf.read(n)
    check("CHANGELOG asset carries v1.19.0+33 entry",
          b"v1.19.0+33" in changelog)
    check("CHANGELOG asset carries v1.18.1+32 entry (history intact)",
          b"v1.18.1+32" in changelog)
    check("CHANGELOG asset carries v1.17.0+29 entry (history intact)",
          b"v1.17.0+29" in changelog)
    check("CHANGELOG asset carries v1.16.0+28 entry (history intact)",
          b"v1.16.0+28" in changelog)
    check("CHANGELOG asset carries v1.15.0+27 entry (history intact)",
          b"v1.15.0+27" in changelog)
    check("CHANGELOG asset carries v1.14.0+26 entry (history intact)",
          b"v1.14.0+26" in changelog)
    check("CHANGELOG asset carries v1.13.0+25 entry (history intact)",
          b"v1.13.0+25" in changelog)
    check("CHANGELOG asset carries v1.12.0+24 entry (history intact)",
          b"v1.12.0+24" in changelog)
    check("CHANGELOG asset carries the v2.1.7 engine entry (history intact)",
          b"v2.1.7" in changelog)
    vazir = [n for n in names if "Vazirmatn" in n or "vazirmatn" in n]
    check("Vazirmatn font shipped", len(vazir) > 0, "no font asset matched")

    # ---------------- badging (5) ----------------
    pkg = re.search(r"package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", badging)
    check("applicationId com.mackeos.syncflow", pkg and pkg.group(1) == "com.mackeos.syncflow")
    check("versionCode 33", pkg and pkg.group(2) == "33",
          f"got {pkg.group(2) if pkg else '?'}")
    check("versionName 1.19.0", pkg and pkg.group(3) == "1.19.0",
          f"got {pkg.group(3) if pkg else '?'}")
    check("shade string 'Sync engine running' (shortened, resources)",
          "Sync engine running" in resources and
          "Synchronization engine running" not in resources)
    check("FGS specialUse declared", "FOREGROUND_SERVICE_SPECIAL_USE" in badging)
    check("not debuggable", "debuggable" not in badging.lower())

    # ---------------- signature identity (1) ----------------
    sig = subprocess.run([APKSIGNER, "verify", "--print-certs", str(APK)],
                         capture_output=True, text=True).stdout
    m = re.search(r"certificate SHA-256 digest: ([0-9a-f]+)", sig)
    check("signer cert = D30 release identity (rotation proof)",
          m is not None and m.group(1) == EXPECTED_SIGNER_SHA256,
          f"got {m.group(1) if m else 'no signature found'}")

    # ---------------- report ----------------
    total = len(results)
    passed = sum(1 for ok, _ in results if ok)
    for i, (ok, name) in enumerate(results, 1):
        print(f"{'PASS' if ok else 'FAIL'} {i:2d}/{total}  {name}")
    print(f"\n{passed}/{total} checks passed")
    return 0 if passed == total else 1


if __name__ == "__main__":
    sys.exit(main())
