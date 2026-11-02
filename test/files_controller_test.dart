/// FilesController tests: the browse state machine (loading/ready/error,
/// navigation, conflicts filter), the ignore editor state, the folder
/// errors read, and the honest outcome contract of the sync operations
/// (rescan/override/revert are REQUESTS — the engine runs them
/// asynchronously; revert observes the verified receiveOnlyChangedFiles
/// counter). Mocks live in tests only.
library;

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/dashboard_controller.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';
import 'package:syncthing_flow/engine/engine_controller.dart';
import 'package:syncthing_flow/engine/engine_state.dart';
import 'package:syncthing_flow/engine/files_controller.dart';
import 'package:syncthing_flow/engine/rest_client.dart';
import 'package:syncthing_flow/engine/sync_config_controller.dart';
import 'package:syncthing_flow/engine/sync_models.dart';

class _FakeBridge extends EngineBridge {
  final _state = StreamController<EngineSnapshot>.broadcast();
  final _logs = StreamController<String>.broadcast();

  @override
  Future<BootstrapInfo> bootstrap() async => const BootstrapInfo(
        configExists: true,
        configDir: '/data/data/org.syncthing.modern/files',
        binaryPath: '/native/lib/libsyncthing.so',
        abi: 'arm64-v8a',
      );

  @override
  Future<bool> ensureConfig() async => true;

  @override
  Future<GuiConfigInfo> getConfigInfo() async =>
      const GuiConfigInfo(guiAddress: '127.0.0.1:8384', apiKey: 'test-key');

  @override
  Future<String?> getCertFingerprint() async => 'a' * 64;

  @override
  Future<EngineSnapshot> getEngineState() async =>
      const EngineSnapshot(status: EngineStatus.active);

  @override
  Stream<EngineSnapshot> get stateStream => _state.stream;

  @override
  Stream<String> get logStream => _logs.stream;
}

class _ScriptedClient extends SyncthingRestClient {
  _ScriptedClient()
      : super(guiAddress: '127.0.0.1:8384', apiKey: 'k', pinnedCertSha256: null);

  @override
  Future<bool> health() async => true;

  @override
  Future<EngineVersionInfo> version() async => const EngineVersionInfo(
        version: 'v2.1.6',
        codename: 'Hafnium Hornet',
        os: 'android',
        arch: 'arm64',
        longVersion: 'test',
      );

  @override
  Future<String> localDeviceId() async =>
      'H7SZUW3-EPKBLPI-KQRFGWP-XYZJKLW-4KAOQCO-33J2AHN-Y4LPZPA-CAIL7QB';

  List<List<BrowseEntry>> browseValues = [];
  Object? browseError;
  int browseCalls = 0;
  final List<String> browsePrefixes = [];

  FileDetail? fileDetailValue;
  Object? fileDetailError;

  FolderIgnores? ignoresValue;
  Object? ignoresError;
  List<String>? savedPatterns;

  FolderErrorsResult? folderErrorsValue;
  Object? folderErrorsError;

  List<FolderStatus> folderStatusValues = [];

  @override
  Future<List<BrowseEntry>> browse(
    String folderId, {
    String prefix = '',
    bool dirsOnly = false,
    int levels = 1,
  }) async {
    browseCalls++;
    browsePrefixes.add(prefix);
    final error = browseError;
    if (error != null) throw error;
    if (browseValues.isEmpty) {
      throw const RestConnectionFailure('scripted client exhausted');
    }
    return browseValues.removeAt(0);
  }

  @override
  Future<FileDetail> fileInfo(String folderId, String relPath) async {
    final error = fileDetailError;
    if (error != null) throw error;
    final value = fileDetailValue;
    if (value == null) {
      throw const RestConnectionFailure('scripted client exhausted');
    }
    return value;
  }

  @override
  Future<FolderIgnores> ignores(String folderId) async {
    final error = ignoresError;
    if (error != null) throw error;
    final value = ignoresValue;
    if (value == null) {
      throw const RestConnectionFailure('scripted client exhausted');
    }
    return value;
  }

  @override
  Future<void> saveIgnores(String folderId, List<String> patterns) async {
    savedPatterns = patterns;
  }

  @override
  Future<FolderErrorsResult> folderErrors(String folderId) async {
    final error = folderErrorsError;
    if (error != null) throw error;
    final value = folderErrorsValue;
    if (value == null) {
      throw const RestConnectionFailure('scripted client exhausted');
    }
    return value;
  }

  FolderStatus? _lastFolderStatus;

  @override
  Future<FolderStatus> folderStatus(String folderId) async {
    // The dashboard polls this endpoint in parallel with the controller's
    // revert observation, so the LAST queued value repeats when the queue
    // runs dry (a bounded wait still terminates via its own deadline).
    if (folderStatusValues.isNotEmpty) {
      _lastFolderStatus = folderStatusValues.removeAt(0);
    }
    final last = _lastFolderStatus;
    if (last == null) {
      throw const RestConnectionFailure('scripted client exhausted');
    }
    return last;
  }

  @override
  Future<List<FolderConfig>> configFolders() async => const [
        FolderConfig(
          id: 'photos',
          label: 'Photos',
          path: '/data/photos',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
      ];

  @override
  Future<List<DeviceConfig>> configDevices() async => const [];

  @override
  Future<void> rescan(String folderId, {String? subPath}) async {}

  @override
  Future<void> overrideFolder(String folderId) async {}

  @override
  Future<void> revertFolder(String folderId) async {}
}

BrowseEntry _dir(String name, [List<BrowseEntry> children = const []]) =>
    BrowseEntry(
      name: name,
      modTime: '2026-10-13T07:20:46Z',
      size: 0,
      type: 'FILE_INFO_TYPE_DIRECTORY',
      children: children,
    );

BrowseEntry _file(String name, int size, {bool conflict = false}) =>
    BrowseEntry(
      name: conflict
          ? '$name.sync-conflict-20260101-000000-x.txt'
          : name,
      modTime: '2026-10-13T07:20:46Z',
      size: size,
      type: 'FILE_INFO_TYPE_FILE',
    );

void main() {
  Future<(FilesController, _ScriptedClient)> buildController(
    _ScriptedClient client,
  ) async {
    final bridge = _FakeBridge();
    final engine = EngineController(
      bridge: bridge,
      clientFactory: ({required guiAddress, required apiKey, pinnedCertSha256}) =>
          client,
    );
    await engine.bootstrap();
    // The fake bridge emits no state-stream events, so bootstrap() never
    // auto-triggers the REST probe; run it explicitly (same call the real
    // ACTIVE transition makes) so the session is authenticated.
    await engine.refreshRestInfo();
    final dashboard = DashboardController(engine: engine);
    final config = SyncConfigController(engine: engine)
      ..folders = const [
        FolderConfig(
          id: 'photos',
          label: 'Photos',
          path: '/data/photos',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
        FolderConfig(
          id: 'docs',
          label: 'Docs',
          path: '/data/docs',
          type: 'sendreceive',
          paused: false,
          deviceIds: [],
        ),
      ];
    final files = FilesController(
      engine: engine,
      config: config,
      dashboard: dashboard,
    );
    return (files, client);
  }

  test('selectFolder loads the root listing (empty prefix, levels bounded)',
      () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_dir('docs'), _file('alpha.txt', 17)],
      ];
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    expect(files.browseState, ReadState.ready);
    expect(files.entries, hasLength(2));
    expect(files.selectedFolderId, 'photos');
    expect(client.browsePrefixes.single, '');
  });

  test('navigation appends path segments and requests the right prefix',
      () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_dir('docs')],
        [_file('report.txt', 12)],
      ];
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    await files.enterDirectory('docs');
    expect(files.path, ['docs']);
    expect(files.entries.single.name, 'report.txt');
    expect(client.browsePrefixes.last, 'docs');

    await files.navigateTo(const []);
    expect(files.path, isEmpty);
    expect(client.browsePrefixes.last, '');
  });

  test('browse failure surfaces the engine error verbatim; retry works',
      () async {
    final client = _ScriptedClient()
      ..browseError =
          RestStatusFailure(500, 'no such folder')
      ..browseValues = [
        [_file('alpha.txt', 17)],
      ];
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    expect(files.browseState, ReadState.error);
    expect(files.browseError, contains('no such folder'));

    client.browseError = null;
    await files.refresh();
    expect(files.browseState, ReadState.ready);
    expect(files.browseError, isNull);
  });

  test('conflict visibility: only engine-flagged names count; filter toggles',
      () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [
          _file('alpha.txt', 17),
          _file('alpha', 9, conflict: true),
          _dir('docs'),
        ],
      ];
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    expect(files.conflictEntries, hasLength(1));
    expect(files.conflictEntries.single.name, contains('.sync-conflict-'));

    expect(files.conflictsOnly, isFalse);
    files.toggleConflictsOnly();
    expect(files.conflictsOnly, isTrue);
  });

  test('file detail loads per file; engine 404 surfaces verbatim', () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_file('alpha.txt', 17)],
      ]
      ..fileDetailValue = FileDetail(
        global: const FileVersionInfo(
          name: 'alpha.txt',
          deleted: false,
          ignored: false,
          invalid: false,
          size: 17,
          modified: '2026-10-13T07:20:46Z',
          modifiedBy: 'H7SZUW3',
          numBlocks: 1,
        ),
        local: const FileVersionInfo(
          name: 'alpha.txt',
          deleted: false,
          ignored: false,
          invalid: false,
          size: 17,
          modified: '2026-10-13T07:20:46Z',
          modifiedBy: 'H7SZUW3',
          numBlocks: 1,
        ),
        availability: const [],
      );
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    await files.loadFileDetail('alpha.txt');
    expect(files.fileDetailState, ReadState.ready);
    expect(files.fileDetail!.global.size, 17);
    expect(files.fileDetail!.local.size, 17);

    files.clearFileDetail();
    expect(files.fileDetail, isNull);

    client
      ..fileDetailError =
          RestStatusFailure(404, 'No such object in the index')
      ..fileDetailValue = null;
    await files.loadFileDetail('ghost.txt');
    expect(files.fileDetailState, ReadState.error);
    expect(files.fileDetailError, contains('No such object in the index'));
  });

  test('ignore editor: load, save verbatim, re-read what engine stored',
      () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_file('alpha.txt', 17)],
      ]
      ..ignoresValue = const FolderIgnores(
        patterns: [],
        expanded: [],
      );
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    await files.loadIgnores();
    expect(files.ignoresState, ReadState.ready);
    expect(files.ignores!.patterns, isEmpty,
        reason: 'verified: no .stignore yet reads as null/empty');

    client.ignoresValue = const FolderIgnores(
      patterns: ['*.tmp', '!keep.tmp'],
      expanded: ['*.tmp', '**/*.tmp', '!keep.tmp', '!**/keep.tmp'],
    );
    final result = await files.saveIgnores(['*.tmp', '!keep.tmp']);
    expect(result.isOk, isTrue);
    expect(client.savedPatterns, ['*.tmp', '!keep.tmp'],
        reason: 'saved verbatim — the engine stores comments and order');
    expect(files.ignores!.patterns, hasLength(2));
    expect(files.ignores!.expanded, contains('!**/keep.tmp'));
  });

  test('folder errors load: empty verified shape -> empty list', () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_file('alpha.txt', 17)],
      ]
      ..folderErrorsValue = const FolderErrorsResult(folder: 'photos', errors: []);
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    await files.loadFolderErrors();
    expect(files.folderErrorsState, ReadState.ready);
    expect(files.folderErrors!.errors, isEmpty);

    client
      ..folderErrorsError = RestStatusFailure(404, 'no such folder')
      ..folderErrorsValue = null;
    await files.loadFolderErrors();
    expect(files.folderErrorsState, ReadState.error);
    expect(files.folderErrorsError, contains('no such folder'));
  });

  test('rescan: engine acceptance yields ok and the listing refreshes',
      () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_file('alpha.txt', 17)],
        [_file('alpha.txt', 17), _file('gamma.txt', 5)],
      ];
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    expect(files.entries, hasLength(1));
    final result = await files.rescan();
    expect(result.isOk, isTrue);
    expect(files.entries, hasLength(2),
        reason: 'the listing is re-read after the accepted scan request');
  });

  test('revert observes the verified counter: 0 -> reported complete',
      () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_file('alpha.txt', 17)],
      ]
      // First poll (after 3 s): still reverting. Second poll: done.
      ..folderStatusValues = [
        const FolderStatus(
          state: 'idle',
          globalBytes: 17,
          localBytes: 17,
          needBytes: 0,
          globalFiles: 1,
          localFiles: 1,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
          receiveOnlyChangedFiles: 1,
        ),
        const FolderStatus(
          state: 'idle',
          globalBytes: 17,
          localBytes: 17,
          needBytes: 0,
          globalFiles: 1,
          localFiles: 1,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
          receiveOnlyChangedFiles: 0,
        ),
      ];
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    final result = await files.requestRevert(observe: const Duration(seconds: 8));
    expect(result.isOk, isTrue);
    expect(result.error, isNull,
        reason: 'the counter reached 0 — the message states completion');
  });

  test('revert still running after the observation window is reported as '
      'such — never as silent success', () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_file('alpha.txt', 17)],
      ]
      ..folderStatusValues = [
        const FolderStatus(
          state: 'idle',
          globalBytes: 17,
          localBytes: 17,
          needBytes: 0,
          globalFiles: 1,
          localFiles: 1,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
          receiveOnlyChangedFiles: 1,
        ),
        const FolderStatus(
          state: 'idle',
          globalBytes: 17,
          localBytes: 17,
          needBytes: 0,
          globalFiles: 1,
          localFiles: 1,
          needFiles: 0,
          pullErrors: 0,
          errors: 0,
          receiveOnlyChangedFiles: 1,
        ),
      ];
    final (files, _) = await buildController(client);

    await files.selectFolder('photos');
    final result = await files.requestRevert(observe: const Duration(seconds: 4));
    expect(result.isOk, isTrue,
        reason: 'the engine ACCEPTED the request (2xx, verified)');
    expect(result.error, isNotNull);
    expect(result.error, contains('still running'));
  });

  test('statusOf reads from the dashboard snapshot (single source)', () async {
    final client = _ScriptedClient()
      ..browseValues = [
        [_file('alpha.txt', 17)],
      ];
    final (files, _) = await buildController(client);
    await files.selectFolder('photos');
    // No dashboard poll ran: the honest answer is null, not a fabricated
    // zero-state.
    expect(files.statusOf('photos'), isNull);
    expect(files.statusOf('missing'), isNull);
  });
}
