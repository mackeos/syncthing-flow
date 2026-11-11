/// Syncthing Flow — Milestone 6.
///
/// An independent, open-source Android client for the Syncthing engine.
/// This project is not affiliated with or endorsed by the Syncthing project;
/// it embeds the unmodified Syncthing engine (MPL-2.0) as a child process.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_version.dart';
import 'engine/dashboard_controller.dart';
import 'engine/engine_controller.dart';
import 'engine/files_controller.dart';
import 'engine/sync_config_controller.dart';
import 'i18n/flow_localizations.dart';
import 'i18n/language_map.dart';
import 'l10n/app_localizations.dart';
import 'security/app_lock.dart';
import 'storage/share_inbound.dart';
import 'storage/storage_bridge.dart';
import 'storage/sync_prefs.dart';
import 'ui/app_icon.dart';
import 'ui/brand_mark.dart';
import 'ui/launcher_icon.dart';
import 'ui/home_shell.dart';
import 'ui/folders_screen.dart';
import 'ui/licenses_screen.dart'
    show
        kEngineGoToolchain,
        kFlutterLicenseAsset,
        kGoLicenseAsset,
        kSyncthingLicenseAsset;
import 'ui/share_inbound_screen.dart';
import 'ui/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Edge-to-edge (v1.7.0): the app surface extends behind
  // BOTH system bars. The Android system navigation bar (back / home /
  // recent) is drawn TRANSPARENT over the app background — this is the only
  // approach that keeps working on Android 15+, where per-app navbar colors
  // were removed (targetSdk 35 enforces edge-to-edge and the deprecated
  // navigationBarColor setter is ignored). The matching icon brightness is
  // applied in [_systemOverlayStyle] whenever the theme changes.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // v1.16.0 (A4): the core component licenses are ALSO registered into the
  // stock license page (opened from Licenses ▸ Libraries) so that page is
  // complete on its own — the featured cards on the new licenses screen
  // remain the primary surface. Asset loading needs the binding; it is
  // initialized one line above.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(
      ['Syncthing engine v$kPinnedEngineVersion (MPL-2.0)'],
      await rootBundle.loadString(kSyncthingLicenseAsset),
    );
    yield LicenseEntryWithLineBreaks(
      ['Flutter framework (BSD-3-Clause)'],
      await rootBundle.loadString(kFlutterLicenseAsset),
    );
    yield LicenseEntryWithLineBreaks(
      ['Go runtime $kEngineGoToolchain (BSD-3-Clause)'],
      await rootBundle.loadString(kGoLicenseAsset),
    );
  });
  final prefs = await SharedPreferences.getInstance();
  final appearance = AppearanceController(_PrefsStore(prefs));
  final syncPrefs = SyncPrefsController(_PrefsStore(prefs));
  final language = LanguageController(_PrefsStore(prefs));
  final languageMaps = LanguageMapStore(_PrefsStore(prefs));
  // v1.18.0: the app lock gate (device-credential). Starts locked when the
  // toggle is on — covering launcher shortcuts and cold share starts too.
  final appLock = AppLockController(store: _PrefsStore(prefs));
  // Converge the launcher finish with the stored preference (D24). The
  // engine attaches the channel handler before Dart main runs, so this is
  // safe; in environments without the platform (tests) it degrades to dark.
  unawaited(LauncherIconBridge.apply(appearance.launcherIcon));
  runApp(SyncthingFlowApp(
    appearance: appearance,
    syncPrefs: syncPrefs,
    language: language,
    languageMaps: languageMaps,
    appLock: appLock,
  ));
}

/// shared_preferences-backed appearance store (decision D23).
class _PrefsStore implements AppearanceStore {
  _PrefsStore(this._prefs);

  final SharedPreferences _prefs;

  @override
  int? readInt(String key) => _prefs.getInt(key);

  @override
  String? readString(String key) => _prefs.getString(key);

  @override
  Future<void> writeInt(String key, int value) => _prefs.setInt(key, value);

  @override
  Future<void> writeString(String key, String value) => _prefs.setString(key, value);
}

/// System-bar chrome for one brightness. Fully transparent status bar AND
/// system navigation bar so the flush one-color screen shows through both;
/// Android 15+ future-proof (no deprecated color fields used).
SystemUiOverlayStyle _systemOverlayStyle(Brightness brightness) {
  final iconBrightness =
      brightness == Brightness.dark ? Brightness.light : Brightness.dark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: iconBrightness,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
    // API 29+: do not let the system paint a contrast scrim over the
    // transparent navbar — the palette background is the contrast.
    systemNavigationBarContrastEnforced: false,
    systemNavigationBarIconBrightness: iconBrightness,
  );
}

class SyncthingFlowApp extends StatelessWidget {
  const SyncthingFlowApp({
    super.key,
    required this.appearance,
    required this.syncPrefs,
    required this.language,
    this.languageMaps,
    this.appLock,
  });

  final AppearanceController appearance;
  final SyncPrefsController syncPrefs;
  final LanguageController language;

  /// v1.10.0 (WS4): installed custom language maps; null in tests.
  final LanguageMapStore? languageMaps;

  /// v1.18.0: the app lock controller; null in tests (no gate renders).
  final AppLockController? appLock;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([appearance, language]),
      builder: (context, _) {
        return MaterialApp(
          title: kAppName,
          theme: buildTheme(appearance.lightPalette),
          darkTheme: buildTheme(appearance.darkPalette),
          themeMode: appearance.materialThemeMode,
          // v1.10.0 (WS2/WS4): map-aware content + global Material
          // delegates; null locale = follow the device, a pick pins the
          // language. Installed map languages extend the resolution set.
          locale: language.effectiveLocale,
          supportedLocales: FlowLocalizations.localesFor(languageMaps),
          localizationsDelegates: FlowLocalizations.delegatesFor(languageMaps),
          builder: (context, child) {
            // v1.10.0 (WS3): an explicit layout-direction pick wraps the
            // whole shell in a fixed Directionality (user-facing toggle in
            // Appearance); system keeps the locale-derived direction.
            final forced = appearance.layoutDirection.materialDirection;
            Widget content = child ?? const SizedBox.shrink();
            if (forced != null) {
              content = Directionality(textDirection: forced, child: content);
            }
            // v1.18.0: the app lock gate renders ABOVE the navigator — it
            // covers every route (share-target import included) while the
            // shell, its navigation state, and the engine stay alive
            // underneath.
            final lock = appLock;
            if (lock != null) {
              content = AppLockGate(controller: lock, child: content);
            }
            // AnnotatedRegion re-applies the transparent system bars with
            // the right icon brightness every time the effective theme
            // brightness changes (palette switch, dark-mode flip).
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: _systemOverlayStyle(Theme.of(context).brightness),
              child: content,
            );
          },
          home: _Home(
              appearance: appearance,
              syncPrefs: syncPrefs,
              language: language,
              languageMaps: languageMaps,
              appLock: appLock),
        );
      },
    );
  }
}

class _Home extends StatefulWidget {
  const _Home({
    required this.appearance,
    required this.syncPrefs,
    required this.language,
    this.languageMaps,
    this.appLock,
  });

  final AppearanceController appearance;
  final SyncPrefsController syncPrefs;
  final LanguageController language;
  final LanguageMapStore? languageMaps;

  /// v1.18.0: the app lock controller; null in tests (no auto-lock hook).
  final AppLockController? appLock;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> with WidgetsBindingObserver {
  final EngineController _controller = EngineController();

  /// v1.15.0: launcher shortcuts (Add folder) command the shell's tab.
  final GlobalKey<HomeShellState> _shellKey = GlobalKey<HomeShellState>();
  late final DashboardController _dashboard =
      DashboardController(engine: _controller);
  late final SyncConfigController _config =
      SyncConfigController(engine: _controller);
  late final FilesController _files = FilesController(
    engine: _controller,
    config: _config,
    dashboard: _dashboard,
    storage: _storage,
  );

  /// v1.14.0: conflict-resolution file ops (delete copy / restore over
  /// original) run through the same storage seam the SAF picker uses.
  final StorageBridge _storage = StorageBridge();

  // v1.14.0: durable last-known folder list for the share-target cold path.
  // The controller calls back only after the ENGINE confirmed a list; the
  // cache therefore never contains fabricated folders.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _config.onFoldersSynced = (folders) {
      unawaited(widget.syncPrefs.setLastKnownFoldersJson(
        jsonEncode([for (final f in folders) f.toCreateJson()]),
      ));
    };
    // Idempotent: ensures config exists (generate only on first run),
    // subscribes to state/log streams; does NOT auto-start the engine.
    _controller.bootstrap();
    // v1.14.0: launcher-intent routing (IntentRouter.kt fires "launcher").
    // v1.15.0: launcher shortcuts arrive as "shortcut" + action argument;
    // a COLD shortcut start stages the action natively (the handler is not
    // registered yet), so the shell also pulls it once here.
    const navChannel = MethodChannel('com.mackeos.syncflow/nav');
    navChannel.setMethodCallHandler(
      (call) async {
        if (call.method == 'launcher') _onLauncherLaunch();
        if (call.method == 'shortcut') _onShortcut('${call.arguments}');
      },
    );
    unawaited(navChannel
        .invokeMethod<String>('pullPendingShortcut')
        .then((staged) {
      if (staged != null) _onShortcut(staged);
    }).catchError((_) {}));
    unawaited(_pollShareInbound());
    _shareLateRecheck = Timer(
      const Duration(milliseconds: 2500),
      () => unawaited(_pollShareInbound()),
    );
  }

  // v1.12.0: share-target polling. The native side stages whatever a
  // ACTION_SEND / SEND_MULTIPLE intent delivered; this shell peeks at the
  // staging area on start (with one late re-check, because staging copies
  // asynchronously) and on every resume, and raises the import screen once
  // something is there.
  final ShareInbound _shareInbound = ShareInbound();
  bool _shareScreenOpen = false;
  Timer? _shareLateRecheck;

  /// v1.14.0: the share-import route while it is up (launcher-tap routing).
  Route<void>? _shareRoute;

  /// v1.14.0: launcher-intent routing. After a COLD
  /// share start the task's top route is the import screen; opening the app
  /// from the launcher then felt like "the share screen is the app". The
  /// native IntentRouter forwards MAIN/LAUNCHER warm intents here and the
  /// shell closes the share route so the launcher lands on Home.
  void _onLauncherLaunch() {
    if (!mounted || !_shareScreenOpen) return;
    final route = _shareRoute;
    if (route != null && route.isCurrent) {
      // pop() resolves the awaiting push below; the finally resets the flag.
      Navigator.of(context).pop();
    }
  }

  /// v1.15.0: launcher shortcuts — pause all / resume all folders and the
  /// Add-folder entry point. Every path is honest: an engine-down bulk
  /// pause reports the REST failure instead of pretending success.
  void _onShortcut(String action) {
    if (!mounted) return;
    switch (action) {
      case 'pause_all_folders':
        _runBulkPause(paused: true);
      case 'resume_all_folders':
        _runBulkPause(paused: false);
      case 'add_folder':
        _openAddFolder();
    }
  }

  Future<void> _runBulkPause({required bool paused}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await _config.setAllFoldersPaused(paused);
    if (!mounted) return;
    final String message;
    if (result.isFullSuccess) {
      message = paused
          ? l10n.folderBulkPausedAll(result.succeeded)
          : l10n.folderBulkResumedAll(result.succeeded);
    } else {
      message = paused
          ? l10n.folderBulkPausePartial(
              result.succeeded, result.total, result.error ?? '')
          : l10n.folderBulkResumePartial(
              result.succeeded, result.total, result.error ?? '');
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openAddFolder() async {
    if (!mounted) return;
    // Land on Folders so dismissing the sheet reveals the list.
    _shellKey.currentState?.jumpToTab(1);
    await showFolderForm(
      context,
      config: _config,
      storage: _storage,
    );
  }

  @override
  void dispose() {
    _shareLateRecheck?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _files.dispose();
    _config.dispose();
    _dashboard.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // A share may have landed via onNewIntent while backgrounded; the
      // staging area survives, so poll again on return.
      unawaited(_pollShareInbound());
    }
    // v1.18.0: auto-lock is immediate on background — no grace period.
    // `hidden` precedes `paused` on mobile; both mean "not visible".
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      widget.appLock?.lockIfNeeded();
    }
  }

  /// Opens the share-import screen when another app staged items. Runs at
  /// most once per staging round: while the import screen is up, further
  /// polls are no-ops (the screen pulls fresh on its own import action).
  Future<void> _pollShareInbound() async {
    if (_shareScreenOpen || !mounted) return;
    ShareInboundSnapshot snapshot;
    try {
      snapshot = await _shareInbound.pull();
    } on PlatformException {
      return; // channel failure — share-target stays silent
    }
    if (snapshot.isEmpty || !mounted || _shareScreenOpen) return;
    _shareScreenOpen = true;
    final route = MaterialPageRoute<void>(
      builder: (_) => ShareInboundScreen(
        engine: _controller,
        config: _config,
        syncPrefs: widget.syncPrefs,
        inbound: _shareInbound,
      ),
    );
    _shareRoute = route;
    try {
      await Navigator.of(context).push(route);
    } finally {
      _shareScreenOpen = false;
      _shareRoute = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return HomeShell(
      key: _shellKey,
      appearance: widget.appearance,
      syncPrefs: widget.syncPrefs,
      engine: _controller,
      dashboard: _dashboard,
      config: _config,
      files: _files,
      language: widget.language,
      languageMaps: widget.languageMaps,
      appLock: widget.appLock,
    );
  }
}


/// v1.18.0: the app lock gate. Renders an opaque lock screen ABOVE [child]
/// (the navigator) while the controller is enabled and locked. The unlock
/// button runs one device-credential check through the controller's
/// authenticator seam.
///
/// v1.19.0 fix (device-reported): the gate used to SWAP [child] out for the
/// lock screen while locked, which UNMOUNTED the navigator — the shell, its
/// navigation state and every controller below were disposed, and the
/// post-unlock remount re-bootstrapped against an already-running engine.
/// That remount path skipped the engine's REST handshake (the `active →
/// refreshRestInfo()` transition only fired on stream events, never on the
/// bootstrap state pull), so the app came back showing the engine as stopped
/// with empty Devices/Folders while the engine itself kept running. The
/// gate is now an OVERLAY: [child] stays mounted at all times, and the lock
/// screen stacks on top behind a non-dismissible barrier, restoring the
/// behavior the original doc comment promised. A hardware back press while
/// locked may pop an invisible route underneath — harmless, and the lock
/// itself is unaffected.
class AppLockGate extends StatelessWidget {
  const AppLockGate({
    super.key,
    required this.controller,
    required this.child,
  });

  final AppLockController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final locked = controller.enabled && controller.locked;
        // The navigator stays mounted in BOTH states (v1.19.0: never swap it
        // out — see the class comment for the device-reported regression).
        return Stack(
          children: [
            child,
            if (locked) ...[
              // Blocks pointers and semantics for everything underneath;
              // the lock screen on top still receives its own events.
              const ModalBarrier(dismissible: false),
              Positioned.fill(child: _LockScreen(controller: controller)),
            ],
          ],
        );
      },
    );
  }
}

class _LockScreen extends StatefulWidget {
  const _LockScreen({required this.controller});

  final AppLockController controller;

  @override
  State<_LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<_LockScreen> {
  bool _checking = false;
  bool _deviceUnsecured = false;

  @override
  void initState() {
    super.initState();
    // One honest probe: if the device lost its screen lock since the
    // toggle was enabled, say so instead of looping failed prompts.
    widget.controller.authenticator.canAuthenticate().then((ok) {
      if (mounted) setState(() => _deviceUnsecured = !ok);
    });
  }

  Future<void> _unlock() async {
    if (_checking) return;
    setState(() => _checking = true);
    final l10n = AppLocalizations.of(context);
    await widget.controller.unlock(localizedReason: l10n.appLockAuthReason);
    // Failure keeps the gate up (the controller only notifies on success);
    // a prompt the user cancelled simply returns false here.
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final palette = ringPaletteFor(paletteById('flow', theme.brightness));
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: BrandMark(palette: palette, size: 96),
              ),
              const SizedBox(height: 12),
              Text(kAppName, style: theme.textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(
                l10n.appLockLockedLabel,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              if (_deviceUnsecured)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    l10n.appLockNoScreenLock,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant),
                  ),
                )
              else
                FilledButton.icon(
                  onPressed: _checking ? null : _unlock,
                  icon: _checking
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const AppIcon(AppIcons.key, size: 16),
                  label: Text(l10n.appLockUnlockButton),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
