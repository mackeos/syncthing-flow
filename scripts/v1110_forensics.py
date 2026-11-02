#!/usr/bin/env python3
"""v1.11.0+19 release forensics — 37 checks against the universal release APK.

Verifies from the ARTIFACT itself (never the source tree):
  * bridge wiring: engine/storage channels, state/log event channels,
    the full method set (v1.10.0 core + the five v1.11.0 methods),
  * always-on surface: drawer-button + run-condition actions, the
    sync_events channel, and the new native classes in the DEX,
  * native payload: libflutter/libsyncthing/libapp.so for the three
    shipped ABIs, AOT-compiled (no kernel_blob anywhere),
  * assets: CHANGELOG carrying the new release entry + delivery notes,
    Vazirmatn font subset,
  * badging: applicationId, versionName 1.11.0, versionCode 19,
    specialUse foreground-service type, NOT debuggable.

Exit code 0 only when every check passes.
"""
import re
import subprocess
import sys
import zipfile
from pathlib import Path

APK = Path(sys.argv[1] if len(sys.argv) > 1 else "build/app/outputs/flutter-apk/app-release.apk")
AAPT2 = "/home/z/android-sdk/build-tools/36.0.0/aapt2"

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

    # ---------------- method set (6) ----------------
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

    # ---------------- always-on surface (12) ----------------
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
                "FolderSuspender", "StatusPoller", "EventNotifier",
                "EngineRest", "BootReceiver", "EngineService"]:
        check(f"native class {cls}", cls.encode() in dex)

    # ---------------- native payload (3) ----------------
    abis = ["arm64-v8a", "armeabi-v7a", "x86_64"]
    flutter_ok = all(f"lib/{abi}/libflutter.so" in names for abi in abis)
    check("libflutter.so for all 3 ABIs", flutter_ok)
    st_ok = all(f"lib/{abi}/libsyncthing.so" in names for abi in abis)
    check("libsyncthing.so (engine) for all 3 ABIs", st_ok)
    app_ok = all(f"lib/{abi}/libapp.so" in names for abi in abis)
    no_kernel = "kernel_blob.bin" not in " ".join(names)
    check("libapp.so AOT for all 3 ABIs (no kernel_blob)", app_ok and no_kernel)

    # ---------------- assets (2) ----------------
    changelog = b""
    for n in names:
        if n.endswith("assets/CHANGELOG.md"):
            changelog = zf.read(n)
    check("CHANGELOG asset carries v1.11.0+19 entry",
          b"v1.11.0+19" in changelog)
    check("CHANGELOG asset carries delivery notes (one-time reinstall)",
          b"One-time reinstall required" in changelog and b"universal release" in changelog.lower())
    vazir = [n for n in names if "Vazirmatn" in n or "vazirmatn" in n]
    check("Vazirmatn font shipped", len(vazir) > 0, "no font asset matched")

    # ---------------- badging (5) ----------------
    badging = subprocess.run([AAPT2, "dump", "badging", str(APK)],
                             capture_output=True, text=True).stdout
    pkg = re.search(r"package: name='([^']+)' versionCode='([^']+)' versionName='([^']+)'", badging)
    check("applicationId com.mackeos.syncflow", pkg and pkg.group(1) == "com.mackeos.syncflow")
    check("versionCode 19", pkg and pkg.group(2) == "19",
          f"got {pkg.group(2) if pkg else '?'}")
    check("versionName 1.11.0", pkg and pkg.group(3) == "1.11.0",
          f"got {pkg.group(3) if pkg else '?'}")
    check("FGS specialUse declared", "FOREGROUND_SERVICE_SPECIAL_USE" in badging)
    check("not debuggable", "debuggable" not in badging.lower())

    # ---------------- manifest service property ----------------
    # covered by the FOREGROUND_SERVICE_SPECIAL_USE badging check above

    # ---------------- report ----------------
    total = len(results)
    passed = sum(1 for ok, _ in results if ok)
    for i, (ok, name) in enumerate(results, 1):
        print(f"{'PASS' if ok else 'FAIL'} {i:2d}/{total}  {name}")
    print(f"\n{passed}/{total} checks passed")
    return 0 if passed == total else 1


if __name__ == "__main__":
    sys.exit(main())
