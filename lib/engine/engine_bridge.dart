/// Typed Dart-side bridge to the native engine host.
///
/// Wraps the MethodChannel control plane and the state/log EventChannels.
/// Pure transport: no business logic, no fake states — every value comes
/// from the platform side.
library;

import 'dart:async';

import 'package:flutter/services.dart';

import 'engine_state.dart';

class BootstrapInfo {
  const BootstrapInfo({
    required this.configExists,
    required this.configDir,
    required this.binaryPath,
    required this.abi,
    this.versionName = '',
    this.versionCode = 0,
  });

  final bool configExists;
  final String configDir;
  final String binaryPath;
  final String abi;

  /// Platform-reported build identity. Cross-checked in the dashboard against
  /// the compile-time [kAppVersionLabel] so a stale/mismatched APK is
  /// immediately visible on device (defense in depth for regressions).
  final String versionName;
  final int versionCode;
}

class GuiConfigInfo {
  const GuiConfigInfo({required this.guiAddress, required this.apiKey});

  final String guiAddress;
  final String apiKey;
}

/// POST_NOTIFICATIONS runtime-permission state as reported by the platform.
///
/// On API < 33 `granted` is always true (notifications are implicitly
/// allowed). On 33+ `granted` is null while the system dialog is pending.
class NotificationPermissionInfo {
  const NotificationPermissionInfo({
    required this.asked,
    required this.granted,
    required this.sdkInt,
    this.error,
  });

  /// True when the request call actually raised the system dialog this time.
  final bool asked;
  final bool? granted;
  final int sdkInt;

  /// Non-null when the platform could not even ask (e.g. no foreground
  /// activity attached) — surfaced honestly instead of a fake success.
  final String? error;
}

class PlatformExceptionWithCode implements Exception {
  PlatformExceptionWithCode(this.code, this.message);
  final String code;
  final String? message;

  @override
  String toString() => 'PlatformException($code): $message';
}

class EngineBridge {
  EngineBridge({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.mackeos.syncflow/engine');

  final MethodChannel _channel;

  Stream<EngineSnapshot>? _stateStream;
  Stream<String>? _logStream;

  Future<BootstrapInfo> bootstrap() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('bootstrap')
        .then(_requireMap);
    return BootstrapInfo(
      configExists: map['configExists'] as bool? ?? false,
      configDir: map['configDir'] as String? ?? '',
      binaryPath: map['binaryPath'] as String? ?? '',
      abi: map['abi'] as String? ?? 'unknown',
      versionName: map['versionName'] as String? ?? '',
      versionCode: map['versionCode'] as int? ?? 0,
    );
  }

  /// Runs engine-side `generate` when config.xml is absent. Blocking.
  Future<bool> ensureConfig() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('ensureConfig')
        .then(_requireMap);
    return map['configReady'] as bool? ?? false;
  }

  Future<GuiConfigInfo> getConfigInfo() async {
    try {
      final map = await _channel
          .invokeMethod<Map<Object?, Object?>>('getConfigInfo')
          .then(_requireMap);
      return GuiConfigInfo(
        guiAddress: map['guiAddress'] as String? ?? '',
        apiKey: map['apiKey'] as String? ?? '',
      );
    } on PlatformException catch (e) {
      throw PlatformExceptionWithCode(e.code, e.message);
    }
  }

  Future<String?> getCertFingerprint() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('getCertFingerprint')
        .then(_requireMap);
    return map['sha256'] as String?;
  }

  Future<bool> startEngine() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('startEngine')
        .then(_requireMap);
    return map['accepted'] as bool? ?? false;
  }

  Future<bool> stopEngine() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('stopEngine')
        .then(_requireMap);
    return map['accepted'] as bool? ?? false;
  }

  Future<bool> restartEngine() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('restartEngine')
        .then(_requireMap);
    return map['accepted'] as bool? ?? false;
  }

  Future<EngineSnapshot> getEngineState() async {
    final map = await _channel.invokeMethod<Map<Object?, Object?>>('getEngineState');
    return EngineSnapshot.fromMap(map);
  }

  Future<List<String>> getRecentLogs() async {
    final list = await _channel.invokeMethod<List<Object?>>('getRecentLogs');
    return list?.whereType<String>().toList() ?? const [];
  }

  /// Asks the Android 13+ POST_NOTIFICATIONS runtime permission. No-op on
  /// older APIs (notifications implicitly allowed). Called from the M2
  /// onboarding flow after the user has read the explanation.
  Future<NotificationPermissionInfo> requestNotificationPermission() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('requestNotificationPermission')
        .then(_requireMap);
    return _permissionInfo(map);
  }

  /// Reads the current notification-permission state without asking.
  Future<NotificationPermissionInfo> getNotificationPermissionState() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('getNotificationPermissionState')
        .then(_requireMap);
    return _permissionInfo(map);
  }

  // ---------------------- M5: background hardening / Web GUI / backup ----

  /// Battery-optimization state (M5, D18). `ignoring` true = the OS will not
  /// aggressively stop this app's background work.
  Future<BatteryOptimizationState> getBatteryOptimizationState() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('getBatteryOptimizationState')
        .then(_requireMap);
    return BatteryOptimizationState(
      ignoring: map['ignoring'] as bool? ?? false,
      sdkInt: map['sdkInt'] as int? ?? 0,
    );
  }

  /// Raises the system "ignore battery optimizations" dialog (M5, D18).
  /// The final grant cannot be observed synchronously — re-read
  /// [getBatteryOptimizationState] when the user returns.
  Future<BatteryExemptionRequest> requestBatteryOptimizationExemption() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('requestBatteryOptimizationExemption')
        .then(_requireMap);
    return BatteryExemptionRequest(
      opened: map['opened'] as bool? ?? false,
      fallback: map['fallback'] as bool? ?? false,
      error: map['error'] as String?,
    );
  }

  /// The engine Web GUI URL for the external browser (M5, D7). Never
  /// contains the API key.
  Future<String> getWebGuiUrl() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('getWebGuiUrl')
        .then(_requireMap);
    return map['url'] as String? ?? '';
  }

  /// Opens the engine Web GUI in the external browser. Returns what was
  /// OBSERVED (browser opened / absent), never a claim the page loaded.
  Future<SystemActionOutcome> openWebGui() async {
    try {
      final map = await _channel
          .invokeMethod<Map<Object?, Object?>>('openWebGui')
          .then(_requireMap);
      return SystemActionOutcome(
        opened: map['opened'] as bool? ?? false,
        error: map['error'] as String?,
      );
    } on PlatformException catch (e) {
      throw PlatformExceptionWithCode(e.code, e.message);
    }
  }

  /// Writes the engine configuration backup ZIP to [uri] (a user-chosen
  /// SAF destination). Sizes/counts only in the result — no secrets.
  Future<ConfigBackupExportResult> exportConfigBackup(String uri) async {
    final map = await _channel.invokeMethod<Map<Object?, Object?>>(
      'exportConfigBackup',
      {'uri': uri},
    ).then(_requireMap);
    return ConfigBackupExportResult(
      fileCount: map['fileCount'] as int? ?? 0,
      totalBytes: map['totalBytes'] as int? ?? 0,
    );
  }

  /// Reads a backup ZIP's structure WITHOUT applying it (confirmation-dialog
  /// data: entry presence + top-level device/folder counts + manifest).
  Future<ConfigBackupContents> inspectConfigBackup(String uri) async {
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        'inspectConfigBackup',
        {'uri': uri},
      ).then(_requireMap);
      return ConfigBackupContents(
        hasConfigXml: map['hasConfigXml'] as bool? ?? false,
        hasCertPem: map['hasCertPem'] as bool? ?? false,
        hasKeyPem: map['hasKeyPem'] as bool? ?? false,
        deviceCount: map['deviceCount'] as int? ?? 0,
        folderCount: map['folderCount'] as int? ?? 0,
        manifest: map['manifest'] as String?,
      );
    } on PlatformException catch (e) {
      throw PlatformExceptionWithCode(e.code, e.message);
    }
  }

  /// Replaces the engine configuration with a backup ZIP. The platform side
  /// refuses while the engine is running (code engineRunning), validates the
  /// staged config, keeps a safety copy of the previous files, and rolls
  /// back automatically on any failure.
  Future<ConfigImportResult> importConfigBackup(String uri) async {
    try {
      final map = await _channel.invokeMethod<Map<Object?, Object?>>(
        'importConfigBackup',
        {'uri': uri},
      ).then(_requireMap);
      return ConfigImportResult(
        restored: (map['restored'] as List<Object?>?)?.whereType<String>().toList() ?? const [],
        backupDir: map['backupDir'] as String? ?? '',
      );
    } on PlatformException catch (e) {
      throw PlatformExceptionWithCode(e.code, e.message);
    }
  }

  // ------------------- v1.11.0 (WS-A): always-on background ---------------

  /// Reads the full background-behavior state (conditions, switches, live
  /// suspension). Native store is the source of truth.
  Future<SyncConditions> getSyncConditions() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('getSyncConditions')
        .then(_requireMap);
    return SyncConditions.fromMap(map);
  }

  /// Persists the run conditions and triggers immediate enforcement via the
  /// service. Returns the state as now stored natively.
  Future<SyncConditions> setSyncConditions({bool? wifiOnly, bool? chargingOnly}) async {
    final map = await _channel.invokeMethod<Map<Object?, Object?>>(
      'setSyncConditions',
      {
        'wifiOnly': ?wifiOnly,
        'chargingOnly': ?chargingOnly,
      },
    ).then(_requireMap);
    return SyncConditions.fromMap(map);
  }

  /// Sets the resume-after-boot switch (default ON, persisted natively so
  /// the boot receiver reads it with no Dart isolate alive).
  Future<void> setResumeAfterBoot(bool enabled) async {
    await _channel.invokeMethod<Map<Object?, Object?>>(
      'setResumeAfterBoot',
      {'enabled': enabled},
    );
  }

  /// Sets the event-notifications switch (sync completed / engine restarted
  /// / new device pending approval on the `sync_events` channel).
  Future<void> setEventsEnabled(bool enabled) async {
    await _channel.invokeMethod<Map<Object?, Object?>>(
      'setEventsEnabled',
      {'enabled': enabled},
    );
  }

  /// Opens the manufacturer's autostart / background-restrictions screen
  /// when one is known for this OEM; falls back to the app's system details
  /// page. Returns what was OBSERVED, never a claim about the outcome.
  Future<SystemActionOutcome> openOemAutostartSettings() async {
    final map = await _channel
        .invokeMethod<Map<Object?, Object?>>('openOemAutostartSettings')
        .then(_requireMap);
    return SystemActionOutcome(
      opened: map['opened'] as bool? ?? false,
      error: map['error'] as String?,
    );
  }

  NotificationPermissionInfo _permissionInfo(Map<Object?, Object?> map) {
    return NotificationPermissionInfo(
      asked: map['asked'] as bool? ?? false,
      granted: map['granted'] as bool?,
      sdkInt: map['sdkInt'] as int? ?? 0,
      error: map['error'] as String?,
    );
  }

  Stream<EngineSnapshot> get stateStream {
    _stateStream ??= EventChannel('com.mackeos.syncflow/engine/state')
        .receiveBroadcastStream()
        .map(EngineSnapshot.fromMap);
    return _stateStream!;
  }

  Stream<String> get logStream {
    _logStream ??= EventChannel('com.mackeos.syncflow/engine/logs')
        .receiveBroadcastStream()
        .map((event) => event?.toString() ?? '');
    return _logStream!;
  }
}

Map<Object?, Object?> _requireMap(Object? value) {
  if (value is Map<Object?, Object?>) return value;
  throw const FormatException('bridge returned no map');
}

/// Battery-optimization exemption state (M5, D18).
class BatteryOptimizationState {
  const BatteryOptimizationState({required this.ignoring, required this.sdkInt});

  /// True when the OS exempts this app from battery optimizations.
  final bool ignoring;
  final int sdkInt;
}

/// Outcome of RAISING the exemption dialog — not of the user's answer.
/// The final state must be re-read via [BatteryOptimizationState].
class BatteryExemptionRequest {
  const BatteryExemptionRequest({required this.opened, required this.fallback, this.error});

  final bool opened;

  /// True when the direct dialog was unavailable and the general
  /// battery-optimization settings list was opened instead.
  final bool fallback;
  final String? error;
}

/// What the platform OBSERVED when firing a system intent (browser, dialog):
/// never a claim about what happened afterwards.
class SystemActionOutcome {
  const SystemActionOutcome({required this.opened, this.error});
  final bool opened;
  final String? error;
}

class ConfigBackupExportResult {
  const ConfigBackupExportResult({required this.fileCount, required this.totalBytes});
  final int fileCount;
  final int totalBytes;
}

/// Structure of a backup archive as reported by the platform inspector —
/// presence flags and COUNTS only; the archive's secret values never cross
/// the channel.
class ConfigBackupContents {
  const ConfigBackupContents({
    required this.hasConfigXml,
    required this.hasCertPem,
    required this.hasKeyPem,
    required this.deviceCount,
    required this.folderCount,
    this.manifest,
  });

  final bool hasConfigXml;
  final bool hasCertPem;
  final bool hasKeyPem;

  /// Top-level `<device>` entries (local device + peers; folder members
  /// excluded). 0 when config.xml is absent.
  final int deviceCount;
  final int folderCount;
  final String? manifest;

  bool get restorable => hasConfigXml;
}

class ConfigImportResult {
  const ConfigImportResult({required this.restored, required this.backupDir});

  /// Names of the files that were replaced (e.g. config.xml, cert.pem…).
  final List<String> restored;

  /// Name of the directory (inside the engine home) keeping the previous
  /// files as a safety copy.
  final String backupDir;
}

/// v1.11.0 (WS-A): full background-behavior state as persisted natively.
///
/// The native side is the single source of truth — the boot receiver, the
/// foreground service and the run-condition enforcement all read the same
/// SharedPreferences-backed store; this snapshot only mirrors it for the UI.
class SyncConditions {
  const SyncConditions({
    required this.wifiOnly,
    required this.chargingOnly,
    required this.suspended,
    required this.suspendReason,
    required this.resumeAfterBoot,
    required this.eventsEnabled,
  });

  /// Pause all folders while no Wi-Fi (unmetered) network is available.
  final bool wifiOnly;

  /// Pause all folders while the device is not charging.
  final bool chargingOnly;

  /// Live state: folders are currently paused by this feature (or the
  /// notification's Stop All button).
  final bool suspended;

  /// Why the suspension is active — one of: none, no_wifi, not_charging,
  /// no_wifi_or_charger, manual.
  final String suspendReason;

  /// Resume the engine after boot / app update (default ON).
  final bool resumeAfterBoot;

  /// Post sync-completed / restart / pending-device events (default ON).
  final bool eventsEnabled;

  static SyncConditions fromMap(Map<Object?, Object?> map) => SyncConditions(
        wifiOnly: map['wifiOnly'] as bool? ?? false,
        chargingOnly: map['chargingOnly'] as bool? ?? false,
        suspended: map['suspended'] as bool? ?? false,
        suspendReason: map['suspendReason'] as String? ?? 'none',
        resumeAfterBoot: map['resumeAfterBoot'] as bool? ?? true,
        eventsEnabled: map['eventsEnabled'] as bool? ?? true,
      );
}
