/// App lock (v1.18.0): the device-credential gate.
///
/// Design rulings (2026-10-30):
///  * The gate is the DEVICE's own screen lock — a biometric prompt with
///    the device PIN/pattern as the fallback (`local_auth`,
///    `biometricOnly: false`). The app never stores a custom secret:
///    nothing to leak, nothing to maintain, and the gate is exactly as
///    strong as the lock hygiene the user already has.
///  * A device without any screen lock cannot enable the toggle — the
///    Settings row says so instead of faking security. Enabling also runs
///    one live credential check, so the toggle only sticks when the
///    prompt actually succeeded.
///  * The lock gates the app SURFACE only. The engine is a child process
///    with its own lifecycle: it keeps syncing while the UI is locked.
///  * Auto-lock is immediate on background — no grace period in v1.
///  * Cold start with the lock enabled starts locked, covering every
///    route (launcher shortcuts, share-target cold starts included).
library;

import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

import '../ui/theme.dart' show AppearanceStore;

/// The authentication seam. Injectable so tests never touch the platform
/// channel — the same pattern as [EngineController.clientFactory].
abstract class AppLockAuthenticator {
  /// Whether the device can perform a credential check at all (a screen
  /// lock with biometric or credential fallback enrolled).
  Future<bool> canAuthenticate();

  /// Runs one credential check. Returns true only on success.
  Future<bool> authenticate(String localizedReason);
}

/// Production authenticator over the local_auth plugin.
class LocalAuthenticator implements AppLockAuthenticator {
  final LocalAuthentication _plugin = LocalAuthentication();

  @override
  Future<bool> canAuthenticate() async {
    try {
      // isDeviceSupported covers the device PIN/pattern, not just
      // biometrics — exactly the gate semantics we promise
      // (biometricOnly: false below).
      return await _plugin.isDeviceSupported();
    } catch (_) {
      // MissingPluginException in tests / unsupported platforms: honest no.
      return false;
    }
  }

  @override
  Future<bool> authenticate(String localizedReason) async {
    try {
      return await _plugin.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          // The device PIN/pattern is a legitimate fallback — the gate is
          // "the device's screen lock", not "biometrics or nothing".
          biometricOnly: false,
          // Survive the app being backgrounded mid-prompt (Android
          // recreates the activity above us).
          stickyAuth: true,
        ),
      );
    } catch (_) {
      // No enrolled credential, prompt cancelled by the system, plugin
      // missing: a locked gate stays locked.
      return false;
    }
  }
}

/// The lock controller: the persisted toggle plus the locked state
/// machine. Storage rides the same key-value seam as appearance/sync
/// prefs (`shared_preferences` in the app, in-memory fake in tests).
class AppLockController extends ChangeNotifier {
  AppLockController({
    required AppearanceStore store,
    AppLockAuthenticator? authenticator,
  })  : _store = store,
        _authenticator = authenticator ?? LocalAuthenticator() {
    // null (never set) and 0 both mean OFF — the lock must never appear
    // for a user who never asked for it.
    _enabled = store.readInt(kStoreKey) == 1;
    // Cold start: an enabled lock starts locked. The engine bootstraps
    // underneath regardless — only the surface is gated.
    _locked = _enabled;
  }

  /// Store key. Namespaced `security.*` (the appearance/sync namespaces
  /// carry UI prefs; this one guards the surface itself).
  static const String kStoreKey = 'security.appLock';

  final AppearanceStore _store;
  final AppLockAuthenticator _authenticator;

  bool _enabled = false;
  bool _locked = false;

  bool get enabled => _enabled;
  bool get locked => _locked;
  AppLockAuthenticator get authenticator => _authenticator;

  Future<void> setEnabled(bool value) async {
    if (value == _enabled) return;
    _enabled = value;
    await _store.writeInt(kStoreKey, value ? 1 : 0);
    if (!value) {
      // Turning the lock OFF releases an existing lock immediately — the
      // user just proved presence in Settings.
      _locked = false;
    }
    notifyListeners();
  }

  /// Auto-lock on background. Idempotent; no-op when disabled.
  void lockIfNeeded() {
    if (!_enabled || _locked) return;
    _locked = true;
    notifyListeners();
  }

  /// One credential check. Returns true when the gate opened (also true
  /// immediately when the lock is disabled). A failed check leaves the
  /// gate locked.
  Future<bool> unlock({String localizedReason = ''}) async {
    if (!_enabled) return true;
    final ok = await _authenticator.authenticate(localizedReason);
    if (ok) {
      _locked = false;
      notifyListeners();
    }
    return ok;
  }
}
