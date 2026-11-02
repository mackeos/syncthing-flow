#!/usr/bin/env python3
"""v1.11.4+23 release forensics — checks against the universal release APK.

Verifies from the ARTIFACT itself (never the source tree):
  * bridge wiring: engine/storage channels, state/log event channels,
    the full method set (v1.10.0 core + the five v1.11.0 methods),
  * always-on surface: drawer-button + run-condition actions, the
    sync_events channel, and the native classes in the DEX (incl. the
    v1.11.1 SuspensionDecision decision object),
  * native payload: libflutter/libsyncthing/libapp.so for the three
    shipped ABIs, AOT-compiled (no kernel_blob anywhere), and the
    embedded engine binaries carry the v2.1.7 version string (engine
    unchanged from v1.11.2),
  * v1.11.3 provenance: the Dart AOT image carries the folder-ID
    generator's l10n key and its engine-derived charset constant,
  * v1.11.4 provenance: the Dart AOT image carries the single-source
    pinned-engine identity constant (Syncthing v2.1.7 label) and the
    stale v2.1.6 UI literal is GONE, the update-feed URL constant, and
    the updates/diagnostics l10n map keys,
  * assets: CHANGELOG carrying the v1.11.4+23 release entry (and the
    v1.11.3 engine-bump history still bundled), Vazirmatn font subset,
  * badging: applicationId, versionName 1.11.4, versionCode 23,
    specialUse foreground-service type, NOT debuggable,
  * signature: signer certificate SHA-256 must equal the repo-pinned
    debug keystore identity (585876ae…) — the same key the user's
    installed v1.11.x carries, so updates install in place.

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

    # ---------------- v1.11.3 Dart-AOT provenance (2) ----------------
    # The folder-ID generator ships as Dart AOT inside libapp.so: its l10n
    # key (used as a map key by the language-map layer) and the engine-
    # derived charset constant are string literals in that image.
    app_so = zf.read("lib/arm64-v8a/libapp.so")
    check("v1.11.3 AOT: folderIdRegenerate l10n key present",
          b"folderIdRegenerate" in app_so)
    check("v1.11.3 AOT: folder-ID charset constant present",
          b"2345679abcdefghijkmnopqrstuvwxyz" in app_so)

    # ---------------- v1.11.4 Dart-AOT provenance (5) ----------------
    # The stale-literal fix: the pinned-engine identity now ships as ONE
    # constant (label string in the AOT image) and the old duplicated UI
    # literal is gone; the update checker's feed URL and the new l10n map
    # keys are present as well.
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

    # ---------------- assets (4) ----------------
    changelog = b""
    for n in names:
        if n.endswith("assets/CHANGELOG.md"):
            changelog = zf.read(n)
    check("CHANGELOG asset carries v1.11.4+23 entry",
          b"v1.11.4+23" in changelog)
    check("CHANGELOG asset carries v1.11.3+22 entry (history intact)",
          b"v1.11.3+22" in changelog)
    check("CHANGELOG asset carries the v2.1.7 engine entry (history intact)",
          b"v2.1.7" in changelog)
    check("CHANGELOG asset carries delivery notes (one-time reinstall)",
          b"One-time reinstall required" in changelog and b"universal release" in changelog.lower())
    vazir = [n for n in names if "Vazirmatn" in n or "vazirmatn" in n]
    check("Vazirmatn font shipped", len(vazir) > 0, "no font asset matched")

    # ---------------- badging (5) ----------------
    badging = subprocess.run([AAPT2, "dump", "badging", str(APK)],
                             capture_output=True, text=True).stdout
    pkg = re.search(r"package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", badging)
    check("applicationId com.mackeos.syncflow", pkg and pkg.group(1) == "com.mackeos.syncflow")
    check("versionCode 23", pkg and pkg.group(2) == "23",
          f"got {pkg.group(2) if pkg else '?'}")
    check("versionName 1.11.4", pkg and pkg.group(3) == "1.11.4",
          f"got {pkg.group(3) if pkg else '?'}")
    check("FGS specialUse declared", "FOREGROUND_SERVICE_SPECIAL_USE" in badging)
    check("not debuggable", "debuggable" not in badging.lower())

    # ---------------- signature identity (1) ----------------
    # The signer cert MUST equal the repo-pinned keystore identity, which is
    # also the key that signed the user's installed v1.11.x (in-place
    # update). A mismatch here means the keystore recovery or pinning broke.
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
