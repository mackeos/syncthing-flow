/// Bridge between live app state (engine + dashboard) and the Node Ring model.
///
/// Mapping (D25/D26, v1.7.0):
///  * engineOn   — engine status == ACTIVE.
///  * membership — the device registry, resolved through
///                 [RingModel.resolveVisible] ONLY on membership triggers
///                 (add/remove/connect/disconnect/omitted-starts-transfer);
///                 traffic alone never reshuffles the ring.
///  * statuses   — paused/disconnected = off, connected = idle, moving
///                 bytes = up/down. DIRECTION IS MEANINGFUL: uploading
///                 (dominant OUT rate — we send to the peer) drives dashes
///                 hub → bead; downloading (dominant IN rate, or a folder
///                 pulling while rates are silent) drives dashes bead → hub.
///  * progress   — REAL sync progress for the arc around the bead:
///                 uploading → the REMOTE device's completion
///                 (/rest/db/completion, aggregated over shared folders);
///                 downloading → our own byte-level completion for the
///                 folders shared with that peer (db/status needBytes).
///                 No invented numbers: without data no arc is drawn.
///  * scan       — any folder in the `scanning` state plays the hub scan
///                 sweep as an indexing indicator (adaptation note: Syncthing
///                 reports no numeric scan percentage, so the sweep loops;
///                 completion pings fire when indexing ends).
library;


import '../engine/dashboard_controller.dart';
import '../engine/engine_controller.dart';
import '../engine/engine_state.dart';
import '../l10n/app_localizations.dart';
import 'ring_model.dart';

class RingBinding {
  RingBinding({
    required EngineController engine,
    required RingModel model,
    DashboardController? dashboard,
  })  : _engine = engine,
        _dashboard = dashboard,
        // ignore: prefer_initializing_formals -- named arg must stay `model`.
        _model = model {
    engine.addListener(_sync);
    dashboard?.addListener(_sync);
    _sync();
  }

  final EngineController _engine;
  final DashboardController? _dashboard;
  final RingModel _model;

  /// Bead ids of the last reconciliation — exposed for tests/diagnostics.
  List<Object> lastVisibleIds = const [];

  void dispose() {
    _engine.removeListener(_sync);
    _dashboard?.removeListener(_sync);
  }

  void _sync() {
    final snapshot = _dashboard?.snapshot;
    final engineOn = _engine.engineState.status == EngineStatus.active;

    // Registry: configured, non-paused devices, in registry (config) order.
    // The LOCAL device never rides the rail: /rest/config/devices includes
    // self, and showing it as a permanently disconnected bead misread the
    // mark (v1.5.x defect). Self is the hub, not a peer.
    final selfId = _engine.localDeviceId;
    final configs = snapshot?.deviceConfigs ?? const [];
    final connections = snapshot?.deviceConnections ?? const {};
    final rates = snapshot?.deviceRates ?? const {};

    final ids = <Object>[];
    final statuses = <Object, RingNodeStatus>{};
    final progresses = <Object, double>{};
    final transferringFlags = <Object, bool>{};
    final connectedFlags = <Object, bool>{};

    final anyFolderSyncing =
        snapshot?.folderStatuses.values.any((s) => s.state == 'syncing') ??
            false;

    for (final device in configs) {
      if (device.paused) continue;
      if (selfId != null && device.deviceId == selfId) continue;
      final id = device.deviceId;
      final info = connections[id];
      final connected = engineOn && (info?.connected ?? false);
      final rate = rates[id];
      final inBps = rate?.inBytesPerSecond ?? 0;
      final outBps = rate?.outBytesPerSecond ?? 0;
      final moving = connected &&
          (inBps > 1 || outBps > 1 || anyFolderSyncing);
      ids.add(id);
      transferringFlags[id] = moving;
      connectedFlags[id] = connected;
      // Direction (v1.7.0): UPLOAD = we send to the peer (dominant
      // out-rate) → dashes flow hub → bead; DOWNLOAD = we receive (dominant
      // in-rate, or a folder is syncing while rates are silent) → dashes
      // flow bead → hub.
      statuses[id] = !connected
          ? RingNodeStatus.off
          : (!moving
              ? RingNodeStatus.idle
              : (outBps > inBps ? RingNodeStatus.up : RingNodeStatus.down));
      if (moving) {
        final progress = _arcProgress(id, statuses[id]!, anyFolderSyncing);
        if (progress != null) progresses[id] = progress;
      }
    }

    final visible =
        RingModel.resolveVisible<Object>(ids, _model.maxBeads,
            transferring: (id) => transferringFlags[id] ?? false,
            connected: (id) => connectedFlags[id] ?? false);
    lastVisibleIds = List.of(visible);

    // Scanning sweep: loop 0..1 over ~3 s while any folder is indexing.
    final scanning = snapshot?.folderStatuses.values
            .any((s) => s.state == 'scanning') ??
        false;
    double? scan;
    if (engineOn && scanning) {
      scan = (_model.t % 3.0) / 3.0;
    }

    _model.updateFrom(
      engineOn: engineOn,
      visibleIds: visible,
      statuses: statuses,
      progresses: progresses,
      scanProgress: scan,
    );
  }

  /// The REAL progress number for the arc around [id]'s bead, per direction:
  ///
  ///  * UP (we upload — the peer receives): the remote device's completion
  ///    from /rest/db/completion, aggregated by the dashboard poll over the
  ///    folders shared with it. Unknown until the poll answers → null (no
  ///    arc yet, dashes still flow).
  ///  * DOWN (we download): OUR byte-level completion for the folders shared
  ///    with that peer — (Σglobal − Σneed) / Σglobal from db/status. That is
  ///    the data this peer is serving us.
  ///
  /// Returns null when the number cannot be known honestly. Values that
  /// would render a full circle (≥ 99.95%) are reported as 1.0 — the painter
  /// hides saturated arcs, which also keeps stale `syncing` flags from
  /// drawing a meaningless full ring.
  double? _arcProgress(Object id, RingNodeStatus status, bool anySyncing) {
    final snapshot = _dashboard?.snapshot;
    if (snapshot == null) return null;
    final deviceId = id.toString();
    final shared = snapshot.folderConfigs
        .where((f) => f.deviceIds.contains(deviceId))
        .toList();

    if (status == RingNodeStatus.up) {
      final remote = snapshot.deviceCompletion[deviceId];
      if (remote == null) return null;
      return remote >= 0.9995 ? 1.0 : remote;
    }

    // DOWN (or idle-with-stale-flag): our own aggregate for this peer.
    var globalBytes = 0;
    var needBytes = 0;
    for (final folder in shared) {
      final s = snapshot.folderStatuses[folder.id];
      if (s == null) continue;
      globalBytes += s.globalBytes;
      needBytes += s.needBytes;
    }
    if (globalBytes <= 0) return null;
    final progress = 1 - needBytes / globalBytes;
    // A saturated aggregate means nothing is actually progressing for this
    // pair right now (stale syncing flag) — no arc, honest dashes only.
    if (progress >= 0.9995) return anySyncing ? null : 1.0;
    return progress;
  }

  /// Human one-line status for the hero headline ("for everyone" principle).
  /// [l10n] supplies the wording — the binding stays pure logic, no context.
  String humanHeadline(AppLocalizations l10n) {
    final status = _engine.engineState.status;
    final snapshot = _dashboard?.snapshot;
    switch (status) {
      case EngineStatus.unknown:
        return l10n.statusConnectingToEngine;
      case EngineStatus.init:
      case EngineStatus.starting:
        return l10n.statusStarting;
      case EngineStatus.disabled:
        return l10n.statusEngineDisabled;
      case EngineStatus.error:
        return l10n.statusEngineNeedsAttention;
      case EngineStatus.active:
        break;
    }
    if (snapshot == null) return l10n.statusReadingEngineState;
    final folders = snapshot.folderStatuses.values;
    if (folders.any((s) => s.state == 'scanning')) {
      return l10n.statusIndexingFolders;
    }
    if (folders.any((s) => s.state == 'syncing')) return l10n.statusSyncing;
    final rates = snapshot.deviceRates.values;
    if (rates.any((r) => r.inBytesPerSecond > 1 || r.outBytesPerSecond > 1)) {
      return l10n.statusSyncing;
    }
    if (folders.any((s) => s.needBytes > 0)) {
      final anyConnected = snapshot.deviceConnections.values
          .any((c) => c.connected && !(c.paused ?? false));
      return anyConnected
          ? l10n.statusWaitingForChanges
          : l10n.statusWaitingToConnect;
    }
    if (folders.isEmpty) return l10n.statusNoFoldersYet;
    return l10n.statusUpToDate;
  }
}
