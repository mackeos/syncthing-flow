/// Files & sync-operations controller (M4).
///
/// Owns the file-browser state on top of [SyncthingRestClient]: per-folder
/// directory navigation, per-file detail, ignore patterns, per-file pull
/// errors, and the sync operations (rescan / override / revert).
///
/// Honesty contract (no fake data, no fake success):
///   * browse listings come verbatim from /rest/db/browse — the engine's
///     global index can lag on-disk changes by seconds (verified 2-10 s);
///     an empty listing is surfaced as "the engine reports no entries",
///     with a refresh affordance — never as "the folder is empty";
///   * override/revert/scan are REQUESTED (the engine answers 200 and runs
///     the operation asynchronously — verified in the pinned source);
///     revert additionally observes /rest/db/status until the verified
///     `receiveOnlyChangedFiles` counter reaches 0 (bounded wait), and the
///     outcome message states what was actually observed;
///   * folder progress/completion is NOT polled here — it is read from the
///     live [DashboardController] snapshot, which stays the single source
///     of per-folder status truth;
///   * every failure carries the engine's verbatim error text.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'dashboard_controller.dart';
import 'engine_controller.dart';
import 'engine_state.dart';
import 'rest_client.dart';
import 'sync_config_controller.dart';
import 'sync_models.dart';
import '../storage/storage_bridge.dart';

/// Load state of one on-demand read (browse / detail / ignores / errors).
enum ReadState { idle, loading, ready, error }

class FilesController extends ChangeNotifier {
  FilesController({
    required EngineController engine,
    required SyncConfigController config,
    required DashboardController dashboard,
    StorageBridge? storage,
  }) :
       // Public named args keep their names; fields are private (same
       // pattern as SyncConfigController/DashboardController).
       // ignore: prefer_initializing_formals
       _engine = engine,
       // ignore: prefer_initializing_formals
       _config = config,
       // ignore: prefer_initializing_formals
       _dashboard = dashboard,
       // ignore: prefer_initializing_formals
       _storage = storage {
    _engine.addListener(_onEngineChanged);
  }

  final EngineController _engine;
  final SyncConfigController _config;
  final DashboardController _dashboard;

  /// v1.14.0: conflict resolution is a LOCAL file operation (the app owns
  /// full access to the synced paths) — no engine involved until the
  /// follow-up rescan. Null in tests that don't exercise file actions.
  final StorageBridge? _storage;

  String? _selectedFolderId;
  List<String> _path = const []; // relative directory, '' root: ['docs','deep']
  List<BrowseEntry> entries = const [];
  ReadState browseState = ReadState.idle;
  String? browseError;

  bool conflictsOnly = false;

  FileDetail? fileDetail;
  ReadState fileDetailState = ReadState.idle;
  String? fileDetailError;

  FolderIgnores? ignores;
  ReadState ignoresState = ReadState.idle;
  String? ignoresError;

  FolderErrorsResult? folderErrors;
  ReadState folderErrorsState = ReadState.idle;
  String? folderErrorsError;

  /// Per-key mutation states (rescan/override/revert/save-ignores), same
  /// contract as [SyncConfigController.mutations].
  final Map<String, MutationResult> mutations = {};

  bool _disposed = false;

  String? get selectedFolderId => _selectedFolderId;
  List<String> get path => _path;

  /// The config controller collaborator (exposed for tests).
  @visibleForTesting
  SyncConfigController get config => _config;

  /// The folder configs (from the config controller — single source).
  List<FolderConfig> get folders => _config.folders;

  /// Live per-folder status snapshot (from the dashboard — single source).
  FolderStatus? statusOf(String? folderId) {
    if (folderId == null) return null;
    return _dashboard.snapshot?.folderStatuses[folderId];
  }

  /// Conflict copies among the CURRENT listing (engine-reported entries
  /// whose name embeds `.sync-conflict-`, matching the engine's own
  /// isConflict definition).
  List<BrowseEntry> get conflictEntries =>
      entries.where((e) => e.isConflict).toList();

  bool get _engineReady =>
      !_disposed &&
      _engine.engineState.status == EngineStatus.active &&
      _engine.restAuthState == RestAuthState.authenticated &&
      _engine.restClient != null;

  void _onEngineChanged() {
    if (_disposed) return;
    if (!_engineReady) {
      browseState = ReadState.idle;
      entries = const [];
      browseError = null;
      fileDetail = null;
      fileDetailState = ReadState.idle;
      fileDetailError = null;
      ignores = null;
      ignoresState = ReadState.idle;
      ignoresError = null;
      folderErrors = null;
      folderErrorsState = ReadState.idle;
      folderErrorsError = null;
      _notify();
    }
  }

  /// Selects a folder and (re)loads its root listing. Keeps the previous
  /// entries visible while reloading (no fake empty flash).
  Future<void> selectFolder(String? folderId) async {
    if (_selectedFolderId == folderId && browseState != ReadState.error) return;
    _selectedFolderId = folderId;
    _path = const [];
    conflictsOnly = false;
    folderErrors = null;
    folderErrorsState = ReadState.idle;
    folderErrorsError = null;
    if (folderId == null) {
      entries = const [];
      browseState = ReadState.idle;
      browseError = null;
      _notify();
      return;
    }
    await _browse();
  }

  /// Navigates into a subdirectory of the current listing.
  Future<void> enterDirectory(String name) async {
    _path = [..._path, name];
    conflictsOnly = false;
    await _browse();
  }

  /// Navigates to an absolute relative path (breadcrumb tap; empty = root).
  Future<void> navigateTo(List<String> segments) async {
    _path = List.of(segments);
    conflictsOnly = false;
    await _browse();
  }

  Future<void> refresh() => _browse();

  void toggleConflictsOnly() {
    conflictsOnly = !conflictsOnly;
    _notify();
  }

  Future<void> _browse() async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null || _disposed) {
      browseError = _engineReady ? null : 'Engine is not active.';
      browseState = _engineReady ? browseState : ReadState.error;
      _notify();
      return;
    }
    browseState = ReadState.loading;
    browseError = null;
    _notify();
    try {
      entries = await client.browse(folder, prefix: _path.join('/'));
      browseState = ReadState.ready;
    } on RestFailure catch (e) {
      browseState = ReadState.error;
      browseError = e.toString();
    } catch (e) {
      browseState = ReadState.error;
      browseError = e.toString();
    }
    _notify();
  }

  /// Loads the detail view for one file of the current directory.
  Future<void> loadFileDetail(String relativePath) async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null || _disposed) return;
    fileDetailState = ReadState.loading;
    fileDetailError = null;
    fileDetail = null;
    _notify();
    try {
      fileDetail = await client.fileInfo(folder, relativePath);
      fileDetailState = ReadState.ready;
    } on RestFailure catch (e) {
      fileDetailState = ReadState.error;
      fileDetailError = e.toString();
    } catch (e) {
      fileDetailState = ReadState.error;
      fileDetailError = e.toString();
    }
    _notify();
  }

  void clearFileDetail() {
    fileDetail = null;
    fileDetailState = ReadState.idle;
    fileDetailError = null;
    _notify();
  }

  /// Loads the folder's ignore patterns (ignore editor screen).
  Future<void> loadIgnores() async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null || _disposed) return;
    ignoresState = ReadState.loading;
    ignoresError = null;
    _notify();
    try {
      ignores = await client.ignores(folder);
      ignoresState = ReadState.ready;
    } on RestFailure catch (e) {
      ignoresState = ReadState.error;
      ignoresError = e.toString();
    } catch (e) {
      ignoresState = ReadState.error;
      ignoresError = e.toString();
    }
    _notify();
  }

  /// Saves ignore patterns, then re-reads what the engine actually stored
  /// (the engine is the source of truth for the file's contents).
  Future<MutationResult> saveIgnores(List<String> patterns) async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Engine is not active.',
      );
    }
    return _run('saveIgnores:$folder', () async {
      await client.saveIgnores(folder, patterns);
      ignores = await client.ignores(folder);
    });
  }

  /// Loads the folder's per-file pull errors.
  Future<void> loadFolderErrors() async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null || _disposed) return;
    folderErrorsState = ReadState.loading;
    folderErrorsError = null;
    _notify();
    try {
      folderErrors = await client.folderErrors(folder);
      folderErrorsState = ReadState.ready;
    } on RestFailure catch (e) {
      folderErrorsState = ReadState.error;
      folderErrorsError = e.toString();
    } catch (e) {
      folderErrorsState = ReadState.error;
      folderErrorsError = e.toString();
    }
    _notify();
  }

  /// Requests a rescan. The engine accepts asynchronously (verified) — the
  /// success state means "accepted", and the listing is refreshed so the
  /// user sees the index state the engine reports now.
  Future<MutationResult> rescan() async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Engine is not active.',
      );
    }
    final result = await _run('rescan:$folder', () async {
      await client.rescan(folder);
    });
    if (result.isOk) await _browse();
    return result;
  }

  /// Requests an OVERRIDE of a send-only folder (publish local state as
  /// global). Result `ok` = the engine accepted the request (the operation
  /// itself runs asynchronously on the engine — verified).
  Future<MutationResult> requestOverride() async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Engine is not active.',
      );
    }
    return _run('override:$folder', () async {
      await client.overrideFolder(folder);
    });
  }

  /// Requests a REVERT of a receive-only folder, then OBSERVES the verified
  /// outcome marker (`receiveOnlyChangedFiles` reaching 0) for up to
  /// [observe] seconds. The result message states what was observed — the
  /// engine runs the revert asynchronously and a still-running revert is
  /// reported as such, never as success.
  Future<MutationResult> requestRevert({Duration observe = const Duration(seconds: 12)}) async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Engine is not active.',
      );
    }
    final result = await _run('revert:$folder', () async {
      await client.revertFolder(folder);
    });
    if (!result.isOk) return result;

    final deadline = DateTime.now().add(observe);
    while (DateTime.now().isBefore(deadline) && !_disposed) {
      await Future<void>.delayed(const Duration(seconds: 3));
      try {
        final status = await client.folderStatus(folder);
        if (status.receiveOnlyChangedFiles == 0) {
          mutations['revert:$folder'] = const MutationResult(MutationState.ok);
          _notify();
          unawaited(_browse());
          return mutations['revert:$folder']!;
        }
      } on RestFailure {
        // Status reads during the revert are best-effort observation; the
        // request itself already succeeded.
      } catch (_) {
        // same
      }
    }
    mutations['revert:$folder'] = const MutationResult(
      MutationState.ok,
      error:
          'Revert was accepted by the engine and is still running; the local-change counter has not reached zero yet.',
    );
    _notify();
    return mutations['revert:$folder']!;
  }

  Future<MutationResult> _run(
    String key,
    Future<void> Function() action,
  ) async {
    if (mutations[key]?.isRunning == true) {
      return const MutationResult(MutationState.failed, error: 'already running');
    }
    mutations[key] = const MutationResult(MutationState.running);
    _notify();
    try {
      await action();
    } on RestFailure catch (e) {
      mutations[key] = MutationResult(MutationState.failed, error: e.toString());
      _notify();
      return mutations[key]!;
    } catch (e) {
      mutations[key] = MutationResult(MutationState.failed, error: e.toString());
      _notify();
      return mutations[key]!;
    }
    mutations[key] = const MutationResult(MutationState.ok);
    _notify();
    return mutations[key]!;
  }

  // ---------------------------------------------------------------------
  // v1.14.0: conflict resolution (Data Safety release).
  //
  // The listing can SHOW conflict copies since v1.10.0 (conflictsOnly
  // filter); these actions act on them. Both operations are LOCAL file
  // ops through the storage bridge and end with a folder rescan + listing
  // refresh so the engine re-indexes honestly.
  // ---------------------------------------------------------------------

  /// The engine's conflict template: `base.sync-conflict-YYYYMMDD-
  /// HHMMSS-device-ext` (verified live on v2.1.6/v2.1.7 — the model
  /// comment on BrowseEntry.isConflict carries the provenance).
  static final RegExp _conflictNameRe =
      RegExp(r'^(.*)\.sync-conflict-\d{8}-\d{6}-[A-Za-z0-9_-]+(\..*)?$');

  /// The original file name a conflict copy was split from, or null when
  /// the name does not follow the engine's conflict template. Also the
  /// predicate the conflict menu uses to offer "restore over original".
  static String? originalNameOf(String conflictName) {
    final m = _conflictNameRe.firstMatch(conflictName);
    if (m == null) return null;
    return '${m.group(1)}${m.group(2) ?? ''}';
  }

  /// Absolute path of a current-listing entry, or null when the selected
  /// folder is unknown (defensive — the browser cannot render without one).
  String? _absPathOf(BrowseEntry entry, {String? nameOverride}) {
    final folderId = _selectedFolderId;
    FolderConfig? folder;
    for (final f in _config.folders) {
      if (f.id == folderId) {
        folder = f;
        break;
      }
    }
    if (folder == null) return null;
    final rel = [..._path, nameOverride ?? entry.name].join('/');
    return '${folder.path}/$rel';
  }

  /// Rescan + listing refresh after a successful local file op. Best-effort:
  /// the engine's fs watcher will pick the change up regardless.
  Future<void> _rescanAfterConflictOp() async {
    final client = _client;
    final folder = _selectedFolderId;
    if (client == null || folder == null) return;
    try {
      await client.rescan(folder);
    } catch (_) {
      // The refresh below still shows the local truth; the engine catches
      // up on its own scan cadence.
    }
    await _browse();
  }

  /// Deletes ONE conflict copy (the original stays untouched).
  Future<MutationResult> deleteConflict(BrowseEntry entry) async {
    final storage = _storage;
    final abs = _absPathOf(entry);
    if (storage == null || abs == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Storage is not available for file operations.',
      );
    }
    final result = await _run('conflictDelete:${entry.name}', () async {
      await storage.deleteFile(abs);
    });
    if (result.isOk) unawaited(_rescanAfterConflictOp());
    return result;
  }

  /// Restores ONE conflict copy over its original (copy-then-delete — the
  /// copy lands before the original is replaced).
  Future<MutationResult> restoreConflict(BrowseEntry entry) async {
    final storage = _storage;
    final abs = _absPathOf(entry);
    final originalName = originalNameOf(entry.name);
    if (storage == null || abs == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Storage is not available for file operations.',
      );
    }
    if (originalName == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'The original file name cannot be derived from this conflict copy.',
      );
    }
    final originalAbs = _absPathOf(entry, nameOverride: originalName);
    if (originalAbs == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Storage is not available for file operations.',
      );
    }
    final result = await _run('conflictRestore:${entry.name}', () async {
      await storage.overwriteFile(abs, originalAbs);
    });
    if (result.isOk) unawaited(_rescanAfterConflictOp());
    return result;
  }

  /// Deletes every conflict copy of the CURRENT listing. Partial failures
  /// are honest: the result reports how many landed and the first error.
  Future<MutationResult> deleteAllConflicts() async {
    final storage = _storage;
    if (storage == null) {
      return const MutationResult(
        MutationState.failed,
        error: 'Storage is not available for file operations.',
      );
    }
    final targets = conflictEntries;
    if (targets.isEmpty) {
      return const MutationResult(
        MutationState.failed,
        error: 'No conflict copies in the current listing.',
      );
    }
    var deleted = 0;
    String? firstError;
    for (final entry in targets) {
      final abs = _absPathOf(entry);
      if (abs == null) continue;
      try {
        await storage.deleteFile(abs);
        deleted++;
      } catch (e) {
        firstError ??= e.toString();
      }
    }
    if (deleted < targets.length) {
      final message = 'Deleted $deleted of ${targets.length} — ${firstError ?? 'unknown error'}';
      mutations['conflictDeleteAll'] =
          MutationResult(MutationState.failed, error: message);
      _notify();
      unawaited(_rescanAfterConflictOp());
      return mutations['conflictDeleteAll']!;
    }
    final result = await _run('conflictDeleteAll', () async {});
    unawaited(_rescanAfterConflictOp());
    return result;
  }

  SyncthingRestClient? get _client =>
      _engine.restAuthState == RestAuthState.authenticated
          ? _engine.restClient
          : null;

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _engine.removeListener(_onEngineChanged);
    super.dispose();
  }
}
