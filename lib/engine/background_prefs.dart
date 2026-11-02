/// v1.11.0 (WS-A): UI-side controller for the "Always-on" background
/// behavior — run conditions (Wi-Fi only / charging only), the explicit
/// resume-after-boot switch, and event notifications.
///
/// The NATIVE store is the single source of truth (the boot receiver, the
/// foreground service and the enforcement loop all read it with no Dart
/// isolate alive); this controller only mirrors the state into the settings
/// UI and pushes user changes over the bridge. Every setter writes through
/// immediately — there is no local "dirty" copy that could diverge from what
/// the background enforcement actually applies.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';

import 'engine_bridge.dart';

class BackgroundPrefsController extends ChangeNotifier {
  BackgroundPrefsController({required this.bridge});

  final EngineBridge bridge;

  /// Null until the first successful read; the card shows a reading state.
  SyncConditions? conditions;

  /// Real read/write failure of the LAST operation, surfaced verbatim.
  String? error;

  bool _busy = false;
  bool _disposed = false;

  bool get busy => _busy;

  Future<void> load() async {
    try {
      conditions = await bridge.getSyncConditions();
      error = null;
    } catch (e) {
      error = e.toString();
    }
    _notify();
  }

  Future<void> setWifiOnly(bool value) => _setConditions(wifiOnly: value);

  Future<void> setChargingOnly(bool value) =>
      _setConditions(chargingOnly: value);

  Future<void> setResumeAfterBoot(bool value) async {
    _busy = true;
    _notify();
    try {
      await bridge.setResumeAfterBoot(value);
      conditions = conditions == null
          ? null
          : SyncConditions(
              wifiOnly: conditions!.wifiOnly,
              chargingOnly: conditions!.chargingOnly,
              suspended: conditions!.suspended,
              suspendReason: conditions!.suspendReason,
              resumeAfterBoot: value,
              eventsEnabled: conditions!.eventsEnabled,
            );
      error = null;
    } catch (e) {
      error = e.toString();
      // Re-read so the switch snaps back to the actually-stored state.
      unawaited(load());
    }
    _busy = false;
    _notify();
  }

  Future<void> setEventsEnabled(bool value) async {
    _busy = true;
    _notify();
    try {
      await bridge.setEventsEnabled(value);
      conditions = conditions == null
          ? null
          : SyncConditions(
              wifiOnly: conditions!.wifiOnly,
              chargingOnly: conditions!.chargingOnly,
              suspended: conditions!.suspended,
              suspendReason: conditions!.suspendReason,
              resumeAfterBoot: conditions!.resumeAfterBoot,
              eventsEnabled: value,
            );
      error = null;
    } catch (e) {
      error = e.toString();
      unawaited(load());
    }
    _busy = false;
    _notify();
  }

  /// Opens the OEM autostart / background-restrictions screen. Returns what
  /// was OBSERVED (opened / fallback to app details / nothing), so the UI
  /// can surface a truthful error when nothing could be opened.
  Future<SystemActionOutcome> openOemAutostartSettings() {
    return bridge.openOemAutostartSettings();
  }

  Future<void> _setConditions({bool? wifiOnly, bool? chargingOnly}) async {
    _busy = true;
    _notify();
    try {
      conditions = await bridge.setSyncConditions(
        wifiOnly: wifiOnly,
        chargingOnly: chargingOnly,
      );
      error = null;
    } catch (e) {
      error = e.toString();
      unawaited(load());
    }
    _busy = false;
    _notify();
  }

  void _notify() {
    if (_disposed) return;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
