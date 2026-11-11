/// REST client for the engine's localhost API.
///
/// Endpoint semantics were verified against the pinned engine v2.1.6 by
/// executing the real binary — see docs/REST-VERIFICATION.md:
///   GET /rest/noauth/health   -> 200 {"status":"OK"} (no API key needed)
///   GET /rest/system/ping     -> 403 without key, 200 {"ping":"pong"} with key
///   GET /rest/system/version  -> version JSON
///   GET /rest/system/status   -> includes `myID` (local device ID)
/// Note: v2 answers 403 (not 401) for missing/incorrect API keys — both are
/// treated as authentication failures.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'tls_pin.dart';
import 'sync_models.dart';

class EngineVersionInfo {
  const EngineVersionInfo({
    required this.version,
    required this.codename,
    required this.os,
    required this.arch,
    required this.longVersion,
  });

  final String version;
  final String codename;
  final String os;
  final String arch;
  final String longVersion;

  factory EngineVersionInfo.fromJson(Map<String, Object?> json) {
    return EngineVersionInfo(
      version: json['version'] as String? ?? '',
      codename: json['codename'] as String? ?? '',
      os: json['os'] as String? ?? '',
      arch: json['arch'] as String? ?? '',
      longVersion: json['longVersion'] as String? ?? '',
    );
  }
}

/// Base class for REST failures; the UI surfaces these verbatim —
/// no success is ever shown before an operation actually succeeded.
class RestFailure implements Exception {
  const RestFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

class RestAuthFailure extends RestFailure {
  const RestAuthFailure(int statusCode)
      : super('Authentication failed (HTTP $statusCode). API key rejected by engine.');
}

class RestStatusFailure extends RestFailure {
  // Not const: the message is computed from the optional body (method calls
  // are not allowed in const constructor initializers).
  RestStatusFailure(this.statusCode, [String? body])
      : super(
          body == null || body.isEmpty
              ? 'Engine returned HTTP $statusCode.'
              : 'Engine returned HTTP $statusCode: $body',
        );
  final int statusCode;
}

class RestConnectionFailure extends RestFailure {
  const RestConnectionFailure(String detail) : super('Cannot reach engine: $detail');
}

class RestTimeoutFailure extends RestFailure {
  const RestTimeoutFailure() : super('Engine request timed out.');
}

class RestFormatFailure extends RestFailure {
  const RestFormatFailure(String detail) : super('Malformed engine response: $detail');
}

class SyncthingRestClient {
  SyncthingRestClient({
    required this.guiAddress,
    required this.apiKey,
    required String? pinnedCertSha256,
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 10),
  }) : _client = client ?? _buildClient(pinnedCertSha256);

  final String guiAddress;
  final String apiKey;
  final Duration requestTimeout;

  final http.Client _client;

  /// Builds an HTTP client whose bad-certificate callback trusts only the
  /// engine's pinned certificate. Fail-closed: with no pin, every TLS
  /// certificate error is rejected (decision D7).
  static http.Client _buildClient(String? pinnedCertSha256) {
    final inner = HttpClient()
      ..badCertificateCallback = (cert, host, port) =>
          TlsPin.matches(cert, pinnedCertSha256);
    return IOClient(inner);
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = guiAddress.contains('://')
        ? guiAddress
        : 'https://$guiAddress';
    return Uri.parse('$normalized$path').replace(queryParameters: query);
  }

  Future<Object?> _getJson(
    String path, {
    bool authenticated = true,
    Map<String, String>? query,
  }) async {
    final headers = <String, String>{};
    if (authenticated) headers['X-API-Key'] = apiKey;
    http.Response response;
    try {
      response = await _client
          .get(_uri(path, query), headers: headers)
          .timeout(requestTimeout);
    } on TimeoutException {
      throw const RestTimeoutFailure();
    } on SocketException catch (e) {
      throw RestConnectionFailure(e.message);
    } on HandshakeException catch (e) {
      throw RestConnectionFailure('TLS handshake failed (${e.type})');
    } on http.ClientException catch (e) {
      throw RestConnectionFailure(e.message);
    }
    switch (response.statusCode) {
      case 200:
      case 201:
        try {
          return json.decode(utf8.decode(response.bodyBytes));
        } on FormatException catch (e) {
          throw RestFormatFailure(e.message);
        }
      case 401:
      case 403:
        throw RestAuthFailure(response.statusCode);
      default:
        // Engine error bodies are plain text (verified): e.g. the db/file
        // 404 body is `No such object in the index`, unknown folders answer
        // `no such folder`. Surface them verbatim.
        throw RestStatusFailure(
          response.statusCode,
          utf8.decode(response.bodyBytes, allowMalformed: true).trim(),
        );
    }
  }

  /// Liveness probe; deliberately unauthenticated (verified endpoint).
  Future<bool> health() async {
    final result = await _getJson('/rest/noauth/health', authenticated: false);
    return result is Map && result['status'] == 'OK';
  }

  Future<EngineVersionInfo> version() async {
    final result = await _getJson('/rest/system/version');
    if (result is! Map) {
      throw const RestFormatFailure('version payload is not an object');
    }
    return EngineVersionInfo.fromJson(result.cast<String, Object?>());
  }

  /// Local device ID. The v1 `--device-id` CLI flag was removed in engine v2;
  /// REST is the verified source (docs/REST-VERIFICATION.md).
  Future<String> localDeviceId() async {
    final result = await _getJson('/rest/system/status');
    if (result is! Map) {
      throw const RestFormatFailure('status payload is not an object');
    }
    final myId = result['myID'] as String?;
    if (myId == null || myId.isEmpty) {
      throw const RestFormatFailure('status payload has no myID');
    }
    return myId;
  }

  /// Full system status subset (myID + uptime; verified payload).
  Future<SystemStatus> systemStatus() async {
    final result = await _getJson('/rest/system/status');
    if (result is! Map) {
      throw const RestFormatFailure('status payload is not an object');
    }
    return SystemStatus.fromJson(result.cast<String, Object?>());
  }

  /// Per-device connection state + byte totals. Verified on v2.1.6: the
  /// payload carries NO rate fields — rates are computed by the app from
  /// successive snapshots (DashboardController).
  Future<ConnectionsSnapshot> connections() async {
    final result = await _getJson('/rest/system/connections');
    if (result is! Map) {
      throw const RestFormatFailure('connections payload is not an object');
    }
    return ConnectionsSnapshot.fromJson(result.cast<String, Object?>());
  }

  /// Per-folder sync state for one configured folder.
  Future<FolderStatus> folderStatus(String folderId) async {
    final result = await _getJson(
      '/rest/db/status',
      query: {'folder': folderId},
    );
    if (result is! Map) {
      throw const RestFormatFailure('db/status payload is not an object');
    }
    return FolderStatus.fromJson(result.cast<String, Object?>());
  }

  /// Configured folders (modern config API).
  Future<List<FolderConfig>> configFolders() async {
    final result = await _getJson('/rest/config/folders');
    if (result is! List) {
      throw const RestFormatFailure('config/folders payload is not a list');
    }
    return result
        .whereType<Map>()
        .map((m) => FolderConfig.fromJson(m.cast<String, Object?>()))
        .toList();
  }

  /// Configured devices (modern config API).
  Future<List<DeviceConfig>> configDevices() async {
    final result = await _getJson('/rest/config/devices');
    if (result is! List) {
      throw const RestFormatFailure('config/devices payload is not a list');
    }
    return result
        .whereType<Map>()
        .map((m) => DeviceConfig.fromJson(m.cast<String, Object?>()))
        .toList();
  }

  // ------------------------------------------------------------------------
  // M3 config mutations + pairing. Verb and payload semantics below were all
  // executed against the real pinned engine v2.1.6 (scripts/rest_verify_m3.sh
  // and scripts/pairing_e2e.sh; captured shapes in logs/rest-verify-results.txt
  // and docs/REST-VERIFICATION.md):
  //   POST   /rest/config/folders            200 empty body; upsert by id;
  //                                          empty path -> 500 with text
  //   PATCH  /rest/config/folders/{id}       200 empty body; partial update
  //   DELETE /rest/config/folders/{id}       200; then GET -> 404
  //   POST   /rest/config/devices            200; invalid ID -> 400 with text
  //   PATCH  /rest/config/devices/{id}       200; partial update
  //   DELETE /rest/config/devices/{id}       200
  //   GET    /rest/cluster/pending/devices   map[deviceID] -> {time,name,address}
  //   GET    /rest/cluster/pending/folders   map[folderID] -> {offeredBy:{…}}
  //   DELETE /rest/cluster/pending/devices?device=…
  //   DELETE /rest/cluster/pending/folders?folder=…&device=…
  //   GET    /rest/config/restart-required   {requiresRestart:bool}
  //
  // The engine always re-adds the LOCAL device to a folder's device list on
  // save (verified) — the client never needs to send self.
  // ------------------------------------------------------------------------

  Future<http.Response> _mutate(
    String method,
    String path, {
    Map<String, String>? query,
    Object? body,
  }) async {
    final headers = <String, String>{'X-API-Key': apiKey};
    if (body != null) headers['Content-Type'] = 'application/json';
    http.Response response;
    try {
      final request = _client
          .send(http.Request(method, _uri(path, query))
            ..headers.addAll(headers)
            ..body = body == null ? '' : json.encode(body))
          .timeout(requestTimeout);
      response = await http.Response.fromStream(await request);
    } on TimeoutException {
      throw const RestTimeoutFailure();
    } on SocketException catch (e) {
      throw RestConnectionFailure(e.message);
    } on HandshakeException catch (e) {
      throw RestConnectionFailure('TLS handshake failed (${e.type})');
    } on http.ClientException catch (e) {
      throw RestConnectionFailure(e.message);
    }
    switch (response.statusCode) {
      case 200:
      case 201:
      case 204:
        return response;
      case 401:
      case 403:
        throw RestAuthFailure(response.statusCode);
      default:
        // Engine error bodies are plain text (verified) — surface them
        // verbatim, e.g. `folder "x": folder has empty path`.
        final text = utf8.decode(response.bodyBytes, allowMalformed: true);
        throw RestStatusFailure(response.statusCode, text.trim());
    }
  }

  /// Creates (or upserts) a folder. Verified: 200 with an empty body.
  Future<void> createFolder(FolderConfig folder) async {
    await _mutate('POST', '/rest/config/folders', body: folder.toCreateJson());
  }

  /// Partially updates an existing folder (PATCH semantics verified).
  Future<void> updateFolder(String id, Map<String, Object?> patch) async {
    await _mutate(
      'PATCH',
      '/rest/config/folders/${Uri.encodeComponent(id)}',
      body: patch,
    );
  }

  /// Deletes a folder from the config. Files on disk are KEPT by the engine
  /// (verified default); the UI must say so in its confirmation dialog.
  Future<void> deleteFolder(String id) async {
    await _mutate('DELETE', '/rest/config/folders/${Uri.encodeComponent(id)}');
  }

  /// Adds a remote device (verified: 200; invalid ID -> 400 with text).
  Future<void> createDevice(DeviceConfig device) async {
    await _mutate('POST', '/rest/config/devices', body: device.toCreateJson());
  }

  /// Partially updates an existing device (verified PATCH semantics).
  Future<void> updateDevice(String id, Map<String, Object?> patch) async {
    await _mutate(
      'PATCH',
      '/rest/config/devices/${Uri.encodeComponent(id)}',
      body: patch,
    );
  }

  /// Removes a remote device (verified: 200; the engine also unshares it
  /// from folders). Files and folders on disk are untouched.
  Future<void> deleteDevice(String id) async {
    await _mutate('DELETE', '/rest/config/devices/${Uri.encodeComponent(id)}');
  }

  /// Incoming pairing requests (devices that contacted us but are not in the
  /// config). Empty map when none. Verified shape on v2.1.6.
  Future<List<PendingDevice>> pendingDevices() async {
    final result = await _getJson('/rest/cluster/pending/devices');
    if (result is! Map) {
      throw const RestFormatFailure('pending devices payload is not a map');
    }
    final out = <PendingDevice>[];
    result.forEach((key, value) {
      if (value is Map) {
        out.add(PendingDevice.fromJson(
          key.toString(),
          value.cast<String, Object?>(),
        ));
      }
    });
    return out;
  }

  /// Incoming folder offers, one entry per (folder, offering device).
  Future<List<PendingFolderOffer>> pendingFolders() async {
    final result = await _getJson('/rest/cluster/pending/folders');
    if (result is! Map) {
      throw const RestFormatFailure('pending folders payload is not a map');
    }
    return PendingFolderOffer.listFromJson(result.cast<String, Object?>());
  }

  /// Ignores an incoming pairing request (verified DELETE verb + param).
  Future<void> dismissPendingDevice(String deviceId) async {
    await _mutate(
      'DELETE',
      '/rest/cluster/pending/devices',
      query: {'device': deviceId},
    );
  }

  /// Ignores an incoming folder offer from one device (verified params).
  Future<void> dismissPendingFolder({
    required String folderId,
    required String deviceId,
  }) async {
    await _mutate(
      'DELETE',
      '/rest/cluster/pending/folders',
      query: {'folder': folderId, 'device': deviceId},
    );
  }

  /// True when the engine says a restart is needed to fully apply pending
  /// config changes (verified endpoint; folder/device CRUD returned false —
  /// changes apply live).
  Future<bool> restartRequired() async {
    final result = await _getJson('/rest/config/restart-required');
    if (result is! Map) {
      throw const RestFormatFailure('restart-required payload is not a map');
    }
    return result['requiresRestart'] == true;
  }

  /// Asks the engine to restart itself (POST /rest/system/restart). The
  /// engine exits with its restart exit code and the native supervisor
  /// relaunches it — the app does not kill the process for this path.
  Future<void> requestEngineRestart() async {
    await _mutate('POST', '/rest/system/restart');
  }

  // ------------------------------------------------------------------------
  // v1.9.0 — native Syncthing settings. GET /rest/config/options returns the
  // full options object; PATCH /rest/config/options applies a partial merge
  // (same PATCH semantics verified for folders/{id} and devices/{id} in M3 —
  // the engine treats config sub-paths uniformly). Some option changes only
  // apply after a restart: check restartRequired() (verified endpoint) after
  // saving and offer the restart action.
  // ------------------------------------------------------------------------

  /// Full engine options object (GET /rest/config/options).
  Future<Map<String, Object?>> configOptions() async {
    final result = await _getJson('/rest/config/options');
    if (result is! Map) {
      throw const RestFormatFailure('config/options payload is not an object');
    }
    return result.cast<String, Object?>();
  }

  /// Applies a partial options update (PATCH /rest/config/options). Only the
  /// provided keys are touched; the engine merges the rest.
  Future<void> updateOptions(Map<String, Object?> patch) async {
    await _mutate('PATCH', '/rest/config/options', body: patch);
  }

  /// Replaces the ENTIRE options object (PUT /rest/config/options) — used by
  /// the raw JSON editor where the user may also REMOVE keys, which a PATCH
  /// merge cannot express.
  Future<void> replaceOptions(Map<String, Object?> options) async {
    await _mutate('PUT', '/rest/config/options', body: options);
  }

  // ------------------------------------------------------------------------
  // v1.13.0 — GUI access credentials. Every contract below was executed
  // against the real engine binary (scripts/verify_gui_credentials_v1130.sh,
  // 16/16 PASS on the host build; same config-API lineage as the pinned
  // v2.1.7, whose lib/api/confighandler.go postAdjustGui we also read):
  //   GET   /rest/config/gui   full object; password = bcrypt HASH when set
  //   PATCH /rest/config/gui   partial merge over the CURRENT gui config;
  //                            a changed password is bcrypt-hashed BY THE
  //                            ENGINE (plaintext in, $2a$ hash stored);
  //                            {user:"",password:""} disables auth;
  //                            omitting the password key keeps the old hash
  //                            (the "leave blank to keep current" design).
  // With credentials set the middleware chain is: API key first (our client
  // is unaffected), then the 7-day session cookie, then basic auth; the GUI
  // serves its own login page for browsers (no HTTP 401 by default).
  // ------------------------------------------------------------------------

  /// GUI access configuration (GET /rest/config/gui). [GuiAccessConfig]
  /// carries the bcrypt password HASH when credentials are set — treat it
  /// like the API key: never log it, never display it.
  Future<GuiAccessConfig> configGui() async {
    final result = await _getJson('/rest/config/gui');
    if (result is! Map) {
      throw const RestFormatFailure('config/gui payload is not an object');
    }
    return GuiAccessConfig.fromJson(result.cast<String, Object?>());
  }

  /// Patches GUI credentials (PATCH /rest/config/gui). Only the provided
  /// keys are sent: a non-empty plaintext [password] is bcrypt-hashed by the
  /// engine on save (verified); omitting [password] keeps the current one;
  /// empty [user] + empty [password] disables GUI authentication.
  Future<void> updateGuiCredentials({String? user, String? password}) async {
    await _mutate(
      'PATCH',
      '/rest/config/gui',
      body: {
        'user': ?user,
        'password': ?password,
      },
    );
  }

  // -----------------------------------------------------------------------
  // M4 — files & sync operations. All verbs/params below were executed
  // against the real pinned engine v2.1.6 (scripts/rest_verify_m4.sh,
  // rest_verify_m4b.sh, rest_verify_m4c.sh; captured shapes in
  // test/fixtures/m4-*.json, transcripts in logs/rest-verify-m4*.txt):
  //   GET  /rest/db/browse?folder=&prefix=&levels=&dirsonly=
  //        200 [{name, modTime, size, type, children?}]; prefix gets a
  //        trailing "/" appended by the engine automatically; a LEADING
  //        slash returns [] (verified); unknown folder -> 500 "no such
  //        folder"; a settled global index can lag disk changes by seconds
  //        (watcher -> global-set propagation, verified 2-10 s)
  //   GET  /rest/db/file?folder=&file=    200 {global:{...}, local:{...},
  //        availability:[{id, fromTemporary}]}; missing file -> 404 plain
  //        text "No such object in the index"
  //   POST /rest/db/scan?folder=          200; optional &sub=<relpath>
  //   POST /rest/db/override?folder=      200 immediately; the engine runs
  //        the override ASYNC (verified in engine source: `go m.Override`)
  //   POST /rest/db/revert?folder=        200 immediately; async like above
  //   GET  /rest/db/ignores?folder=       200 {ignore:[...]|null,
  //        expanded:[...]|null, error:null}; POST {"ignore":[...]} 200 and
  //        the pattern takes effect after rescan (verified live: *.tmp
  //        blocked a file from syncing, !keep.tmp allowed it)
  //   GET  /rest/folder/errors?folder=    200 {folder, errors:null|[{
  //        path, error}], page, perpage}; unknown folder -> 404
  //   GET  /rest/db/completion?device=&folder=  200 {completion,
  //        globalBytes, globalItems, needBytes, needDeletes, needItems,
  //        remoteState, sequence}
  // -----------------------------------------------------------------------

  /// Lists one directory of [folderId]. [prefix] is the relative directory
  /// path (empty = root; NO leading slash — the engine returns [] for one,
  /// verified). `levels=1` keeps responses bounded; the UI renders the
  /// top-level entries and navigates into [prefix] subdirectories on tap.
  Future<List<BrowseEntry>> browse(
    String folderId, {
    String prefix = '',
    bool dirsOnly = false,
    int levels = 1,
  }) async {
    final query = <String, String>{
      'folder': folderId,
      'levels': '$levels',
      if (dirsOnly) 'dirsonly': 'true',
      if (prefix.isNotEmpty) 'prefix': prefix,
    };
    final result = await _getJson('/rest/db/browse', query: query);
    if (result is! List) {
      throw const RestFormatFailure('browse payload is not a list');
    }
    return result
        .whereType<Map>()
        .map((m) => BrowseEntry.fromJson(m.cast<String, Object?>()))
        .toList();
  }

  /// Details for one file (global/local version views + availability).
  /// Throws [RestStatusFailure] with the engine's verbatim 404 text when the
  /// file is not in the index.
  Future<FileDetail> fileInfo(String folderId, String relPath) async {
    final result = await _getJson(
      '/rest/db/file',
      query: {'folder': folderId, 'file': relPath},
    );
    if (result is! Map) {
      throw const RestFormatFailure('db/file payload is not an object');
    }
    return FileDetail.fromJson(result.cast<String, Object?>());
  }

  /// Per-file pull errors of a folder. Empty list when none (the verified
  /// empty body carries `errors: null`).
  Future<FolderErrorsResult> folderErrors(String folderId) async {
    final result = await _getJson(
      '/rest/folder/errors',
      query: {'folder': folderId},
    );
    if (result is! Map) {
      throw const RestFormatFailure('folder/errors payload is not an object');
    }
    return FolderErrorsResult.fromJson(result.cast<String, Object?>());
  }

  /// Current ignore patterns (raw .stignore lines) + engine-expanded set.
  Future<FolderIgnores> ignores(String folderId) async {
    final result = await _getJson(
      '/rest/db/ignores',
      query: {'folder': folderId},
    );
    if (result is! Map) {
      throw const RestFormatFailure('db/ignores payload is not an object');
    }
    return FolderIgnores.fromJson(result.cast<String, Object?>());
  }

  /// Replaces the folder's .stignore with [patterns] (one per line, saved
  /// verbatim; comment lines (#) are preserved by the engine — verified).
  Future<void> saveIgnores(String folderId, List<String> patterns) async {
    await _mutate(
      'POST',
      '/rest/db/ignores',
      query: {'folder': folderId},
      body: {'ignore': patterns},
    );
  }

  /// Triggers a scan of the whole folder (or of [subPath] relative to the
  /// folder root — verified `&sub=` accepted). Returns when the engine has
  /// ACCEPTED the request; scanning itself continues asynchronously.
  Future<void> rescan(String folderId, {String? subPath}) async {
    await _mutate(
      'POST',
      '/rest/db/scan',
      query: {
        'folder': folderId,
        if (subPath != null && subPath.isNotEmpty) 'sub': subPath,
      },
    );
  }

  /// Requests an OVERRIDE of a send-only folder (publish local state as
  /// global). The engine answers 200 immediately and performs the override
  /// asynchronously — callers must observe /rest/db/status afterwards
  /// instead of assuming completion.
  Future<void> overrideFolder(String folderId) async {
    await _mutate('POST', '/rest/db/override', query: {'folder': folderId});
  }

  /// Requests a REVERT of a receive-only folder (discard local changes).
  /// Asynchronous like [overrideFolder].
  Future<void> revertFolder(String folderId) async {
    await _mutate('POST', '/rest/db/revert', query: {'folder': folderId});
  }

  /// How much of the folder the given device has (0-100) plus byte
  /// counters. Verified for a fully-synced remote device: completion 100.
  Future<DeviceCompletion> completion({
    required String deviceId,
    required String folderId,
  }) async {
    final result = await _getJson(
      '/rest/db/completion',
      query: {'device': deviceId, 'folder': folderId},
    );
    if (result is! Map) {
      throw const RestFormatFailure('db/completion payload is not an object');
    }
    return DeviceCompletion.fromJson(result.cast<String, Object?>());
  }

  /// Engine-side ID validation/canonicalisation. The response is 200 with
  /// `{error: "…"}` for invalid IDs (verified) — an error body is a RESULT
  /// here, not an HTTP failure.
  Future<String?> engineDeviceIdCheck(String id) async {
    final result = await _getJson(
      '/rest/svc/deviceid',
      query: {'id': id},
    );
    if (result is Map) return result['error'] as String?;
    return null;
  }

  /// Events long-poll. [since] is the last seen event id (0 = from engine
  /// start); [timeoutSeconds] is the ENGINE-side long-poll window and must
  /// stay below [requestTimeout]. Returns [] when no newer events exist.
  Future<List<EngineEvent>> events({
    int since = 0,
    int limit = 100,
    int timeoutSeconds = 2,
  }) async {
    final result = await _getJson(
      '/rest/events',
      query: {
        'since': '$since',
        'limit': '$limit',
        'timeout': '$timeoutSeconds',
      },
    );
    if (result is! List) {
      throw const RestFormatFailure('events payload is not a list');
    }
    return result
        .whereType<Map>()
        .map((m) => EngineEvent.fromJson(m.cast<String, Object?>()))
        .toList();
  }

  void close() {
    _client.close();
  }
}
