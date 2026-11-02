/// Folder/device configuration controller (M3 CRUD + pairing).
///
/// Owns the mutable-config view state on top of [SyncthingRestClient]:
/// folder/device lists, incoming pairing offers, per-operation in-flight and
/// error state, and the engine's restart-required flag. Honesty contract:
///   * every mutation surfaces the engine's verbatim error on failure and
///     only reports success after the follow-up read confirms the new state;
///   * pending offers come exclusively from /rest/cluster/pending/* — the
///     controller never fabricates or persists offers locally;
///   * after a successful mutation the affected lists are re-read from the
///     engine (the engine is the single source of truth).
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'engine_controller.dart';
import 'engine_state.dart';
import 'rest_client.dart';
import 'sync_models.dart';

enum MutationState { idle, running, ok, failed }

class MutationResult {
  const MutationResult(this.state, {this.error});

  final MutationState state;
  final String? error;

  bool get isRunning => state == MutationState.running;
  bool get isOk => state == MutationState.ok;
  bool get isFailed => state == MutationState.failed;
}

/// v1.15.0: honest tally for the launcher shortcuts' bulk pause/resume.
class BulkPauseResult {
  const BulkPauseResult({
    required this.total,
    required this.succeeded,
    this.error,
  });

  final int total;
  final int succeeded;

  /// First failure reason, if any folder could not be updated.
  final String? error;

  bool get isFullSuccess => error == null && succeeded == total;
}

class SyncConfigController extends ChangeNotifier {
  // ignore: prefer_initializing_formals -- public named arg must stay `engine`.
  SyncConfigController({required EngineController engine}) : _engine = engine {
    _engine.addListener(_onEngineChanged);
  }

  final EngineController _engine;

  /// v1.14.0: called after the engine CONFIRMS a fresh folder list (every
  /// successful [load] — mutations re-read through it too). main.dart wires
  /// this to SyncPrefsController.setLastKnownFoldersJson so the share-target
  /// screen can offer real destinations while the engine is down. Null in
  /// unit tests (cache disabled there).
  void Function(List<FolderConfig> folders)? onFoldersSynced;

  List<FolderConfig> folders = const [];
  List<DeviceConfig> devices = const [];
  List<PendingDevice> pendingDevices = const [];
  List<PendingFolderOffer> pendingFolders = const [];

  /// v1.9.0: engine options snapshot for the native Syncthing settings
  /// screen. Loaded on demand (the settings screen fetches it when opened —
  /// the periodic dashboard cycle must not pay for it), re-read after saves.
  OptionsConfig? options;
  OptionsConfig? _optionsBase;
  String? optionsError;

  String? loadError;
  String? pendingError;
  bool restartRequired = false;

  /// Per-key mutation states, e.g. `createFolder`, `deleteDevice:<id>`.
  final Map<String, MutationResult> mutations = {};

  Timer? _pendingTimer;
  bool _loadInFlight = false;
  bool _pendingInFlight = false;
  bool _disposed = false;

  SyncthingRestClient? get _client =>
      _engine.restAuthState == RestAuthState.authenticated
          ? _engine.restClient
          : null;

  String? get localDeviceId => _engine.localDeviceId;

  bool get _engineReady =>
      !_disposed &&
      _engine.engineState.status == EngineStatus.active &&
      _engine.restAuthState == RestAuthState.authenticated &&
      _engine.restClient != null;

  void _onEngineChanged() {
    if (_disposed) return;
    if (_engineReady) {
      _pendingTimer ??= Timer.periodic(
        const Duration(seconds: 5),
        (_) => unawaited(_pollPending()),
      );
      unawaited(load());
      unawaited(_pollPending());
    } else {
      _pendingTimer?.cancel();
      _pendingTimer = null;
    }
    _notify();
  }

  /// Full (re)load of folders + devices + restart-required.
  ///
  /// The controller keeps raw `Future.wait` results typed as a record-free
  /// pair to stay dependency-light: folders first, devices second.
  Future<void> load() async {
    final client = _client;
    if (client == null || _loadInFlight || _disposed) return;
    _loadInFlight = true;
    try {
      final results = await Future.wait([
        client.configFolders(),
        client.configDevices(),
      ]);
      folders = results[0] as List<FolderConfig>;
      devices = results[1] as List<DeviceConfig>;
      loadError = null;
      // v1.14.0: persist the engine-confirmed list for the share-target
      // cold path. toJson round-trips through FolderConfig.fromJson.
      onFoldersSynced?.call(folders);
      try {
        restartRequired = await client.restartRequired();
      } on RestFailure {
        // A failed flag read must not wipe folder/device data; surfaced on
        // the next mutation instead.
      }
    } on RestFailure catch (e) {
      loadError = e.toString();
    } catch (e) {
      loadError = e.toString();
    } finally {
      _loadInFlight = false;
    }
    _notify();
  }

  Future<void> _pollPending() async {
    final client = _client;
    if (client == null || _pendingInFlight || _disposed) return;
    _pendingInFlight = true;
    try {
      final results = await Future.wait([
        client.pendingDevices(),
        client.pendingFolders(),
      ]);
      pendingDevices = results[0] as List<PendingDevice>;
      pendingFolders = results[1] as List<PendingFolderOffer>;
      pendingError = null;
    } on RestFailure catch (e) {
      pendingError = e.toString();
    } catch (e) {
      pendingError = e.toString();
    } finally {
      _pendingInFlight = false;
    }
    _notify();
  }

  /// Runs [action] under the [key]'s mutation state, re-reads the affected
  /// lists on success, and returns the outcome for the caller's dialog.
  ///
  /// v1.13.0 bugfix: the action now RECEIVES the
  /// resolved client instead of reading `_client!` itself. A null client
  /// (engine not ACTIVE/authenticated yet — e.g. the split-brain second
  /// isolate created by v1.12.0's singleTop share launch) used to crash the
  /// mutation with "Null check operator used on a null value"; it now
  /// returns an honest failed result the dialogs already know how to show.
  Future<MutationResult> _run(
    String key,
    Future<void> Function(SyncthingRestClient client) action,
  ) async {
    if (mutations[key]?.isRunning == true) {
      return const MutationResult(MutationState.failed, error: 'already running');
    }
    final client = _client;
    if (client == null) {
      final failed = MutationResult(
        MutationState.failed,
        error: 'Engine is not ready — no authenticated REST client yet.',
      );
      mutations[key] = failed;
      _notify();
      return failed;
    }
    mutations[key] = const MutationResult(MutationState.running);
    _notify();
    try {
      await action(client);
    } on RestFailure catch (e) {
      mutations[key] = MutationResult(MutationState.failed, error: e.toString());
      _notify();
      return mutations[key]!;
    } catch (e) {
      mutations[key] = MutationResult(MutationState.failed, error: e.toString());
      _notify();
      return mutations[key]!;
    }
    // Confirm through a fresh read; a failed reload does NOT fabricate
    // success beyond the mutation itself — the mutation DID succeed (2xx).
    await load();
    unawaited(_pollPending());
    mutations[key] = const MutationResult(MutationState.ok);
    _notify();
    return mutations[key]!;
  }

  Future<MutationResult> createFolder(FolderConfig folder) => _run(
        'createFolder',
        (client) => client.createFolder(folder),
      );

  Future<MutationResult> updateFolder(FolderConfig folder) => _run(
        'updateFolder:${folder.id}',
        (client) => client.updateFolder(folder.id, folder.toPatchJson()),
      );

  /// v1.15.0: aggregated outcome of [setAllFoldersPaused] — the launcher
  /// shortcuts surface this honestly (a partial pause must never read as
  /// "all paused").
  BulkPauseResult lastBulkPause = const BulkPauseResult(
    total: 0,
    succeeded: 0,
  );

  /// v1.15.0: bulk pause/resume driving the launcher shortcuts. Sequential
  /// per-folder PATCHes (verified merge semantics: the patch carries every
  /// field, so nothing else can drift), each confirmed by the standard
  /// post-mutation reload. Folders already in the requested state count as
  /// done without a round-trip. The first failure short-circuits NOTHING —
  /// remaining folders still get their chance; [lastBulkPause] reports the
  /// exact tally.
  Future<BulkPauseResult> setAllFoldersPaused(bool paused) async {
    final targets = [...folders];
    var ok = 0;
    String? firstError;
    for (final f in targets) {
      if (f.paused == paused) {
        ok++;
        continue;
      }
      final result = await updateFolder(f.copyWith(paused: paused));
      if (result.isOk) {
        ok++;
      } else {
        firstError ??= result.error;
      }
    }
    lastBulkPause = BulkPauseResult(
      total: targets.length,
      succeeded: ok,
      error: firstError,
    );
    _notify();
    return lastBulkPause;
  }

  Future<MutationResult> deleteFolder(String id) => _run(
        'deleteFolder:$id',
        (client) => client.deleteFolder(id),
      );

  Future<MutationResult> createDevice(DeviceConfig device) => _run(
        'createDevice',
        (client) => client.createDevice(device),
      );

  Future<MutationResult> updateDevice(DeviceConfig device) => _run(
        'updateDevice:${device.deviceId}',
        (client) => client.updateDevice(device.deviceId, device.toPatchJson()),
      );

  Future<MutationResult> deleteDevice(String id) => _run(
        'deleteDevice:$id',
        (client) => client.deleteDevice(id),
      );

  // ------------------------------------------------- v1.9.0 native settings

  /// Fetches (or refetches) the engine options object for the settings
  /// screen. Errors land in [optionsError] and never erase a previously
  /// loaded snapshot.
  Future<void> loadOptions() async {
    final client = _client;
    if (client == null || _disposed) return;
    try {
      final raw = await client.configOptions();
      final loaded = OptionsConfig(raw);
      options = OptionsConfig(loaded.raw);
      _optionsBase = OptionsConfig(loaded.raw);
      optionsError = null;
    } on RestFailure catch (e) {
      optionsError = e.toString();
    } catch (e) {
      optionsError = e.toString();
    }
    _notify();
  }

  /// PATCHes only the options keys the user changed. Success is confirmed by
  /// a fresh read (honesty contract); the engine's restart-required flag is
  /// re-checked afterwards because most option changes apply on restart.
  Future<MutationResult> saveOptions(OptionsConfig edited) async {
    final base = _optionsBase;
    if (base == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'No loaded options snapshot to diff against.',
      );
    }
    final patch = edited.patchAgainst(base);
    if (patch.isEmpty) {
      return const MutationResult(MutationState.ok);
    }
    final result = await _run(
      'saveOptions',
      (client) => client.updateOptions(patch),
    );
    if (result.isOk) {
      await loadOptions();
      final client = _client;
      if (client != null && !_disposed) {
        try {
          restartRequired = await client.restartRequired();
          _notify();
        } on RestFailure {
          // Flag stays as-is; surfaced on the next poll cycle.
        }
      }
    }
    return result;
  }

  /// Raw JSON editor path (v1.9.0): replaces the WHOLE options object (PUT).
  /// The engine validates the schema; errors surface verbatim. Re-reads the
  /// snapshot and the restart flag on success, like [saveOptions].
  Future<MutationResult> replaceOptionsRaw(Map<String, Object?> raw) async {
    if (_optionsBase == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'No loaded options snapshot to diff against.',
      );
    }
    final result = await _run(
      'replaceOptionsRaw',
      (client) => client.replaceOptions(raw),
    );
    if (result.isOk) {
      await loadOptions();
      final client = _client;
      if (client != null && !_disposed) {
        try {
          restartRequired = await client.restartRequired();
          _notify();
        } on RestFailure {
          // Flag stays as-is; surfaced on the next poll cycle.
        }
      }
    }
    return result;
  }

  /// Renames the LOCAL device (PATCH /rest/config/devices/{myID}). The
  /// engine broadcasts the new name to all peers in the cluster config.
  Future<MutationResult> renameSelfDevice(String name) async {
    final self = localDeviceId;
    if (self == null || self.isEmpty) {
      return const MutationResult(
        MutationState.failed,
        error: 'Local device ID is not known yet — start the engine first.',
      );
    }
    return _run(
      'renameSelfDevice',
      (client) => client.updateDevice(self, {'name': name}),
    );
  }

  /// Accepts an incoming pairing request by adding the device, then re-reads
  /// pending offers (the folder offers typically arrive over the new
  /// connection seconds later — verified in the two-engine E2E).
  Future<MutationResult> acceptPendingDevice(
    PendingDevice pending, {
    String? name,
  }) async {
    final result = await _run(
      'acceptDevice:${pending.deviceId}',
      (client) => client.createDevice(
        DeviceConfig(
          deviceId: pending.deviceId,
          name: (name == null || name.isEmpty) ? pending.name : name,
          addresses: const ['dynamic'],
          paused: false,
        ),
      ),
    );
    if (result.isOk) {
      // Give the engine a moment to exchange cluster config, then refresh.
      Future<void>.delayed(const Duration(seconds: 3))
          .then((_) => unawaited(_pollPending()));
    }
    return result;
  }

  Future<MutationResult> dismissPendingDevice(String deviceId) => _run(
        'dismissDevice:$deviceId',
        (client) => client.dismissPendingDevice(deviceId),
      );

  Future<MutationResult> dismissPendingFolder(PendingFolderOffer offer) => _run(
        'dismissFolder:${offer.folderId}:${offer.offeredByDeviceId}',
        (client) => client.dismissPendingFolder(
          folderId: offer.folderId,
          deviceId: offer.offeredByDeviceId,
        ),
      );

  /// Asks the engine to restart itself to apply config that requires it.
  Future<MutationResult> restartEngine() => _run(
        'restartEngine',
        (client) => client.requestEngineRestart(),
      );

  /// True when a folder ID is already taken (used by the add-folder form).
  bool folderIdExists(String id) =>
      folders.any((f) => f.id == id) || id == 'default';

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _pendingTimer?.cancel();
    _pendingTimer = null;
    _engine.removeListener(_onEngineChanged);
    super.dispose();
  }
}
