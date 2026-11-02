/// Live dashboard controller: polls the engine REST API while the engine is
/// ACTIVE and REST authentication has been proven, aggregating folder state,
/// device connections, transfer rates, and the event feed.
///
/// Honesty contract (no fake data, no fake success):
///   * every value comes from a real engine response — the verified v2.1.6
///     shapes are captured in test/fixtures/m2-*.json;
///   * engine v2.1.6 removed the v1-era per-connection rate fields, so rates
///     are COMPUTED here from byte-total deltas between consecutive polls
///     (clamped at zero — the engine resets totals on restart);
///   * when a section read fails, that section's error is surfaced and its
///     last good data is retained — the dashboard never invents values;
///   * polling only runs while the engine is ACTIVE and REST auth is proven,
///     so the dashboard never races the first-run TLS pin healing.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'engine_controller.dart';
import 'engine_state.dart';
import 'rest_client.dart';
import 'sync_models.dart';

/// Result of one polling cycle; null fields mean "never read successfully".
class DashboardSnapshot {
  DashboardSnapshot({
    required this.updatedAt,
    this.folderConfigs = const [],
    this.deviceConfigs = const [],
    this.folderStatuses = const {},
    this.folderErrors = const {},
    this.deviceConnections = const {},
    this.deviceRates = const {},
    this.systemStatus,
    this.systemStatusAt,
    this.recentEvents = const [],
    this.totalInBytes = 0,
    this.totalOutBytes = 0,
    this.inRate,
    this.outRate,
    this.connectionsError,
    this.configError,
    this.eventsError,
    this.statusError,
    this.deviceCompletion = const {},
  });

  final DateTime updatedAt;

  List<FolderConfig> folderConfigs;
  List<DeviceConfig> deviceConfigs;
  Map<String, FolderStatus> folderStatuses;

  /// Per-folder read failures of the LAST cycle (id -> message); cleared on
  /// the next successful read of that folder.
  Map<String, String> folderErrors;

  Map<String, DeviceConnection> deviceConnections;

  /// Computed per-device rates (bytes/s), keyed by device ID.
  Map<String, DeviceRate> deviceRates;

  SystemStatus? systemStatus;

  /// Wall-clock time the [systemStatus] response was READ (v1.8.0). The
  /// uptime anchor: /rest/system/status reports uptimeSeconds as of ITS own
  /// read moment, which can trail [updatedAt] (cycle start) by hundreds of
  /// milliseconds of connections/config/folder reads — anchoring uptime to
  /// updatedAt instead produced a visible per-poll stutter.
  /// Null when the status read failed.
  DateTime? systemStatusAt;

  /// Newest last, capped ring of engine events.
  List<EngineEvent> recentEvents;

  int totalInBytes;
  int totalOutBytes;

  /// Computed aggregate rates (bytes/s); null until the second sample.
  double? inRate;
  double? outRate;

  String? connectionsError;
  String? configError;
  String? eventsError;
  String? statusError;

  /// Remote-device sync progress (0..1) keyed by device ID — how much of
  /// the shared folders THE OTHER DEVICE has, aggregated over every folder
  /// shared with it (ΣglobalBytes − ΣneedBytes) / ΣglobalBytes from
  /// /rest/db/completion. Refreshed ONLY for devices currently moving
  /// bytes (or connected while a folder syncs); the last good value is
  /// retained between refreshes. This drives the living mark's per-node
  /// progress arc (v1.7.0).
  Map<String, double> deviceCompletion;

  bool get hasErrors =>
      connectionsError != null ||
      configError != null ||
      eventsError != null ||
      statusError != null ||
      folderErrors.isNotEmpty;
}

/// Computed transfer rate for one device (bytes/s, clamped at zero).
class DeviceRate {
  const DeviceRate({required this.inBytesPerSecond, required this.outBytesPerSecond});

  final double inBytesPerSecond;
  final double outBytesPerSecond;
}

class DashboardController extends ChangeNotifier {
  DashboardController({
    required EngineController engine,
    this.pollInterval = const Duration(seconds: 3),
    this.eventsPollEvery = 2,
    this.maxEventRing = 50,
    // ignore: prefer_initializing_formals -- public named arg must stay `engine`.
  }) : _engine = engine {
    _engine.addListener(_onEngineChanged);
    _onEngineChanged();
  }

  final EngineController _engine;
  final Duration pollInterval;

  /// Poll the events endpoint every Nth tick (each events call is a 2s
  /// server-side long-poll; running it on every tick would slow the rest).
  final int eventsPollEvery;
  final int maxEventRing;

  DashboardSnapshot? snapshot;

  Timer? _timer;
  bool _tickInFlight = false;
  bool _disposed = false;
  int _tickCount = 0;
  int _lastEventId = 0;

  int? _prevTotalIn;
  int? _prevTotalOut;
  DateTime? _prevAt;
  Map<String, List<int>> _prevDeviceBytes = {};

  bool get _shouldPoll =>
      !_disposed &&
      _engine.engineState.status == EngineStatus.active &&
      _engine.restAuthState == RestAuthState.authenticated &&
      _engine.restClient != null;

  void _onEngineChanged() {
    if (_disposed) return;
    if (_shouldPoll) {
      _timer ??= Timer.periodic(pollInterval, (_) => _tick());
      // Fire an immediate cycle when polling (re)starts so the dashboard
      // fills without waiting a full interval.
      if (!_tickInFlight) unawaited(_tick());
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _tick() async {
    if (_disposed || _tickInFlight || !_shouldPoll) return;
    _tickInFlight = true;
    try {
      await pollOnce();
    } finally {
      _tickInFlight = false;
    }
  }

  /// One polling cycle; exposed for tests. Individual section failures are
  /// recorded per section and never abort the whole cycle.
  @visibleForTesting
  Future<void> pollOnce() async {
    final client = _engine.restClient;
    if (client == null || _disposed) return;

    final next = snapshot == null
        ? DashboardSnapshot(updatedAt: DateTime.now())
        : DashboardSnapshot(
            updatedAt: DateTime.now(),
            folderConfigs: snapshot!.folderConfigs,
            deviceConfigs: snapshot!.deviceConfigs,
            folderStatuses: snapshot!.folderStatuses,
            folderErrors: snapshot!.folderErrors,
            deviceConnections: snapshot!.deviceConnections,
            deviceRates: snapshot!.deviceRates,
            systemStatus: snapshot!.systemStatus,
            recentEvents: snapshot!.recentEvents,
            totalInBytes: snapshot!.totalInBytes,
            totalOutBytes: snapshot!.totalOutBytes,
            inRate: snapshot!.inRate,
            outRate: snapshot!.outRate,
            deviceCompletion: snapshot!.deviceCompletion,
          );

    // --- connections (+ computed rates) --------------------------------------
    try {
      final conns = await client.connections();
      final now = DateTime.now();
      if (_prevTotalIn != null && _prevAt != null) {
        final dt = now.difference(_prevAt!).inMilliseconds / 1000.0;
        if (dt > 0) {
          next.inRate =
              ((conns.totalInBytes - _prevTotalIn!).clamp(0, 1 << 62)) / dt;
          next.outRate =
              ((conns.totalOutBytes - _prevTotalOut!).clamp(0, 1 << 62)) / dt;
        }
      }
      final rates = <String, DeviceRate>{};
      conns.connections.forEach((id, conn) {
        final prev = _prevDeviceBytes[id];
        if (prev != null && _prevAt != null) {
          final dt = now.difference(_prevAt!).inMilliseconds / 1000.0;
          if (dt > 0) {
            rates[id] = DeviceRate(
              inBytesPerSecond:
                  ((conn.inBytesTotal - prev[0]).clamp(0, 1 << 62)) / dt,
              outBytesPerSecond:
                  ((conn.outBytesTotal - prev[1]).clamp(0, 1 << 62)) / dt,
            );
          }
        }
      });
      _prevDeviceBytes = {
        for (final e in conns.connections.entries)
          e.key: [e.value.inBytesTotal, e.value.outBytesTotal],
      };
      _prevTotalIn = conns.totalInBytes;
      _prevTotalOut = conns.totalOutBytes;
      _prevAt = now;
      next.deviceConnections = conns.connections;
      next.deviceRates = rates;
      next.totalInBytes = conns.totalInBytes;
      next.totalOutBytes = conns.totalOutBytes;
      next.connectionsError = null;
    } on RestFailure catch (e) {
      next.connectionsError = e.toString();
    } catch (e) {
      next.connectionsError = e.toString();
    }

    // --- config: folders + devices -------------------------------------------
    try {
      next.folderConfigs = await client.configFolders();
      next.configError = null;
    } on RestFailure catch (e) {
      next.configError = 'folders: ${e.toString()}';
    } catch (e) {
      next.configError = 'folders: ${e.toString()}';
    }
    try {
      next.deviceConfigs = await client.configDevices();
    } on RestFailure catch (e) {
      next.configError ??= 'devices: ${e.toString()}';
    } catch (e) {
      next.configError ??= 'devices: ${e.toString()}';
    }

    // --- per-folder db/status (parallel; per-folder error isolation) ---------
    if (next.folderConfigs.isNotEmpty) {
      final statuses = Map<String, FolderStatus>.from(next.folderStatuses);
      final errors = Map<String, String>.from(next.folderErrors);
      await Future.wait([
        for (final folder in next.folderConfigs)
          () async {
            try {
              statuses[folder.id] = await client.folderStatus(folder.id);
              errors.remove(folder.id);
            } on RestFailure catch (e) {
              errors[folder.id] = e.toString();
            } catch (e) {
              errors[folder.id] = e.toString();
            }
          }(),
      ]);
      next.folderStatuses = statuses;
      next.folderErrors = errors;
    }

    // --- per-device completion (remote sync progress for the ring) ----------
    // Only busy devices are queried — traffic presence bounds the request
    // count (busy device × shared folders). Any per-folder failure just
    // skips that folder; the aggregate is computed from what answered.
    final completions = Map<String, double>.from(next.deviceCompletion);
    final anyFolderSyncing =
        next.folderStatuses.values.any((s) => s.state == 'syncing');
    final busyDevices = <String>{
      for (final device in next.deviceConfigs)
        if (next.deviceConnections[device.deviceId]?.connected ?? false)
          if ((next.deviceRates[device.deviceId]?.inBytesPerSecond ?? 0) > 1 ||
              (next.deviceRates[device.deviceId]?.outBytesPerSecond ?? 0) > 1 ||
              anyFolderSyncing)
            device.deviceId,
    };
    if (busyDevices.isNotEmpty) {
      await Future.wait([
        for (final deviceId in busyDevices)
          () async {
            final shared = next.folderConfigs
                .where((f) => f.deviceIds.contains(deviceId))
                .toList();
            var globalBytes = 0;
            var needBytes = 0;
            var answered = false;
            for (final folder in shared) {
              try {
                final c = await client.completion(
                  deviceId: deviceId,
                  folderId: folder.id,
                );
                globalBytes += c.globalBytes;
                needBytes += c.needBytes;
                answered = true;
              } catch (_) {
                // Per-folder isolation: one failed read never blocks the
                // aggregate or the rest of the poll cycle.
              }
            }
            if (answered) {
              completions[deviceId] = globalBytes <= 0
                  ? 1.0 // nothing to sync for this pair
                  : (1 - needBytes / globalBytes).clamp(0.0, 1.0);
            }
          }(),
      ]);
      next.deviceCompletion = completions;
    }

    // --- system status (uptime) ----------------------------------------------
    // Stamp the ANCHOR the moment the response arrives (v1.8.0): uptime
    // interpolation bases on this wall time, not on the cycle start.
    try {
      next.systemStatus = await client.systemStatus();
      next.systemStatusAt = DateTime.now();
      next.statusError = null;
    } on RestFailure catch (e) {
      next.statusError = e.toString();
    } catch (e) {
      next.statusError = e.toString();
    }

    // --- events (every Nth tick; long-poll since last seen id) ----------------
    _tickCount++;
    if (_tickCount % eventsPollEvery == 1) {
      try {
        final events = await client.events(since: _lastEventId, limit: 100);
        if (events.isNotEmpty) {
          final merged = [...next.recentEvents, ...events];
          if (merged.length > maxEventRing) {
            merged.removeRange(0, merged.length - maxEventRing);
          }
          next.recentEvents = merged;
          _lastEventId = events.last.id;
        }
        next.eventsError = null;
      } on RestFailure catch (e) {
        next.eventsError = e.toString();
      } catch (e) {
        next.eventsError = e.toString();
      }
    }

    snapshot = next;
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _engine.removeListener(_onEngineChanged);
    super.dispose();
  }
}
