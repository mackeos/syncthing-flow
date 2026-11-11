/// v1.19.0 widget tests — the app-lock gate overlay (device-reported
/// regression):
///
/// Backgrounding with the lock enabled used to REPLACE the navigator with
/// the lock screen; the whole shell (and every controller under it) was
/// disposed, and unlocking rebuilt everything from scratch — the rebuilt
/// bootstrap then showed a running engine as stopped with empty
/// Devices/Folders. The gate now stacks the lock screen OVER the navigator
/// (never unmounting it), so the shell and its state survive every
/// lock/unlock cycle with identical element identity.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:syncthing_flow/main.dart';
import 'package:syncthing_flow/security/app_lock.dart';
import 'package:syncthing_flow/storage/sync_prefs.dart';
import 'package:syncthing_flow/i18n/flow_localizations.dart' show LanguageController;
import 'package:syncthing_flow/ui/home_shell.dart';
import 'package:syncthing_flow/ui/theme.dart';

class _MemoryStore implements AppearanceStore {
  final Map<String, Object?> values = {};

  @override
  int? readInt(String key) => values[key] as int?;

  @override
  String? readString(String key) => values[key] as String?;

  @override
  Future<void> writeInt(String key, int value) async => values[key] = value;

  @override
  Future<void> writeString(String key, String value) async =>
      values[key] = value;
}

class _FakeAuthenticator implements AppLockAuthenticator {
  const _FakeAuthenticator();

  @override
  Future<bool> canAuthenticate() async => true;

  @override
  Future<bool> authenticate(String localizedReason) async => true;
}

void main() {
  testWidgets('the lock gate OVERLAYS the shell: backgrounding with the '
      'lock on keeps the navigator mounted, and unlocking must NOT rebuild '
      'it (the engine-forgotten regression)', (tester) async {
    final store = _MemoryStore();
    final lock = AppLockController(
      store: store,
      authenticator: const _FakeAuthenticator(),
    );
    addTearDown(lock.dispose);
    // The toggle is ON: cold start starts locked (documented gate design).
    await lock.setEnabled(true);

    final appearance = AppearanceController(_MemoryStore());
    addTearDown(appearance.dispose);
    final syncPrefs = SyncPrefsController(_MemoryStore());
    addTearDown(syncPrefs.dispose);
    final language = LanguageController(_MemoryStore());
    addTearDown(language.dispose);

    await tester.pumpWidget(SyncthingFlowApp(
      appearance: appearance,
      syncPrefs: syncPrefs,
      language: language,
      appLock: lock,
    ));
    // Bounded pumps (the Status tab keeps an uptime ticker mounted — no
    // pumpAndSettle): let the shell, the gate and the async bootstrap
    // failures (real channels absent in tests, honestly degraded) settle.
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    final shellBefore = tester.element(find.byType(HomeShell));

    // Background: auto-lock is immediate (hidden precedes paused on mobile).
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Locked'), findsOneWidget,
        reason: 'the gate covers the app while locked');
    expect(find.byType(HomeShell), findsOneWidget,
        reason: 'v1.19.0 fix: the navigator stays MOUNTED under the '
            'overlay — the old swap disposed the whole shell here');
    final shellWhileLocked = tester.element(find.byType(HomeShell));
    expect(identical(shellBefore, shellWhileLocked), isTrue,
        reason: 'same element = same shell state, same controllers');

    // Foreground + unlock: the gate opens WITHOUT a rebuild underneath.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('Unlock'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Locked'), findsNothing,
        reason: 'the fake authenticator succeeds, so the gate opens');
    expect(find.byType(HomeShell), findsOneWidget);
    final shellAfterUnlock = tester.element(find.byType(HomeShell));
    expect(identical(shellBefore, shellAfterUnlock), isTrue,
        reason: 'the unlock path must NOT remount the shell — the remount '
            'is what re-bootstrapped the engine as "stopped" on device');

    // A second lock cycle keeps the invariant.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(HomeShell), findsOneWidget);
    expect(identical(shellBefore, tester.element(find.byType(HomeShell))),
        isTrue);
  });

  testWidgets('the lock gate blocks interaction with the shell while '
      'locked (barrier, not just paint)', (tester) async {
    final store = _MemoryStore();
    // True cold start: the toggle is persisted BEFORE the controller is
    // constructed — an enabled lock starts locked (documented gate design).
    store.values[AppLockController.kStoreKey] = 1;
    final lock = AppLockController(
      store: store,
      authenticator: const _FakeAuthenticator(),
    );
    addTearDown(lock.dispose);

    final appearance = AppearanceController(_MemoryStore());
    addTearDown(appearance.dispose);
    final syncPrefs = SyncPrefsController(_MemoryStore());
    addTearDown(syncPrefs.dispose);
    final language = LanguageController(_MemoryStore());
    addTearDown(language.dispose);

    await tester.pumpWidget(SyncthingFlowApp(
      appearance: appearance,
      syncPrefs: syncPrefs,
      language: language,
      appLock: lock,
    ));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));

    // Cold start with the toggle on starts locked: the lock screen covers
    // the shell.
    expect(find.text('Locked'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget,
        reason: 'the shell stays mounted UNDER the overlay');

    // A tap aimed at the Settings destination is absorbed by the gate's
    // barrier: the selected tab must not change while locked.
    final before =
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    await tester.tap(find.text('Settings'), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
    final after =
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex;
    expect(before, 0);
    expect(after, 0,
        reason: 'the barrier absorbs pointers — the shell is unreachable '
            'while locked');

    // Unlock: the barrier leaves with the gate and the tab switch works.
    await tester.tap(find.text('Unlock'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Locked'), findsNothing);
    await tester.tap(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
      reason: 'after unlock the shell is interactive again',
    );
  });
}
