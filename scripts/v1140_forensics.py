#!/usr/bin/env python3
"""v1.14.0+26 release forensics — checks against the universal release APK.

Verifies from the ARTIFACT itself (never the source tree):
  * all v1.12.0 provenance carried forward (share-target filters/classes/
    channel methods, WebGUI + updates l10n keys, repo URL, parameterized
    legal line with the stale v2.1.6 literal absent),
  * v1.13.0 split-brain bugfix: MainActivity launches with launchMode =
    singleTask (0x2) in the BINARY manifest — the split-brain share defect
    root cause (singleTop spawning a second isolate) cannot regress silently,
  * v1.13.0 honest-failure guard: the "Engine is not ready" mutation error
    string is in the AOT (the _client! crash-class fix),
  * v1.13.0 GUI credentials: the /rest/config/gui REST path and the new
    Security l10n keys in the AOT,
  * native payload: three ABIs, engine v2.1.7 (unchanged since v1.11.2),
  * assets: CHANGELOG carrying the v1.13.0+25 entry (history intact),
  * badging: applicationId, versionName 1.13.0, versionCode 25,
    specialUse FGS, NOT debuggable,
  * signature: signer cert SHA-256 = repo-pinned keystore (in-place update).

Exit code 0 only when every check passes.
"""
import re
import subprocess
import sys
import zipfile
from pathlib import Path

APK = Path(sys.argv[1] if len(sys.argv) > 1 else "build/app/outputs/flutter-apk/app-release.apk")
AAPT2 = "/home/z/my-project/toolchain/android-sdk/build-tools/36.0.0/aapt2"
APKSIGNER = "/home/z/my-project/toolchain/android-sdk/build-tools/36.0.0/apksigner"
EXPECTED_SIGNER_SHA256 = "585876aeaed29e02628fdaa1c3e80e62a6797c521013f58ea85a275db541f47b"

results: list[tuple[bool, str]] = []


def check(name: str, ok: bool, detail: str = "") -> None:
    results.append((ok, f"{name}" + (f" — {detail}" if detail and not ok else "")))


def dex_bytes(zf: zipfile.ZipFile) -> bytes:
    blob = b""
    for n in zf.namelist():
        if re.fullmatch(r"classes\d*\.dex", n):
            blob += zf.read(n)
    return blob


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
    # launchMode lives as an integer attr in the compiled binary manifest;
    # singleTask = 2. Parse the aapt2 xmltree output for the activity node.
    xmltree = subprocess.run(
        [AAPT2, "dump", "xmltree", "--file", "AndroidManifest.xml", str(APK)],
        capture_output=True, text=True).stdout
    lm = re.search(r"android:launchMode\(0x[0-9a-f]+\)=([0-9]+)", xmltree)
    check("manifest launchMode = singleTask (2, was singleTop 1)",
          lm is not None and lm.group(1) == "2",
          f"got {lm.group(1) if lm else 'None'}")
    # The string contains an em dash -> stored UTF-16-LE in the Dart pool
    # (same encoding class as the (c) strings pinned in earlier rounds).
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

    # ---------------- v1.14.0 provenance (10) ----------------
    # Residual second-task bug: MainActivity carries the explicit package
    # taskAffinity in the BINARY manifest (aliases inherit the target's).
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

    # ---------------- assets (5) ----------------
    changelog = b""
    for n in names:
        if n.endswith("assets/CHANGELOG.md"):
            changelog = zf.read(n)
    check("CHANGELOG asset carries v1.14.0+26 entry",
          b"v1.14.0+26" in changelog)
    check("CHANGELOG asset carries v1.13.0+25 entry (history intact)",
          b"v1.13.0+25" in changelog)
    check("CHANGELOG asset carries v1.12.0+24 entry (history intact)",
          b"v1.12.0+24" in changelog)
    check("CHANGELOG asset carries v1.11.4+23 entry (history intact)",
          b"v1.11.4+23" in changelog)
    check("CHANGELOG asset carries the v2.1.7 engine entry (history intact)",
          b"v2.1.7" in changelog)
    vazir = [n for n in names if "Vazirmatn" in n or "vazirmatn" in n]
    check("Vazirmatn font shipped", len(vazir) > 0, "no font asset matched")

    # ---------------- badging (5) ----------------
    pkg = re.search(r"package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", badging)
    check("applicationId com.mackeos.syncflow", pkg and pkg.group(1) == "com.mackeos.syncflow")
    check("versionCode 26", pkg and pkg.group(2) == "26",
          f"got {pkg.group(2) if pkg else '?'}")
    check("versionName 1.14.0", pkg and pkg.group(3) == "1.14.0",
          f"got {pkg.group(3) if pkg else '?'}")
    check("FGS specialUse declared", "FOREGROUND_SERVICE_SPECIAL_USE" in badging)
    check("not debuggable", "debuggable" not in badging.lower())

    # ---------------- signature identity (1) ----------------
    sig = subprocess.run([APKSIGNER, "verify", "--print-certs", str(APK)],
                         capture_output=True, text=True).stdout
    m = re.search(r"certificate SHA-256 digest: ([0-9a-f]+)", sig)
    check("signer cert = pinned keystore identity (in-place update)",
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
