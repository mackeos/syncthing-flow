/// Live-sync models for the M2 dashboard.
///
/// Every field mapping here was verified against the real pinned engine
/// v2.1.6 by executing it (two-engine pairing run on the host) — the raw
/// responses live in `test/fixtures/m2-*.json` and the parser unit tests
/// read those exact files:
///
///   GET /rest/system/status        -> SystemStatus      (m2-system-status.json)
///   GET /rest/system/connections   -> ConnectionsSnapshot (m2-connections-paired.json)
///   GET /rest/db/status?folder=…   -> FolderStatus      (m2-db-status-synced.json)
///   GET /rest/config/folders       -> `List<FolderConfig>` (m2-config-folders.json)
///   GET /rest/config/devices       -> `List<DeviceConfig>` (m2-config-devices.json)
///   GET /rest/events?since=…       -> `List<EngineEvent>`  (m2-events-paired.json)
///
/// Engine v2.1.6 verification notes that shaped this design:
///   * `/rest/system/connections` carries **byte totals only** — the v1-era
///     `inBytesRate`/`outBytesRate` fields no longer exist — so transfer
///     rates are computed by the app from successive snapshots.
///   * A fresh `generate`d config has `<gui tls="false">`, yet the engine
///     accepts BOTH http and https on the GUI port (scheme auto-detect);
///     the app keeps its https:// + certificate-pinning model regardless.
library;

/// Subset of /rest/system/status the dashboard needs.
class SystemStatus {
  const SystemStatus({required this.myId, required this.uptimeSeconds});

  final String myId;

  /// Engine uptime in whole seconds (integer in the verified payload).
  final int uptimeSeconds;

  static SystemStatus fromJson(Map<String, Object?> json) {
    final myId = json['myID'];
    final uptime = json['uptime'];
    return SystemStatus(
      myId: myId is String ? myId : '',
      uptimeSeconds: uptime is num ? uptime.toInt() : 0,
    );
  }
}

/// One remote-device entry of /rest/system/connections (verified shape:
/// address, at, clientVersion, connected, crypto, inBytesTotal, isLocal,
/// outBytesTotal, paused, primary, startedAt, type — NO rate fields in v2).
class DeviceConnection {
  const DeviceConnection({
    required this.connected,
    required this.inBytesTotal,
    required this.outBytesTotal,
    this.address,
    this.clientVersion,
    this.type,
    this.isLocal,
    this.paused,
    this.startedAt,
    this.at,
  });

  final bool connected;
  final int inBytesTotal;
  final int outBytesTotal;
  final String? address;
  final String? clientVersion;
  final String? type;
  final bool? isLocal;
  final bool? paused;
  final String? startedAt;
  final String? at;

  static DeviceConnection fromJson(Map<String, Object?> json) {
    return DeviceConnection(
      connected: json['connected'] == true,
      inBytesTotal: _intOf(json['inBytesTotal']),
      outBytesTotal: _intOf(json['outBytesTotal']),
      address: json['address'] as String?,
      clientVersion: json['clientVersion'] as String?,
      type: json['type'] as String?,
      isLocal: json['isLocal'] as bool?,
      paused: json['paused'] as bool?,
      startedAt: json['startedAt'] as String?,
      at: json['at'] as String?,
    );
  }
}

/// v1.16.0: direct-vs-relay classification of the engine's connection
/// `type` string. Engine v2 uses compact lowercase values — fixture-
/// verified from a real paired session: a relayed peer reports
/// "relay-server" carrying the relay's address; direct transports report
/// "tcp-*" / "quic-*". Live re-verification against the pinned v2.1.7
/// host binary is part of the v1.16.0 gates. Anything unrecognized stays
/// `unknown` and the UI renders it as nothing — never a guess.
enum ConnectionKind { direct, relay, unknown }

extension DeviceConnectionKind on DeviceConnection {
  ConnectionKind get kind {
    final t = type;
    if (t == null || t.isEmpty) return ConnectionKind.unknown;
    final lower = t.toLowerCase();
    if (lower.contains('relay')) return ConnectionKind.relay;
    if (lower.startsWith('tcp') || lower.startsWith('quic')) {
      return ConnectionKind.direct;
    }
    return ConnectionKind.unknown;
  }
}

/// /rest/system/connections response: per-device map + the device-less
/// totals object (verified keys: at, inBytesTotal, outBytesTotal).
class ConnectionsSnapshot {
  const ConnectionsSnapshot({
    required this.connections,
    required this.totalInBytes,
    required this.totalOutBytes,
    this.totalAt,
  });

  final Map<String, DeviceConnection> connections;
  final int totalInBytes;
  final int totalOutBytes;
  final String? totalAt;

  static ConnectionsSnapshot fromJson(Map<String, Object?> json) {
    final rawConnections = json['connections'];
    final map = <String, DeviceConnection>{};
    if (rawConnections is Map) {
      rawConnections.forEach((key, value) {
        if (value is Map) {
          map[key.toString()] =
              DeviceConnection.fromJson(value.cast<String, Object?>());
        }
      });
    }
    final total = json['total'];
    var totalIn = 0;
    var totalOut = 0;
    String? totalAt;
    if (total is Map) {
      totalIn = _intOf(total['inBytesTotal']);
      totalOut = _intOf(total['outBytesTotal']);
      totalAt = total['at'] as String?;
    }
    return ConnectionsSnapshot(
      connections: map,
      totalInBytes: totalIn,
      totalOutBytes: totalOut,
      totalAt: totalAt,
    );
  }
}

/// Subset of /rest/db/status?folder=… (verified keys include state,
/// stateChanged, global*/local*/need* counters, pullErrors, errors,
/// invalid, error; M4 adds the inSync*/receiveOnlyChanged* counters —
/// present in the full-shape capture, test/fixtures/m4-status-sendonly.json).
class FolderStatus {
  const FolderStatus({
    required this.state,
    required this.globalBytes,
    required this.localBytes,
    required this.needBytes,
    required this.globalFiles,
    required this.localFiles,
    required this.needFiles,
    required this.pullErrors,
    required this.errors,
    this.stateChanged,
    this.invalid,
    this.error,
    this.inSyncBytes = 0,
    this.inSyncFiles = 0,
    this.receiveOnlyChangedFiles = 0,
    this.receiveOnlyChangedBytes = 0,
  });

  /// idle | scanning | sync-waiting | sync-preparing | syncing | ...
  final String state;
  final int globalBytes;
  final int localBytes;
  final int needBytes;
  final int globalFiles;
  final int localFiles;
  final int needFiles;
  final int pullErrors;
  final int errors;
  final String? stateChanged;
  final String? invalid;
  final String? error;

  /// Bytes/files already in sync with the global set (verified keys).
  final int inSyncBytes;
  final int inSyncFiles;

  /// Locally changed files in a receive-only folder (verified counter —
  /// 1 while a local edit exists, 0 after a completed revert).
  final int receiveOnlyChangedFiles;
  final int receiveOnlyChangedBytes;

  static FolderStatus fromJson(Map<String, Object?> json) {
    return FolderStatus(
      state: json['state'] as String? ?? 'unknown',
      globalBytes: _intOf(json['globalBytes']),
      localBytes: _intOf(json['localBytes']),
      needBytes: _intOf(json['needBytes']),
      globalFiles: _intOf(json['globalFiles']),
      localFiles: _intOf(json['localFiles']),
      needFiles: _intOf(json['needFiles']),
      pullErrors: _intOf(json['pullErrors']),
      errors: _intOf(json['errors']),
      stateChanged: json['stateChanged'] as String?,
      invalid: json['invalid'] as String?,
      error: json['error'] as String?,
      inSyncBytes: _intOf(json['inSyncBytes']),
      inSyncFiles: _intOf(json['inSyncFiles']),
      receiveOnlyChangedFiles: _intOf(json['receiveOnlyChangedFiles']),
      receiveOnlyChangedBytes: _intOf(json['receiveOnlyChangedBytes']),
    );
  }
}

/// Per-folder file versioning configuration (v1.14.0, engine v2.1.7
/// contract verified 16/16 live — scripts/verify_versioning_v1140.sh).
///
/// Engine shape (GET/PATCH /rest/config/folders):
///   {"type":"simple","params":{"keep":"3"},"cleanupIntervalS":3600,
///    "fsPath":"","fsType":"basic"}
/// Types: simple{keep}, trashcan{cleanoutDays}, staggered{maxAge},
/// external{command}. Empty type + empty params = versioning OFF (the
/// engine normalizes a fresh folder to cleanupIntervalS 3600). Sending a
/// versioning object on PATCH REPLACES it wholesale; omitting the key
/// keeps the stored one — so the app always sends the full object it
/// holds (the controller re-reads after every save).
class VersioningConfig {
  const VersioningConfig({
    this.type = '',
    this.params = const {},
    this.cleanupIntervalS,
  });

  final String type;

  /// Engine params are stringly-typed ({"keep":"3"}).
  final Map<String, String> params;

  /// Background cleanup cadence; null = user left the default (the engine
  /// defaults to 3600s and clamps to 31536000 max, verified live).
  final int? cleanupIntervalS;

  bool get isEnabled => type.isNotEmpty;

  /// The parameter name each versioner type reads (verified in
  /// lib/versioner/*.go of the pinned engine source).
  static const Map<String, String> _paramKeyByType = {
    'simple': 'keep',
    'trashcan': 'cleanoutDays',
    'staggered': 'maxAge',
    'external': 'command',
  };

  /// The canonical param key for [type], or null for unknown/none.
  static String? paramKeyFor(String type) => _paramKeyByType[type];

  /// Builds a config for a type + human-entered parameter value (already
  /// validated by the form). Unknown/empty types produce a disabled config;
  /// an empty parameter keeps the engine's own default for that versioner.
  factory VersioningConfig.forType(String type, String? paramValue) {
    final key = _paramKeyByType[type];
    if (key == null) return const VersioningConfig();
    final value = paramValue?.trim() ?? '';
    return VersioningConfig(
      type: type,
      params: value.isEmpty ? const {} : {key: value},
    );
  }

  /// The single parameter value for known types ('' when unset).
  String get paramValue {
    final key = _paramKeyByType[type];
    if (key == null) return '';
    return params[key] ?? '';
  }

  /// Whether [type] has an app-side form (external round-trips untouched).
  static bool isKnownType(String type) => _paramKeyByType.containsKey(type);

  static VersioningConfig fromJson(Map<String, Object?> json) {
    final rawParams = json['params'];
    final params = <String, String>{};
    if (rawParams is Map) {
      for (final e in rawParams.entries) {
        if (e.value != null) params['${e.key}'] = '${e.value}';
      }
    }
    return VersioningConfig(
      type: json['type'] as String? ?? '',
      params: params,
      cleanupIntervalS: _intOf(json['cleanupIntervalS']),
    );
  }

  Map<String, Object?> toJson() => {
        'type': type,
        'params': params,
        'cleanupIntervalS': cleanupIntervalS ?? 3600,
        'fsPath': '',
        'fsType': 'basic',
      };

  @override
  bool operator ==(Object other) =>
      other is VersioningConfig &&
      other.type == type &&
      _mapEquals(other.params, params);

  // cleanupIntervalS is deliberately NOT part of identity: the engine
  // normalizes a fresh folder to its 3600 default while the app-side value
  // is null ("user left the default") — they are the same configuration.
  // The form's dirty check compares type + params, which is what it edits.
  @override
  int get hashCode => Object.hash(type, Object.hashAll(
      [for (final k in params.keys.toList()..sort()) '$k=${params[k]}']));

  static bool _mapEquals(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (b[k] != a[k]) return false;
    }
    return true;
  }
}

/// Subset of GET /rest/config/folders. M3 adds the fields the CRUD UI
/// manages; unknown engine fields are ignored on read and filled by the
/// engine's default-folder base on create (verified: POST body only needs
/// the fields it sets — everything else gets the engine defaults).
class FolderConfig {
  const FolderConfig({
    required this.id,
    required this.label,
    required this.path,
    required this.type,
    required this.paused,
    required this.deviceIds,
    this.rescanIntervalS = 3600,
    this.fsWatcherEnabled = true,
    this.versioning = const VersioningConfig(),
    this.order = 'random',
    this.ignorePerms = false,
    this.maxConflicts = 10,
    this.fsWatcherDelayS = 10.0,
    this.minDiskFreeValue = 1.0,
    this.minDiskFreeUnit = '%',
  });

  final String id;
  final String label;
  final String path;

  /// sendreceive | sendonly | receiveonly (v2 wire values).
  final String type;
  final bool paused;

  /// Every device sharing this folder INCLUDING this device itself (the
  /// engine always adds self on save — verified on v2.1.6).
  final List<String> deviceIds;
  final int rescanIntervalS;
  final bool fsWatcherEnabled;

  /// v1.14.0: file versioning (OFF by default — matches a fresh engine).
  final VersioningConfig versioning;

  /// v1.15.0: per-folder advanced options (engine v2.1.7 contract verified
  /// 15/15 live — scripts/verify_folder_advanced_v1150.sh).
  ///
  /// [order] — pull order. Engine v2 RENAMED 1.x "pullOrder" to "order"
  /// (typed enum PullOrder int32): random (default) / alphabetic /
  /// smallestFirst / largestFirst / oldestFirst / newestFirst. Invalid text
  /// is silently normalized to random by the engine — the app's fixed
  /// dropdown is the guard, the string round-trips verbatim for the six
  /// valid values.
  final String order;

  /// v1.15.0: true = do not apply remote permission bits (verified live:
  /// with ignorePerms a remote chmod 777 file lands with local umask modes
  /// 664; default false propagates 777). Useful on Android storage where
  /// permission bits are meaningless.
  final bool ignorePerms;

  /// v1.15.0: max conflict copies kept per file. Engine DEFAULT IS 10 (not
  /// -1 — verified). 0 = no conflict copies (verified behaviorally: the
  /// incoming newer version silently replaces the local one, nothing is
  /// archived); a negative value = unlimited.
  final int maxConflicts;

  /// v1.17.0: seconds between a detected filesystem change and the engine's
  /// rescan (fsWatcherEnabled governs whether the watcher runs at all).
  /// Live contract on v2.1.7 (scripts/rest_verify_v1170_config.sh): the
  /// pre-v2 name survives unchanged, a flat FLOAT at the folder top level,
  /// default 10, fractional values (7.5) accepted and read back exact.
  final double fsWatcherDelayS;

  /// v1.17.0: pause syncing when the folder's free space falls below this.
  /// Live contract on v2.1.7: `{value, unit}` object, default {1, "%"}; the
  /// engine silently accepts unknown unit strings (HTTP 200) — the UI, not
  /// the engine, is the guard, hence the fixed [kMinDiskFreeUnits] list.
  final double minDiskFreeValue;
  final String minDiskFreeUnit;

  /// Units the min-free-disk dropdown offers. The engine parses these plus
  /// SI/IEC spellings (kB/MB/GB/TB), but a wider menu invites typos the
  /// engine would store verbatim; four honest choices cover every Android
  /// use case (percent floor or an absolute floor).
  static const List<String> kMinDiskFreeUnits = ['%', 'KiB', 'MiB', 'GiB'];

  /// Whole seconds render without a decimal point (10, not 10.0) — the
  /// engine's own default is an integer 10 on the wire.
  String get fsWatcherDelaySText =>
      fsWatcherDelayS == fsWatcherDelayS.roundToDouble()
          ? '${fsWatcherDelayS.round()}'
          : '$fsWatcherDelayS';

  String get minDiskFreeValueText =>
      minDiskFreeValue == minDiskFreeValue.roundToDouble()
          ? '${minDiskFreeValue.round()}'
          : '$minDiskFreeValue';

  /// Remote sharing partners (deviceIds minus the local device).
  List<String> sharedWith(String localDeviceId) =>
      deviceIds.where((d) => d != localDeviceId).toList();

  /// v1.15.0: convenience for bulk mutations (launcher shortcuts) — only
  /// [paused] is commonly overridden, but the full field set keeps any
  /// future bulk edit honest (id/path are intentionally excluded: protocol
  /// identity never changes through this path).
  FolderConfig copyWith({
    String? label,
    String? type,
    bool? paused,
    List<String>? deviceIds,
    int? rescanIntervalS,
    bool? fsWatcherEnabled,
    VersioningConfig? versioning,
    String? order,
    bool? ignorePerms,
    int? maxConflicts,
    double? fsWatcherDelayS,
    double? minDiskFreeValue,
    String? minDiskFreeUnit,
  }) =>
      FolderConfig(
        id: id,
        label: label ?? this.label,
        path: path,
        type: type ?? this.type,
        paused: paused ?? this.paused,
        deviceIds: deviceIds ?? this.deviceIds,
        rescanIntervalS: rescanIntervalS ?? this.rescanIntervalS,
        fsWatcherEnabled: fsWatcherEnabled ?? this.fsWatcherEnabled,
        versioning: versioning ?? this.versioning,
        order: order ?? this.order,
        ignorePerms: ignorePerms ?? this.ignorePerms,
        maxConflicts: maxConflicts ?? this.maxConflicts,
        fsWatcherDelayS: fsWatcherDelayS ?? this.fsWatcherDelayS,
        minDiskFreeValue: minDiskFreeValue ?? this.minDiskFreeValue,
        minDiskFreeUnit: minDiskFreeUnit ?? this.minDiskFreeUnit,
      );

  static FolderConfig fromJson(Map<String, Object?> json) {
    final devices = <String>[];
    final rawDevices = json['devices'];
    if (rawDevices is List) {
      for (final d in rawDevices) {
        if (d is Map && d['deviceID'] is String) {
          devices.add(d['deviceID'] as String);
        }
      }
    }
    return FolderConfig(
      id: json['id'] as String? ?? '',
      label: json['label'] as String? ?? '',
      path: json['path'] as String? ?? '',
      type: json['type'] as String? ?? '',
      paused: json['paused'] == true,
      deviceIds: devices,
      rescanIntervalS: _intOf(json['rescanIntervalS']),
      fsWatcherEnabled: json['fsWatcherEnabled'] != false,
      versioning: json['versioning'] is Map
          ? VersioningConfig.fromJson(
              (json['versioning'] as Map).cast<String, Object?>())
          : const VersioningConfig(),
      // v1.15.0 (verified defaults on v2.1.7): order marshals as its text
      // form ('random' when unset); maxConflicts defaults to 10 — NOT 0
      // (0 disables conflict copies, so an absent field must stay 10).
      order: json['order'] as String? ?? 'random',
      ignorePerms: json['ignorePerms'] == true,
      maxConflicts:
          json['maxConflicts'] is num ? (json['maxConflicts'] as num).toInt() : 10,
      // v1.17.0 (verified defaults on v2.1.7): flat float + {value,unit}
      // object. An absent field keeps the constructor default (10 s / 1 %)
      // rather than inventing a different fallback.
      fsWatcherDelayS: json['fsWatcherDelayS'] is num
          ? (json['fsWatcherDelayS'] as num).toDouble()
          : 10.0,
      minDiskFreeValue: _minDiskFreeValueOf(json['minDiskFree']),
      minDiskFreeUnit: _minDiskFreeUnitOf(json['minDiskFree']),
    );
  }

  static double _minDiskFreeValueOf(Object? raw) =>
      raw is Map && raw['value'] is num
          ? (raw['value'] as num).toDouble()
          : 1.0;

  static String _minDiskFreeUnitOf(Object? raw) =>
      raw is Map && raw['unit'] is String ? raw['unit'] as String : '%';

  /// Body for POST /rest/config/folders (create). The engine merges over its
  /// default folder base — verified on v2.1.6 that omitted fields keep
  /// defaults and `devices` is extended with the local device. v1.14.0:
  /// versioning rides along (verified live: inline versioning on POST
  /// round-trips, scripts/verify_versioning_v1140.sh check 2).
  Map<String, Object?> toCreateJson() => {
        'id': id,
        'label': label,
        'path': path,
        'type': type,
        'paused': paused,
        'rescanIntervalS': rescanIntervalS,
        'fsWatcherEnabled': fsWatcherEnabled,
        'versioning': versioning.toJson(),
        // v1.15.0 advanced options (verified round-trips + merge semantics:
        // providing overwrites, omitting keeps — the app always holds the
        // full current state, so it always sends all three).
        'order': order,
        'ignorePerms': ignorePerms,
        'maxConflicts': maxConflicts,
        'fsWatcherDelayS': fsWatcherDelayS,
        'minDiskFree': {'value': minDiskFreeValue, 'unit': minDiskFreeUnit},
        'devices': [for (final d in deviceIds) {'deviceID': d}],
      };

  /// Body for PATCH /rest/config/folders/{id} (partial update; verified
  /// semantics: provided fields overwrite, others keep their values —
  /// including the whole `versioning` object when present).
  Map<String, Object?> toPatchJson() => {
        'label': label,
        'type': type,
        'paused': paused,
        'rescanIntervalS': rescanIntervalS,
        'fsWatcherEnabled': fsWatcherEnabled,
        'versioning': versioning.toJson(),
        'order': order,
        'ignorePerms': ignorePerms,
        'maxConflicts': maxConflicts,
        'fsWatcherDelayS': fsWatcherDelayS,
        'minDiskFree': {'value': minDiskFreeValue, 'unit': minDiskFreeUnit},
        'devices': [for (final d in deviceIds) {'deviceID': d}],
      };
}

/// Subset of GET /rest/config/devices (M3 adds the CRUD-managed fields).
class DeviceConfig {
  const DeviceConfig({
    required this.deviceId,
    required this.name,
    required this.addresses,
    required this.paused,
    this.compression = 'metadata',
    this.introducer = false,
    this.autoAcceptFolders = false,
    this.maxSendKbps = 0,
    this.maxRecvKbps = 0,
    this.allowedNetworks = const [],
    this.untrusted = false,
  });

  final String deviceId;
  final String name;

  /// Typically ['dynamic']; user-editable address list.
  final List<String> addresses;
  final bool paused;
  final String compression;
  final bool introducer;
  final bool autoAcceptFolders;

  /// v1.17.0: per-device transfer caps in KiB/s. Live contract on v2.1.7
  /// (scripts/rest_verify_v1170_config.sh): flat ints at the device top
  /// level, default 0 = unlimited, PATCH round-trips exact (2048/1024 read
  /// back verbatim). 0 is the honest "no cap" sentinel — the engine has no
  /// separate "unset" state.
  final int maxSendKbps;
  final int maxRecvKbps;

  /// v1.19.0: CIDR networks the device may connect from (engine v2 field
  /// `allowedNetworks`; empty = no restriction). Live-verified on v2.1.7:
  /// flat string list at the device top level, PATCH round-trips exact.
  final List<String> allowedNetworks;

  /// v1.19.0: engine v2 `untrusted` flag — a device the user does not trust
  /// (its folder introductions/proposals demand explicit approval). Default
  /// false matches the engine default.
  final bool untrusted;

  /// v1.19.0 fix (device-reported F1 in FEATURE-GAP-ANALYSIS.md): the ONLY
  /// safe way to flip [paused] outside the full edit form. The pause paths
  /// used to rebuild a bare DeviceConfig, whose constructor defaults (caps
  /// 0/0, allowedNetworks [], untrusted false) rode the always-complete
  /// PATCH body and silently wiped whatever the user had configured. Every
  /// field is carried verbatim; only the overridden value changes.
  DeviceConfig copyWith({bool? paused}) {
    return DeviceConfig(
      deviceId: deviceId,
      name: name,
      addresses: addresses,
      paused: paused ?? this.paused,
      compression: compression,
      introducer: introducer,
      autoAcceptFolders: autoAcceptFolders,
      maxSendKbps: maxSendKbps,
      maxRecvKbps: maxRecvKbps,
      allowedNetworks: allowedNetworks,
      untrusted: untrusted,
    );
  }

  static DeviceConfig fromJson(Map<String, Object?> json) {
    final addresses = <String>[];
    final rawAddresses = json['addresses'];
    if (rawAddresses is List) {
      for (final a in rawAddresses) {
        if (a is String) addresses.add(a);
      }
    }
    final allowedNetworks = <String>[];
    final rawNetworks = json['allowedNetworks'];
    if (rawNetworks is List) {
      for (final n in rawNetworks) {
        if (n is String) allowedNetworks.add(n);
      }
    }
    return DeviceConfig(
      deviceId: json['deviceID'] as String? ?? '',
      name: json['name'] as String? ?? '',
      addresses: addresses,
      paused: json['paused'] == true,
      compression: json['compression'] as String? ?? 'metadata',
      introducer: json['introducer'] == true,
      autoAcceptFolders: json['autoAcceptFolders'] == true,
      maxSendKbps: json['maxSendKbps'] is num
          ? (json['maxSendKbps'] as num).toInt()
          : 0,
      maxRecvKbps: json['maxRecvKbps'] is num
          ? (json['maxRecvKbps'] as num).toInt()
          : 0,
      allowedNetworks: allowedNetworks,
      untrusted: json['untrusted'] == true,
    );
  }

  /// Body for POST /rest/config/devices (create; engine default-device base
  /// fills the rest — verified).
  Map<String, Object?> toCreateJson() => {
        'deviceID': deviceId,
        'name': name,
        'addresses': addresses,
        'compression': compression,
        'introducer': introducer,
        'autoAcceptFolders': autoAcceptFolders,
        'paused': paused,
        'maxSendKbps': maxSendKbps,
        'maxRecvKbps': maxRecvKbps,
        'allowedNetworks': allowedNetworks,
        'untrusted': untrusted,
      };

  /// Body for PATCH /rest/config/devices/{id} (partial; verified: provided
  /// fields overwrite, omitted fields keep their engine values — which is
  /// why every caller MUST carry the full current state; see [copyWith]).
  Map<String, Object?> toPatchJson() => {
        'name': name,
        'addresses': addresses,
        'compression': compression,
        'introducer': introducer,
        'autoAcceptFolders': autoAcceptFolders,
        'paused': paused,
        'maxSendKbps': maxSendKbps,
        'maxRecvKbps': maxRecvKbps,
        'allowedNetworks': allowedNetworks,
        'untrusted': untrusted,
      };
}

/// The engine's GUI access configuration (GET/PATCH /rest/config/gui,
/// v1.13.0). [passwordHash] is the engine's bcrypt HASH when credentials are
/// set — like the API key it must never be logged or displayed. GUI
/// authentication is active when both user and password are non-empty
/// (engine's IsAuthEnabled semantics, verified).
class GuiAccessConfig {
  const GuiAccessConfig({
    required this.user,
    required this.passwordHash,
  });

  final String user;

  /// bcrypt hash (or empty). NEVER a plaintext — the engine hashes on save.
  final String passwordHash;

  bool get authEnabled => user.isNotEmpty && passwordHash.isNotEmpty;

  static GuiAccessConfig fromJson(Map<String, Object?> json) {
    final user = json['user'];
    final password = json['password'];
    return GuiAccessConfig(
      user: user is String ? user : '',
      passwordHash: password is String ? password : '',
    );
  }
}

/// Typed view over GET /rest/config/options for the fields the app exposes
/// natively (v1.9.0). The FULL raw map is always preserved ([raw]) — the
/// engine owns the schema and unknown keys must survive read→edit→save
/// round-trips untouched. Numeric bandwidth fields are KB/s with 0 = unlimited
/// (engine convention); list fields arrive as JSON arrays of strings.
class OptionsConfig {
  OptionsConfig(Map<String, Object?> raw) : raw = Map.of(raw);

  /// The complete options object as returned by the engine (never mutated
  /// in place — copies are taken on write paths).
  final Map<String, Object?> raw;

  bool _bool(String key, {bool fallback = false}) => raw[key] == true;
  int _int(String key) => raw[key] is num ? (raw[key]! as num).toInt() : 0;

  List<String> _list(String key) => [
        for (final e in (raw[key] as List? ?? const []))
          if (e != null) e.toString(),
      ];

  String get listenAddressesRaw => _list('listenAddresses').join(', ');
  List<String> get listenAddresses => _list('listenAddresses');
  bool get globalAnnounceEnabled =>
      _bool('globalAnnounceEnabled', fallback: true);
  bool get localAnnounceEnabled => _bool('localAnnounceEnabled', fallback: true);
  bool get relaysEnabled => _bool('relaysEnabled', fallback: true);
  bool get natEnabled => _bool('natEnabled');
  bool get limitBandwidthInLan => _bool('limitBandwidthInLan');
  int get maxSendKbps => _int('maxSendKbps');
  int get maxRecvKbps => _int('maxRecvKbps');
  int get reconnectionIntervalS => _int('reconnectionIntervalS');

  /// Builds a PATCH body containing exactly the keys that differ from
  /// [base]. List-valued fields are compared as sets of strings so order
  /// noise does not fabricate writes.
  Map<String, Object?> patchAgainst(OptionsConfig base) {
    final patch = <String, Object?>{};
    void str(String key) {
      if (raw[key] != base.raw[key] && raw[key] != null) patch[key] = raw[key];
    }

    void boolean(String key) {
      if (raw[key] is bool && raw[key] != base.raw[key]) patch[key] = raw[key];
    }

    void integer(String key) {
      if (raw[key] is num && raw[key] != base.raw[key]) patch[key] = raw[key];
    }

    void list(String key) {
      if (_list(key).length != base._list(key).length ||
          !_list(key).every(base._list(key).contains)) {
        patch[key] = _list(key);
      }
    }

    str('globalAnnounceServers');
    list('listenAddresses');
    boolean('globalAnnounceEnabled');
    boolean('localAnnounceEnabled');
    boolean('relaysEnabled');
    boolean('natEnabled');
    boolean('limitBandwidthInLan');
    integer('maxSendKbps');
    integer('maxRecvKbps');
    integer('reconnectionIntervalS');
    return patch;
  }
}

/// One entry of GET /rest/cluster/pending/devices (verified shape on
/// v2.1.6: map[deviceID] -> {time, name, address}).
class PendingDevice {
  const PendingDevice({
    required this.deviceId,
    required this.time,
    this.name = '',
    this.address = '',
  });

  final String deviceId;
  final String time;
  final String name;
  final String address;

  static PendingDevice fromJson(String deviceId, Map<String, Object?> json) {
    return PendingDevice(
      deviceId: deviceId,
      time: json['time'] as String? ?? '',
      name: json['name'] as String? ?? '',
      address: json['address'] as String? ?? '',
    );
  }
}

/// One folder offer of GET /rest/cluster/pending/folders (verified shape:
/// map[folderID] -> {offeredBy: map[deviceID] -> {time, label,
/// receiveEncrypted, remoteEncrypted}}).
class PendingFolderOffer {
  const PendingFolderOffer({
    required this.folderId,
    required this.offeredByDeviceId,
    required this.time,
    this.label = '',
    this.receiveEncrypted = false,
  });

  final String folderId;
  final String offeredByDeviceId;
  final String time;
  final String label;
  final bool receiveEncrypted;

  /// Flattens the verified nested map into one entry per (folder, device).
  static List<PendingFolderOffer> listFromJson(Map<String, Object?> json) {
    final offers = <PendingFolderOffer>[];
    json.forEach((folderId, raw) {
      if (raw is! Map) return;
      final offeredBy = raw['offeredBy'];
      if (offeredBy is! Map) return;
      offeredBy.forEach((deviceId, rawOffer) {
        if (rawOffer is! Map) return;
        offers.add(PendingFolderOffer(
          folderId: folderId,
          offeredByDeviceId: deviceId.toString(),
          time: rawOffer['time'] as String? ?? '',
          label: rawOffer['label'] as String? ?? '',
          receiveEncrypted: rawOffer['receiveEncrypted'] == true,
        ));
      });
    });
    return offers;
  }
}

// ---------------------------------------------------------------------------
// M4 — files & sync operations. Shapes below were verified against the real
// pinned engine v2.1.6 (scripts/rest_verify_m4.sh + _m4b.sh + _m4c.sh; raw
// captures in test/fixtures/m4-*.json and logs/rest-verify-m4*.txt).
// ---------------------------------------------------------------------------

/// One entry of GET /rest/db/browse (verified keys: name, modTime, size,
/// type, and — when the response nests deeper levels — `children`).
///
/// `type` is the engine's FILE_INFO_TYPE_* enum string; the model exposes
/// [isDirectory] plus a conservative [isConflict] name check (the engine's
/// own definition is "basename contains .sync-conflict-", see
/// `folder_sendrecv.go:isConflict` in the pinned source).
class BrowseEntry {
  const BrowseEntry({
    required this.name,
    required this.modTime,
    required this.size,
    required this.type,
    this.children = const [],
  });

  final String name;
  final String modTime;
  final int size;
  final String type;
  final List<BrowseEntry> children;

  bool get isDirectory => type == 'FILE_INFO_TYPE_DIRECTORY';
  bool get isFile => type == 'FILE_INFO_TYPE_FILE';
  bool get isSymlink => type == 'FILE_INFO_TYPE_SYMLINK';

  /// Engine conflict names embed `.sync-conflict-` (verified live: a file
  /// created as `x.sync-conflict-20260101-000000-x.txt` lists as a normal
  /// FILE entry; the engine also auto-generates such copies on pull
  /// conflicts — captured in logs/m4b-b.log).
  bool get isConflict => name.contains('.sync-conflict-');

  static BrowseEntry fromJson(Map<String, Object?> json) {
    final children = <BrowseEntry>[];
    final rawChildren = json['children'];
    if (rawChildren is List) {
      for (final c in rawChildren) {
        if (c is Map) {
          children.add(BrowseEntry.fromJson(c.cast<String, Object?>()));
        }
      }
    }
    return BrowseEntry(
      name: json['name'] as String? ?? '',
      modTime: json['modTime'] as String? ?? '',
      size: _intOf(json['size']),
      type: json['type'] as String? ?? '',
      children: children,
    );
  }
}

/// One version view (global or local) of GET /rest/db/file — subset of the
/// engine's FileInfo JSON with the keys verified present on v2.1.6.
class FileVersionInfo {
  const FileVersionInfo({
    required this.name,
    required this.deleted,
    required this.ignored,
    required this.invalid,
    required this.size,
    required this.modified,
    required this.modifiedBy,
    required this.numBlocks,
    this.sequence = 0,
    this.mustRescan = false,
    this.noPermissions = false,
  });

  final String name;
  final bool deleted;
  final bool ignored;
  final bool invalid;
  final int size;
  final String modified;
  final String modifiedBy;
  final int numBlocks;
  final int sequence;
  final bool mustRescan;
  final bool noPermissions;

  bool get exists => !deleted && !ignored && !invalid;

  static FileVersionInfo fromJson(Map<String, Object?> json) {
    return FileVersionInfo(
      name: json['name'] as String? ?? '',
      deleted: json['deleted'] == true,
      ignored: json['ignored'] == true,
      invalid: json['invalid'] == true,
      size: _intOf(json['size']),
      modified: json['modified'] as String? ?? '',
      modifiedBy: json['modifiedBy'] as String? ?? '',
      numBlocks: _intOf(json['numBlocks']),
      sequence: _intOf(json['sequence']),
      mustRescan: json['mustRescan'] == true,
      noPermissions: json['noPermissions'] == true,
    );
  }
}

/// Response of GET /rest/db/file?folder=…&file=… (verified shape: map with
/// `global`, `local` FileInfo objects and an `availability` list of
/// `{id, fromTemporary}`).
class FileDetail {
  const FileDetail({required this.global, required this.local, required this.availability});

  final FileVersionInfo global;
  final FileVersionInfo local;

  /// Device IDs that can currently serve the file's missing blocks.
  final List<String> availability;

  static FileDetail fromJson(Map<String, Object?> json) {
    final global = json['global'];
    final local = json['local'];
    final availability = <String>[];
    final rawAvailability = json['availability'];
    if (rawAvailability is List) {
      for (final a in rawAvailability) {
        if (a is Map && a['id'] is String) {
          availability.add(a['id'] as String);
        }
      }
    }
    return FileDetail(
      global: global is Map
          ? FileVersionInfo.fromJson(global.cast<String, Object?>())
          : const FileVersionInfo(
              name: '', deleted: true, ignored: false, invalid: false,
              size: 0, modified: '', modifiedBy: '', numBlocks: 0,
            ),
      local: local is Map
          ? FileVersionInfo.fromJson(local.cast<String, Object?>())
          : const FileVersionInfo(
              name: '', deleted: true, ignored: false, invalid: false,
              size: 0, modified: '', modifiedBy: '', numBlocks: 0,
            ),
      availability: availability,
    );
  }
}

/// One per-file error entry of GET /rest/folder/errors. The engine's Go
/// struct is `FileError{Path string json:"path"; Err string json:"error"}`
/// (folder_sendrecv.go in the pinned source) — a live entry could NOT be
/// captured on the build host (three injection attempts recorded in
/// docs/REST-VERIFICATION.md); the parser is written defensively to that
/// contract and to the verified empty shape (`errors: null`).
class FileErrorEntry {
  const FileErrorEntry({required this.path, required this.error});

  final String path;
  final String error;

  static FileErrorEntry fromJson(Map<String, Object?> json) {
    return FileErrorEntry(
      path: json['path'] as String? ?? '',
      error: json['error'] as String? ?? '',
    );
  }
}

/// Response of GET /rest/folder/errors?folder=… (verified: `{folder, errors,
/// page, perpage}`; `errors` is **null** (not []) when the folder has none;
/// unknown folder → HTTP 404 plain text `no such folder`).
class FolderErrorsResult {
  const FolderErrorsResult({required this.folder, required this.errors});

  final String folder;
  final List<FileErrorEntry> errors;

  static FolderErrorsResult fromJson(Map<String, Object?> json) {
    final items = <FileErrorEntry>[];
    final raw = json['errors'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map) items.add(FileErrorEntry.fromJson(e.cast<String, Object?>()));
      }
    }
    return FolderErrorsResult(
      folder: json['folder'] as String? ?? '',
      errors: items,
    );
  }
}

/// Response of GET/POST /rest/db/ignores?folder=… (verified: `ignore` holds
/// the raw .stignore lines verbatim, `expanded` the engine-expanded pattern
/// set; BOTH are **null** when no ignore file exists; `error` is null and
/// carries the engine's pattern-error text when set).
class FolderIgnores {
  const FolderIgnores({
    required this.patterns,
    required this.expanded,
    this.engineError,
  });

  final List<String> patterns;
  final List<String> expanded;
  final String? engineError;

  static FolderIgnores fromJson(Map<String, Object?> json) {
    List<String> listOf(Object? raw) {
      final out = <String>[];
      if (raw is List) {
        for (final l in raw) {
          if (l is String) out.add(l);
        }
      }
      return out;
    }

    final err = json['error'];
    return FolderIgnores(
      patterns: listOf(json['ignore']),
      expanded: listOf(json['expanded']),
      engineError: err is String ? err : null,
    );
  }
}

/// Response of GET /rest/db/completion?device=…&folder=… (verified keys:
/// completion 0-100, globalBytes, globalItems, needBytes, needDeletes,
/// needItems, remoteState, sequence). `completion` is how much of the
/// folder THE GIVEN DEVICE has, from this engine's perspective.
class DeviceCompletion {
  const DeviceCompletion({
    required this.completion,
    required this.globalBytes,
    required this.needBytes,
    required this.needItems,
    this.remoteState = 'unknown',
  });

  final double completion;
  final int globalBytes;
  final int needBytes;
  final int needItems;
  final String remoteState;

  static DeviceCompletion fromJson(Map<String, Object?> json) {
    final rawCompletion = json['completion'];
    return DeviceCompletion(
      completion: rawCompletion is num ? rawCompletion.toDouble() : 0,
      globalBytes: _intOf(json['globalBytes']),
      needBytes: _intOf(json['needBytes']),
      needItems: _intOf(json['needItems']),
      remoteState: json['remoteState'] as String? ?? 'unknown',
    );
  }
}

/// One /rest/events entry. `data` is kept raw — event payloads vary by type;
/// the UI renders a short summary for the verified event kinds and falls
/// back to the type name alone.
class EngineEvent {
  const EngineEvent({
    required this.id,
    required this.type,
    required this.time,
    this.data,
  });

  final int id;
  final String type;
  final String time;
  final Object? data;

  static EngineEvent fromJson(Map<String, Object?> json) {
    final id = json['id'];
    return EngineEvent(
      id: id is num ? id.toInt() : 0,
      type: json['type'] as String? ?? 'unknown',
      time: json['time'] as String? ?? '',
      data: json['data'],
    );
  }
}

int _intOf(Object? value) => value is num ? value.toInt() : 0;
