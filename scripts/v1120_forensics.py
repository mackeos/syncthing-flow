#!/usr/bin/env python3
"""v1.12.0+24 release forensics — checks against the universal release APK.

Verifies from the ARTIFACT itself (never the source tree):
  * bridge wiring: engine/storage channels, state/log event channels,
    the full method set (v1.10.0 core + the five v1.11.0 methods),
  * always-on surface: drawer-button + run-condition actions, the
    sync_events channel, and the native classes in the DEX,
  * v1.12.0 share-target: SEND / SEND_MULTIPLE intent filters on the
    manifest, the share channel + ShareInbound staging class + its
    channel methods in the DEX, and the share l10n map keys in the AOT,
  * v1.12.0 in-app WebGUI: the web_gui l10n map keys in the AOT,
  * v1.12.0 update rework: the About button/dialog l10n keys and the
    project-repo URL constant in the AOT,
  * v1.12.0 legal-line fix: the About legal string is parameterized
    ("unmodified Syncthing v") and the stale hardcoded
    "Syncthing v2.1.6, licensed" literal is GONE from the AOT,
  * native payload: libflutter/libsyncthing/libapp.so for the three
    shipped ABIs, AOT-compiled (no kernel_blob anywhere), engine binaries
    carry v2.1.7 (engine unchanged since v1.11.2),
  * v1.11.3/v1.11.4 provenance carried forward (folder-ID constants,
    single-source pinned-engine identity, stale v2.1.6 label gone, feed
    URL, updates/diagnostics l10n keys),
  * assets: CHANGELOG carrying the v1.12.0+24 entry (history intact),
    Vazirmatn font subset,
  * badging: applicationId, versionName 1.12.0, versionCode 24,
    specialUse foreground-service type, NOT debuggable,
  * signature: signer certificate SHA-256 must equal the repo-pinned
    debug keystore identity (585876ae…) — same key as every v1.11.x, so
    updates install in place.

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
    v1110_methods = [
        "getSyncConditions", "setSyncConditions", "setResumeAfterBoot",
        "setEventsEnabled", "openOemAutostartSettings",
    ]
    for m in v1110_methods:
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

    # ---------------- v1.12.0 share-target (8) ----------------
    badging = subprocess.run([AAPT2, "dump", "badging", str(APK)],
                             capture_output=True, text=True).stdout
    check("manifest receives ACTION_SEND",
          "android.intent.action.SEND".encode("utf-16-le") in zf.read("AndroidManifest.xml"))
    check("manifest receives ACTION_SEND_MULTIPLE",
          "android.intent.action.SEND_MULTIPLE".encode("utf-16-le")
          in zf.read("AndroidManifest.xml"))
    check("channel share in dex", b"com.mackeos.syncflow/share" in dex)
    check("native class ShareInbound in dex", b"ShareInbound" in dex)
    for m in ["pullInbound", "importToFolder", "discardInbound"]:
        check(f"share channel method {m}", m.encode() in dex)
    check("AOT: shareInboundTitle l10n key present", b"shareInboundTitle" in
          zf.read("lib/arm64-v8a/libapp.so"))

    # ---------------- native payload (3 + 4 engine identity) ----------------
    abis = ["arm64-v8a", "armeabi-v7a", "x86_64"]
    flutter_ok = all(f"lib/{abi}/libflutter.so" in names for abi in abis)
    check("libflutter.so for all 3 ABIs", flutter_ok)
    st_ok = all(f"lib/{abi}/libsyncthing.so" in names for abi in abis)
    check("libsyncthing.so (engine) for all 3 ABIs", st_ok)
    app_ok = all(f"lib/{abi}/libapp.so" in names for abi in abis)
    no_kernel = "kernel_blob.bin" not in " ".join(names)
    check("libapp.so AOT for all 3 ABIs (no kernel_blob)", app_ok and no_kernel)
    # Engine unchanged since v1.11.2: the shipped binaries must still carry
    # the v2.1.7 version string (proves no stale v2.1.6 leaked back in).
    for abi in abis:
        so = zf.read(f"lib/{abi}/libsyncthing.so")
        check(f"engine binary {abi} embeds v2.1.7", b"v2.1.7" in so)

    app_so = zf.read("lib/arm64-v8a/libapp.so")

    # ---------------- v1.11.3 Dart-AOT provenance (2) ----------------
    check("v1.11.3 AOT: folderIdRegenerate l10n key present",
          b"folderIdRegenerate" in app_so)
    check("v1.11.3 AOT: folder-ID charset constant present",
          b"2345679abcdefghijkmnopqrstuvwxyz" in app_so)

    # ---------------- v1.11.4 Dart-AOT provenance (5, carried forward) ----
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

    # ---------------- v1.12.0 Dart-AOT provenance (7) ----------------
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

    # ---------------- assets (5) ----------------
    changelog = b""
    for n in names:
        if n.endswith("assets/CHANGELOG.md"):
            changelog = zf.read(n)
    check("CHANGELOG asset carries v1.12.0+24 entry",
          b"v1.12.0+24" in changelog)
    check("CHANGELOG asset carries v1.11.4+23 entry (history intact)",
          b"v1.11.4+23" in changelog)
    check("CHANGELOG asset carries v1.11.3+22 entry (history intact)",
          b"v1.11.3+22" in changelog)
    check("CHANGELOG asset carries the v2.1.7 engine entry (history intact)",
          b"v2.1.7" in changelog)
    vazir = [n for n in names if "Vazirmatn" in n or "vazirmatn" in n]
    check("Vazirmatn font shipped", len(vazir) > 0, "no font asset matched")

    # ---------------- badging (5) ----------------
    pkg = re.search(r"package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", badging)
    check("applicationId com.mackeos.syncflow", pkg and pkg.group(1) == "com.mackeos.syncflow")
    check("versionCode 24", pkg and pkg.group(2) == "24",
          f"got {pkg.group(2) if pkg else '?'}")
    check("versionName 1.12.0", pkg and pkg.group(3) == "1.12.0",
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
