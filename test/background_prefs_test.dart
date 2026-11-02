/// v1.11.0 (WS-A) feature tests: the BackgroundPrefsController contract —
/// native store mirroring, write-through setters, honest error surfacing
/// with snap-back re-read, and the SyncConditions fallback decoding.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/engine/background_prefs.dart';
import 'package:syncthing_flow/engine/engine_bridge.dart';

class _FakeBridge extends EngineBridge {
  _FakeBridge(this.initial);

  SyncConditions initial;
  int getCalls = 0;
  int setCalls = 0;
  int bootCalls = 0;
  int eventsCalls = 0;
  Object? nextError;

  SyncConditions? lastSetWifi;
  SyncConditions? lastSetCharging;

  @override
  Future<SyncConditions> getSyncConditions() async {
    getCalls++;
    if (nextError != null) {
      throw nextError!;
    }
    return initial;
  }

  @override
  Future<SyncConditions> setSyncConditions({bool? wifiOnly, bool? chargingOnly}) async {
    setCalls++;
    if (nextError != null) {
      throw nextError!;
    }
    lastSetWifi = wifiOnly == null ? null : initial;
    lastSetCharging = chargingOnly == null ? null : initial;
    initial = SyncConditions(
      wifiOnly: wifiOnly ?? initial.wifiOnly,
      chargingOnly: chargingOnly ?? initial.chargingOnly,
      suspended: initial.suspended,
      suspendReason: initial.suspendReason,
      resumeAfterBoot: initial.resumeAfterBoot,
      eventsEnabled: initial.eventsEnabled,
    );
    return initial;
  }

  @override
  Future<void> setResumeAfterBoot(bool enabled) async {
    bootCalls++;
    if (nextError != null) {
      throw nextError!;
    }
    initial = SyncConditions(
      wifiOnly: initial.wifiOnly,
      chargingOnly: initial.chargingOnly,
      suspended: initial.suspended,
      suspendReason: initial.suspendReason,
      resumeAfterBoot: enabled,
      eventsEnabled: initial.eventsEnabled,
    );
  }

  @override
  Future<void> setEventsEnabled(bool enabled) async {
    eventsCalls++;
    if (nextError != null) {
      throw nextError!;
    }
    initial = SyncConditions(
      wifiOnly: initial.wifiOnly,
      chargingOnly: initial.chargingOnly,
      suspended: initial.suspended,
      suspendReason: initial.suspendReason,
      resumeAfterBoot: initial.resumeAfterBoot,
      eventsEnabled: enabled,
    );
  }
}

SyncConditions _conditions({
  bool wifiOnly = false,
  bool chargingOnly = false,
  bool suspended = false,
  String suspendReason = 'none',
  bool resumeAfterBoot = true,
  bool eventsEnabled = true,
}) {
  return SyncConditions(
    wifiOnly: wifiOnly,
    chargingOnly: chargingOnly,
    suspended: suspended,
    suspendReason: suspendReason,
    resumeAfterBoot: resumeAfterBoot,
    eventsEnabled: eventsEnabled,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('load mirrors the native store and clears the error', () async {
    final bridge = _FakeBridge(
      _conditions(wifiOnly: true, suspendReason: 'no_wifi', suspended: true),
    );
    final controller = BackgroundPrefsController(bridge: bridge);
    addTearDown(controller.dispose);

    expect(controller.conditions, isNull);
    await controller.load();
    expect(controller.conditions, isNotNull);
    expect(controller.conditions!.wifiOnly, isTrue);
    expect(controller.conditions!.suspended, isTrue);
    expect(controller.conditions!.suspendReason, 'no_wifi');
    expect(controller.error, isNull);
    expect(bridge.getCalls, 1);
  });

  test('load failure surfaces the error verbatim', () async {
    final bridge = _FakeBridge(_conditions());
    bridge.nextError = StateError('bridge dead');
    final controller = BackgroundPrefsController(bridge: bridge);
    addTearDown(controller.dispose);

    await controller.load();
    expect(controller.conditions, isNull);
    expect(controller.error, contains('bridge dead'));
  });

  test('setWifiOnly writes through and adopts the returned native state', () async {
    final bridge = _FakeBridge(_conditions());
    final controller = BackgroundPrefsController(bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.setWifiOnly(true);
    expect(bridge.setCalls, 1);
    expect(controller.conditions!.wifiOnly, isTrue);
    expect(controller.conditions!.chargingOnly, isFalse);
    expect(controller.error, isNull);
  });

  test('setChargingOnly writes through', () async {
    final bridge = _FakeBridge(_conditions());
    final controller = BackgroundPrefsController(bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.setChargingOnly(true);
    expect(controller.conditions!.chargingOnly, isTrue);
    expect(controller.conditions!.wifiOnly, isFalse);
  });

  test('setResumeAfterBoot persists and updates the mirror', () async {
    final bridge = _FakeBridge(_conditions());
    final controller = BackgroundPrefsController(bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.setResumeAfterBoot(false);
    expect(bridge.bootCalls, 1);
    expect(controller.conditions!.resumeAfterBoot, isFalse);
  });

  test('setEventsEnabled persists and updates the mirror', () async {
    final bridge = _FakeBridge(_conditions());
    final controller = BackgroundPrefsController(bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();

    await controller.setEventsEnabled(false);
    expect(bridge.eventsCalls, 1);
    expect(controller.conditions!.eventsEnabled, isFalse);
  });

  test('a setter failure surfaces the error and re-reads the real state', () async {
    final bridge = _FakeBridge(_conditions(wifiOnly: false));
    final controller = BackgroundPrefsController(bridge: bridge);
    addTearDown(controller.dispose);
    await controller.load();

    bridge.nextError = StateError('store locked');
    await controller.setWifiOnly(true);
    expect(controller.error, contains('store locked'));
    // The re-read snap-back: the controller now shows the REAL stored state.
    expect(controller.conditions, isNotNull);
    expect(controller.conditions!.wifiOnly, isFalse);
    expect(bridge.getCalls, 2); // initial load + snap-back read
  });

  test('SyncConditions.fromMap falls back to documented defaults', () {
    final c = SyncConditions.fromMap(const {});
    expect(c.wifiOnly, isFalse);
    expect(c.chargingOnly, isFalse);
    expect(c.suspended, isFalse);
    expect(c.suspendReason, 'none');
    expect(c.resumeAfterBoot, isTrue);
    expect(c.eventsEnabled, isTrue);
  });

  test('SyncConditions.fromMap decodes a full native map', () {
    final c = SyncConditions.fromMap(const {
      'wifiOnly': true,
      'chargingOnly': true,
      'suspended': true,
      'suspendReason': 'no_wifi_or_charger',
      'resumeAfterBoot': false,
      'eventsEnabled': false,
    });
    expect(c.wifiOnly, isTrue);
    expect(c.chargingOnly, isTrue);
    expect(c.suspended, isTrue);
    expect(c.suspendReason, 'no_wifi_or_charger');
    expect(c.resumeAfterBoot, isFalse);
    expect(c.eventsEnabled, isFalse);
  });
}
