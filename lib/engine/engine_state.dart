/// Engine state model shared between the platform bridge and the UI.
///
/// Mirrors the native state machine (EngineManager.State): INIT, STARTING,
/// ACTIVE, DISABLED, ERROR — the proven upstream lifecycle
/// (syncthing/syncthing-android `service/SyncthingService.java`).
library;

enum EngineStatus { unknown, init, starting, active, disabled, error }

EngineStatus engineStatusFromName(String? name) {
  switch (name) {
    case 'INIT':
      return EngineStatus.init;
    case 'STARTING':
      return EngineStatus.starting;
    case 'ACTIVE':
      return EngineStatus.active;
    case 'DISABLED':
      return EngineStatus.disabled;
    case 'ERROR':
      return EngineStatus.error;
    default:
      return EngineStatus.unknown;
  }
}

/// Immutable snapshot of the engine state received over the state EventChannel.
class EngineSnapshot {
  const EngineSnapshot({
    required this.status,
    this.detail,
    this.exitCode,
  });

  final EngineStatus status;
  final String? detail;
  final int? exitCode;

  factory EngineSnapshot.fromMap(Object? map) {
    final data = map as Map<Object?, Object?>?;
    if (data == null) {
      return const EngineSnapshot(status: EngineStatus.unknown);
    }
    return EngineSnapshot(
      status: engineStatusFromName(data['state'] as String?),
      detail: data['detail'] as String?,
      exitCode: data['exitCode'] as int?,
    );
  }

  bool get isRunning => status == EngineStatus.active || status == EngineStatus.starting;
}
