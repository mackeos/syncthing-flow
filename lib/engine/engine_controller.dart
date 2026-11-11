/// Application-side controller binding the native bridge, the REST client,
/// and the UI. Owns no fake state: every displayed value is either a bridge
/// event or a verified REST response.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'engine_bridge.dart';
import 'engine_state.dart';
import 'rest_client.dart';

enum RestAuthState { notChecked, unauthenticated, authenticated, failed }

class EngineController extends ChangeNotifier {
  EngineController({EngineBridge? bridge, SyncthingRestClientFactory? clientFactory})
      : bridge = bridge ?? EngineBridge(),
        _clientFactory = clientFactory ?? _defaultClientFactory;

  static SyncthingRestClient _defaultClientFactory({
    required String guiAddress,
    required String apiKey,
    required String? pinnedCertSha256,
  }) {
    return SyncthingRestClient(
      guiAddress: guiAddress,
      apiKey: apiKey,
      pinnedCertSha256: pinnedCertSha256,
    );
  }

  final EngineBridge bridge;
  final SyncthingRestClientFactory _clientFactory;

  BootstrapInfo? bootstrapInfo;
  EngineSnapshot engineState = const EngineSnapshot(status: EngineStatus.unknown);
  List<String> logs = <String>[];
  String? bootstrapError;
  String? actionError;

  /// M2 first-run onboarding: when no engine configuration exists yet, the
  /// identity/config generation happens ONLY after an explicit user action
  /// (never silently) — the onboarding panel calls [completeOnboarding].
  bool onboardingRequired = false;

  SyncthingRestClient? _restClient;
  GuiConfigInfo? _guiConfig;
  String? _certPin;

  EngineVersionInfo? version;
  String? localDeviceId;
  RestAuthState restAuthState = RestAuthState.notChecked;
  String? restFailureDetail;

  StreamSubscription<EngineSnapshot>? _stateSub;
  StreamSubscription<String>? _logSub;
  bool _restRefreshInFlight = false;
  bool _disposed = false;

  GuiConfigInfo? get guiConfig => _guiConfig;

  /// The shared pinned REST client (dashboard reuse). Null until config
  /// credentials were read; the pin lifecycle stays owned here.
  SyncthingRestClient? get restClient => _restClient;

  /// Idempotent startup: subscribes to state/log streams and reads REST
  /// credentials when a configuration already exists. On a first run (no
  /// config) it deliberately does NOT generate anything: the engine identity
  /// is created only by [completeOnboarding] after an explicit user action
  /// (M2 onboarding; never silently create/overwrite config).
  Future<void> bootstrap() async {
    try {
      final info = await bridge.bootstrap();
      bootstrapInfo = info;
      // Subscribe before any engine interaction so the log console is live
      // even when later steps fail.
      await _subscribe();
      if (!info.configExists) {
        onboardingRequired = true;
        bootstrapError = null;
        _notify();
        return;
      }
      _guiConfig = await bridge.getConfigInfo();
      _certPin = await bridge.getCertFingerprint();
      _rebuildRestClient();
      bootstrapError = null;
      // v1.19.0 fix (device-reported): an engine ALREADY RUNNING at
      // bootstrap must drive the same REST handshake a stream transition
      // does — otherwise restAuthState stays notChecked and the
      // dashboard/config controllers never load, showing a running engine
      // as stopped with empty Devices/Folders. Runs here (not inside
      // _subscribe) so the REST client already exists.
      if (engineState.status == EngineStatus.active) {
        await refreshRestInfo();
      }
    } catch (e) {
      bootstrapError = e.toString();
    }
    _notify();
  }

  /// Completes the first-run onboarding: generates the engine configuration
  /// (the ONLY path that runs `generate`, and only because config is still
  /// absent — never overwrites, decision D1), reads REST credentials,
  /// and asks the Android 13+ notification permission now that the user has
  /// seen the onboarding explanation.
  ///
  /// Returns true when the configuration is ready. A generate failure keeps
  /// the onboarding state and surfaces the real error.
  Future<bool> completeOnboarding() async {
    try {
      final ready = await bridge.ensureConfig();
      if (!ready) {
        bootstrapError =
            'Engine configuration could not be created (generate failed).';
        _notify();
        return false;
      }
      _guiConfig = await bridge.getConfigInfo();
      _certPin = await bridge.getCertFingerprint();
      _rebuildRestClient();
      onboardingRequired = false;
      bootstrapError = null;
      // v1.11.3: the cold-start bootstrap snapshot recorded "no config" —
      // refresh it so gates derived from it (Backup & Restore export) show
      // the new state immediately instead of staying disabled until the
      // next resume or tab flip.
      try {
        bootstrapInfo = await bridge.bootstrap();
      } on Object catch (_) {
        // The probe is advisory; keep the previous snapshot rather than
        // failing onboarding that already succeeded.
      }
    } catch (e) {
      bootstrapError = e.toString();
      _notify();
      return false;
    }
    // Best-effort: the engine runs without the notification permission (only
    // the notification itself is hidden), so a failure here never blocks
    // onboarding. The real result is readable via getNotificationPermissionState().
    try {
      await bridge.requestNotificationPermission();
    } catch (_) {
      // Intentionally swallowed; state stays queryable and is shown in settings.
    }
    _notify();
    return true;
  }

  /// Re-reads the engine HTTPS certificate fingerprint and rebuilds the REST
  /// client when it changed.
  ///
  /// First-run race (observed on device, build 1.0.1+3): the certificate does
  /// not exist until the engine writes it during its first start (engine log:
  /// "Creating new HTTPS certificate"), so a client built during bootstrap has
  /// no pin. The trust model is fail-closed — a client with no pin rejects
  /// every certificate (decision D7) — which surfaced as a permanent
  /// "TLS handshake failed" until the app was restarted. Refreshing the pin
  /// before every REST read heals that first-run client and also self-heals
  /// if the engine ever regenerates its certificate.
  Future<void> _ensureFreshPin() async {
    final fetched = await bridge.getCertFingerprint();
    if (fetched == _certPin) return;
    _certPin = fetched;
    _rebuildRestClient();
  }

  /// v1.11.3 stale-state heal: [bootstrapInfo] is a cold-start snapshot, but
  /// the configuration appears later (onboarding generate, first engine
  /// start) — regression on v1.11.2+21: the Backup & Restore export button
  /// stayed disabled with "nothing to export" for the whole session because
  /// the gate read that stale snapshot. Re-probes the bootstrap files and
  /// notifies only on a real change; when the config now exists but the REST
  /// client was never built (first-run path), the bootstrap tail runs here
  /// so the app honestly leaves the onboarding state.
  ///
  /// Advisory by contract: on a probe failure the previous snapshot is kept
  /// verbatim (never fabricate state), and the caller decides when to probe
  /// (resume, tab flip, engine STARTING/ACTIVE transition).
  Future<void> refreshBootstrapInfo() async {
    final previous = bootstrapInfo;
    try {
      final info = await bridge.bootstrap();
      bootstrapInfo = info;
      var changed = previous?.configExists != info.configExists;
      if (info.configExists && _restClient == null) {
        _guiConfig = await bridge.getConfigInfo();
        _certPin = await bridge.getCertFingerprint();
        _rebuildRestClient();
        onboardingRequired = false;
        bootstrapError = null;
        changed = true;
        // v1.19.0: same already-running handshake as bootstrap() — the
        // config can appear while the engine is already serving (import,
        // boot resume), and the stream will not replay a transition.
        if (engineState.status == EngineStatus.active) {
          await refreshRestInfo();
        }
      }
      if (changed) _notify();
    } on Object catch (_) {
      // Keep the previous snapshot; the probe is best-effort.
    }
  }

  void _rebuildRestClient() {
    final gui = _guiConfig;
    if (gui == null) return;
    _restClient?.close();
    _restClient = _clientFactory(
      guiAddress: gui.guiAddress,
      apiKey: gui.apiKey,
      pinnedCertSha256: _certPin,
    );
    restAuthState = RestAuthState.notChecked;
  }

  Future<void> _subscribe() async {
    await _stateSub?.cancel();
    await _logSub?.cancel();
    _stateSub = bridge.stateStream.listen(
      _onEngineState,
      onError: (Object e) {
        actionError = 'state stream error: $e';
        _notify();
      },
    );
    _logSub = bridge.logStream.listen(
      (line) {
        logs = [...logs, line];
        if (logs.length > 400) logs = logs.sublist(logs.length - 400);
        _notify();
      },
      onError: (Object e) {
        actionError = 'log stream error: $e';
        _notify();
      },
    );
    engineState = await bridge.getEngineState();
    // Note: the already-running handshake lives at the end of bootstrap()
    // and refreshBootstrapInfo(), AFTER the REST client exists — not here.
  }

  void _onEngineState(EngineSnapshot snapshot) {
    engineState = snapshot;
    actionError = null;
    if (snapshot.status == EngineStatus.active) {
      // Real data only: fetch version + device ID now that REST is up. On the
      // first run this is also the moment the HTTPS certificate exists, so
      // refreshRestInfo() refreshes the pin before its first request.
      unawaited(refreshRestInfo());
    }
    if (snapshot.status == EngineStatus.disabled || snapshot.status == EngineStatus.error) {
      restAuthState = RestAuthState.notChecked;
    }
    _notify();
  }

  /// Reads version + local device ID over the authenticated REST API.
  ///
  /// The certificate pin is re-read before the first request so a client built
  /// before the engine ever wrote its certificate (first launch) recovers here
  /// instead of failing TLS for the whole session. Concurrent invocations
  /// collapse into one.
  Future<void> refreshRestInfo() async {
    if (_restRefreshInFlight) return;
    _restRefreshInFlight = true;
    try {
      if (_restClient == null) return;
      try {
        await _ensureFreshPin();
      } on Object catch (_) {
        // Pin refresh is an optimization; if the platform read fails we still
        // attempt the request with the current client and surface its real
        // failure below (never a fake success).
      }
      final client = _restClient;
      if (client == null) return;
      try {
        await client.health();
        version = await client.version();
        localDeviceId = await client.localDeviceId();
        restAuthState = RestAuthState.authenticated;
        restFailureDetail = null;
      } on RestFailure catch (e) {
        if (e is RestAuthFailure) {
          restAuthState = RestAuthState.unauthenticated;
        } else {
          restAuthState = RestAuthState.failed;
        }
        restFailureDetail = e.toString();
      } catch (e) {
        restAuthState = RestAuthState.failed;
        restFailureDetail = e.toString();
      }
    } finally {
      _restRefreshInFlight = false;
    }
    _notify();
  }

  Future<void> start() async {
    try {
      await bridge.startEngine();
    } catch (e) {
      actionError = 'start failed: $e';
    }
    _notify();
  }

  Future<void> stop() async {
    try {
      await bridge.stopEngine();
    } catch (e) {
      actionError = 'stop failed: $e';
    }
    _notify();
  }

  Future<void> restart() async {
    try {
      await bridge.restartEngine();
    } catch (e) {
      actionError = 'restart failed: $e';
    }
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  /// Test hook: resolves once any in-flight REST refresh has completed.
  @visibleForTesting
  Future<void> refreshesSettled() async {
    while (_restRefreshInFlight) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_stateSub?.cancel());
    unawaited(_logSub?.cancel());
    _restClient?.close();
    super.dispose();
  }
}

typedef SyncthingRestClientFactory = SyncthingRestClient Function({
  required String guiAddress,
  required String apiKey,
  required String? pinnedCertSha256,
});
