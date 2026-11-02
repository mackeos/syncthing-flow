/// Settings (M5 scope on top of the M2/M3 sections).
///
/// Every row shows REAL, currently-known data — build identity, pinned
/// engine, app identity, notification-permission state, storage state,
/// battery-optimization state (M5/D18), the Web-GUI-in-browser action
/// (M5/D7, verified), and configuration backup/restore (M5/D20). Loading
/// ("reading…") and unknown ("start the engine") states are explicit;
/// destructive or identity-replacing actions always confirm first; results
/// report what was actually observed, never an assumed success.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_version.dart';
import '../engine/background_prefs.dart';
import '../engine/dashboard_controller.dart';
import '../engine/engine_bridge.dart';
import '../engine/engine_controller.dart';
import '../engine/engine_state.dart';
import '../engine/gui_access_rules.dart';
import '../engine/sync_config_controller.dart';
import '../engine/sync_models.dart';
import '../engine/update_check.dart';
import '../i18n/flow_localizations.dart' show LanguageController, LanguagePref;
import '../i18n/language_map.dart';
import '../l10n/app_localizations.dart';
import '../security/app_lock.dart';
import '../storage/sync_prefs.dart';
import '../storage/storage_bridge.dart';
import 'brand_mark.dart';
import 'changelog_dialog.dart';
import 'update_dialog.dart';
import 'web_gui_screen.dart';
import 'common.dart';
import 'app_icon.dart';
import 'diagnostics_screen.dart';
import 'language_maps_screen.dart';
import 'licenses_screen.dart';
import 'launcher_icon.dart';
import 'sync_settings_screen.dart';
import 'theme.dart';
import 'troubleshoot_screen.dart';

/// v1.14.0: the config-archive file name, e.g.
/// `syncthing-flow-config-v1.14.0-20261027-031059.zip` — rebranded from
/// the legacy syncthing-modern name and stamped with the export moment so
/// successive exports sort by name and never collide.
String configBackupSuggestedName(String appVersion, DateTime now) {
  final stamp = '${now.year.toString().padLeft(4, '0')}'
      '${now.month.toString().padLeft(2, '0')}'
      '${now.day.toString().padLeft(2, '0')}-'
      '${now.hour.toString().padLeft(2, '0')}'
      '${now.minute.toString().padLeft(2, '0')}'
      '${now.second.toString().padLeft(2, '0')}';
  return 'syncthing-flow-config-v$appVersion-$stamp.zip';
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.controller,
    this.dashboard,
    this.appearance,
    this.config,
    this.syncPrefs,
    this.language,
    this.languageMaps,
    this.isCurrentTab = true,
    this.updateChecker,
    this.appLock,
  });

  /// v1.11.1 fix: the home shell mounts every tab inside an IndexedStack,
  /// so this screen's State is created at app cold start and stays alive
  /// for the whole process. Status tiles that read native state exactly
  /// once (initState) therefore captured PRE-onboarding values: the Web
  /// GUI tile froze the "config.xml does not exist yet" error from before
  /// the first-run generate, and the permission tile showed "not granted"
  /// even after the permission was granted (regression on v1.11.0+19,
  /// fresh install). The shell passes which tab is visible; every flip
  /// into visibility re-reads all statuses. Defaults to true so tests and
  /// other hosts keep the old mount-time read behavior.

  final EngineController controller;
  final DashboardController? dashboard;

  /// v1.18.0: the app lock controller. Null in most tests — the Security
  /// section's app-lock row renders only when provided (production always
  /// wires it).
  final AppLockController? appLock;

  /// Appearance preferences (M6). Null in some tests; the Appearance section
  /// renders only when provided.
  final AppearanceController? appearance;

  /// v1.9.0: configuration controller for the native Syncthing settings
  /// screen entry point. Null in some tests; the section hides then.
  final SyncConfigController? config;

  /// v1.9.0: sync behavior prefs (share-back toggle lives in the Syncthing
  /// settings screen; null hides that section, e.g. in tests).
  final SyncPrefsController? syncPrefs;

  /// v1.10.0 (WS4/WS5): app language + custom language maps. Null in some
  /// tests; the Language section hides then.
  final LanguageController? language;
  final LanguageMapStore? languageMaps;

  final bool isCurrentTab;

  /// v1.11.4 (D29): injectable update checker for widget tests. Null in
  /// production — the State builds the default GitHub-feed checker.
  final UpdateChecker? updateChecker;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  NotificationPermissionInfo? _permissionInfo;
  String? _permissionError;
  bool _requesting = false;

  final StorageBridge _storage = StorageBridge();
  bool? _storageGranted;
  String? _storageError;
  String? _appStorageDir;

  // M5: battery optimization (D18).
  BatteryOptimizationState? _batteryState;
  String? _batteryError;
  bool _requestingBattery = false;

  // M5: Web GUI (D7).
  String? _webGuiUrl;
  String? _webGuiError;

  // v1.13.0: GUI access credentials (Security section). The status is read
  // through the authenticated REST client; the typed password lives ONLY in
  // these controllers and is sent exactly once to the engine, which hashes
  // it (bcrypt, verified) — it is never stored, logged, or displayed.
  final TextEditingController _guiUser = TextEditingController();
  final TextEditingController _guiPassword = TextEditingController();
  final TextEditingController _guiConfirm = TextEditingController();
  GuiAccessConfig? _guiAccess;
  String? _guiError;
  String? _guiFieldError;
  bool _guiSaving = false;
  bool _guiObscure = true;

  // M5: backup/restore (D20).
  bool _backupBusy = false;
  String? _backupMessage;

  // v1.11.4: update checker (D29). v1.12.0 rework: the big Updates
  // card is gone — the About rows carry a "Check for update" button that
  // opens a changelog-style dialog (result + weekly toggle + info). The
  // button's label changes when an update has been found, manually or by
  // the weekly auto-check, and the found state persists across restarts.
  // Manual check is primary; the weekly auto-check defaults OFF — the app
  // never contacts the feed unless the user turns it on. Injectable checker
  // for widget tests.
  static const String _kPrefAutoCheck = 'updates.autoCheckWeekly';
  static const String _kPrefLastCheckMs = 'updates.lastCheckMs';
  static const String _kPrefLastResult = 'updates.lastResultJson';
  static const Duration _kAutoCheckInterval = Duration(days: 7);
  late final UpdateChecker _updates =
      widget.updateChecker ?? UpdateChecker();
  bool _updateChecking = false;

  /// Last SUCCESSFUL check outcome (restored from prefs on startup). Drives
  /// the About button's found-state; a failed check never overwrites it —
  /// the release is still on the feed, so a transient network error must
  /// not un-find it.
  UpdateCheckResult? _updateResult;
  String? _updateError;
  DateTime? _updateLastChecked;
  bool _updatesAutoCheck = false;

  // v1.11.0 (WS-A): always-on background behavior (run conditions, boot
  // toggle, event notifications, OEM guidance). Null bridge failures are
  // surfaced verbatim inside the card.
  late final BackgroundPrefsController _bgPrefs =
      BackgroundPrefsController(bridge: widget.controller.bridge);

  /// Last engine status this screen reacted to; the controller notifies on
  /// every log line too, so reactions fire on status TRANSITIONS only.
  EngineStatus _lastHandledStatus = EngineStatus.unknown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(_onControllerChanged);
    _readPermissionState();
    _readStorageState();
    _readBatteryState();
    _readWebGuiUrl();
    _bgPrefs.load();
    unawaited(_loadUpdatePrefs());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller.removeListener(_onControllerChanged);
    _bgPrefs.dispose();
    _guiUser.dispose();
    _guiPassword.dispose();
    _guiConfirm.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isCurrentTab && widget.isCurrentTab) {
      _refreshAllStatuses(settle: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The user may grant/revoke permissions, change battery settings, or
    // leave and return while the engine changed state behind our back.
    // Re-read every status when the app comes back to the foreground —
    // with the settle poll, because the OS can commit the grant a beat
    // AFTER the resume event fires (v1.11.2 regression: the battery
    // card kept its pre-grant value until a tab flip).
    if (state == AppLifecycleState.resumed) {
      _refreshAllStatuses(settle: true);
    }
  }

  /// v1.11.1: one shared refresh path for every state-reflecting tile.
  /// v1.11.2: [settle] re-reads through [recheckUntil] so a single refresh
  /// pass cannot lose the "system commits the grant a beat later" race.
  /// v1.11.3: also re-probes the bootstrap snapshot so the Backup & Restore
  /// export gate converges after the config was created on first start
  /// (regression on v1.11.2+21: the button stayed disabled all session).
  void _refreshAllStatuses({bool settle = false}) {
    if (settle) {
      unawaited(recheckUntil(_readPermissionState));
      unawaited(recheckUntil(_readStorageState));
      unawaited(recheckUntil(_readBatteryState));
    } else {
      _readPermissionState();
      _readStorageState();
      _readBatteryState();
    }
    _readWebGuiUrl();
    _readGuiAccess();
    _bgPrefs.load();
    unawaited(widget.controller.refreshBootstrapInfo());
  }

  /// Heals the cold-start race (v1.11.1): at IndexedStack mount time the
  /// config may not exist yet (no onboarding completed), so the Web GUI
  /// tile captured noConfig. When the engine reaches STARTING/ACTIVE the
  /// config is present by definition (the engine refuses to start without
  /// it, and the engine never deletes it), so re-read once per transition.
  void _onControllerChanged() {
    final status = widget.controller.engineState.status;
    if (status == _lastHandledStatus) return;
    final previous = _lastHandledStatus;
    _lastHandledStatus = status;
    final becameRunning =
        (status == EngineStatus.starting || status == EngineStatus.active) &&
            previous != EngineStatus.starting &&
            previous != EngineStatus.active;
    if (becameRunning) {
      _readWebGuiUrl();
      _readGuiAccess();
      // v1.11.3: the engine refuses to start without config.xml, so this
      // transition also proves the bootstrap snapshot's configExists is
      // stale when it said false — re-probe alongside the Web GUI heal.
      widget.controller.refreshBootstrapInfo();
    }
  }

  /// v1.11.2: returns true when storage access is currently granted, so
  /// the caller can use this directly as a [recheckUntil] probe.
  Future<bool> _readStorageState() async {
    try {
      final granted = await _storage.hasStorageAccess();
      final dir = await _storage.appStorageDir();
      if (!mounted) return false;
      setState(() {
        _storageGranted = granted;
        _storageError = null;
        _appStorageDir = dir;
      });
      return granted;
    } catch (e) {
      if (!mounted) return false;
      setState(() => _storageError = e.toString());
      return false;
    }
  }

  Future<void> _requestStorageAccess() async {
    try {
      final result = await _storage.requestStorageAccess();
      if (!mounted) return;
      if (result.granted == true) {
        await _readStorageState();
        return;
      }
      // A system page was opened (granted == null) — the user grants there
      // and returns an unknown number of seconds later; a single delayed
      // re-read raced the return (v1.11.2 regression). Poll until the
      // grant is observed or the bounded schedule is exhausted; the resume
      // path re-runs the same probe regardless.
      if (result.granted == null) {
        await recheckUntil(_readStorageState);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _storageError = e.toString());
    }
  }

  /// v1.11.2: returns true when the notification permission is currently
  /// granted, so the caller can use this directly as a [recheckUntil] probe.
  Future<bool> _readPermissionState() async {
    try {
      final info = await widget.controller.bridge.getNotificationPermissionState();
      if (!mounted) return false;
      setState(() {
        _permissionInfo = info;
        _permissionError = null;
      });
      return info.granted == true;
    } catch (e) {
      if (!mounted) return false;
      setState(() => _permissionError = e.toString());
      return false;
    }
  }

  Future<void> _requestPermission() async {
    setState(() => _requesting = true);
    try {
      final info = await widget.controller.bridge.requestNotificationPermission();
      if (!mounted) return;
      setState(() {
        _permissionInfo = info;
        _requesting = false;
      });
      // The system dialog closes asynchronously; re-read the settled state
      // through the bounded poll (v1.11.2) instead of a single delayed read
      // that can run before the user has answered at all.
      await recheckUntil(_readPermissionState, delays: const [
        Duration(milliseconds: 800),
        Duration(seconds: 2),
        Duration(seconds: 4),
      ]);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _permissionError = e.toString();
        _requesting = false;
      });
    }
  }

  // ------------------------------------------------- M5: battery (D18)

  /// v1.11.2: returns true when the app is currently exempt from battery
  /// optimization, so the caller can use this directly as a [recheckUntil]
  /// probe.
  Future<bool> _readBatteryState() async {
    try {
      final state = await widget.controller.bridge.getBatteryOptimizationState();
      if (!mounted) return false;
      setState(() {
        _batteryState = state;
        _batteryError = null;
      });
      return state.ignoring == true;
    } catch (e) {
      if (!mounted) return false;
      setState(() => _batteryError = e.toString());
      return false;
    }
  }

  Future<void> _requestBatteryExemption() async {
    setState(() => _requestingBattery = true);
    try {
      final result = await widget.controller.bridge.requestBatteryOptimizationExemption();
      if (!mounted) return;
      setState(() => _requestingBattery = false);
      if (!result.opened && result.error != null) {
        await showOperationError(
          context,
          operation: AppLocalizations.of(context).settingsOperationBattery,
          error: result.error,
        );
      }
      // The dialog answer arrives asynchronously and the system commits
      // the exemption a beat later; a single delayed re-read lost that race
      // on-device (v1.11.2 regression: the card updated only after a tab
      // flip). Poll until the exemption is observed or the schedule ends;
      // the resume path re-runs the same probe regardless.
      await recheckUntil(_readBatteryState);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _batteryError = e.toString();
        _requestingBattery = false;
      });
    }
  }

  // ------------------------------------------------- M5: Web GUI (D7)

  Future<void> _readWebGuiUrl() async {
    try {
      final url = await widget.controller.bridge.getWebGuiUrl();
      if (!mounted) return;
      setState(() {
        _webGuiUrl = url;
        _webGuiError = null;
      });
    } on PlatformExceptionWithCode catch (e) {
      if (!mounted) return;
      setState(() => _webGuiError = e.message ?? e.code);
    } catch (e) {
      if (!mounted) return;
      setState(() => _webGuiError = e.toString());
    }
  }

  Future<void> _openWebGui() async {
    final url = _webGuiUrl;
    if (url == null) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.settingsWebGuiConfirmTitle,
      message: l10n.settingsWebGuiConfirmMessage(url),
      confirm: l10n.settingsWebGuiConfirmOpen,
      isDangerous: false,
    );
    if (!confirmed || !mounted) return;
    try {
      final outcome = await widget.controller.bridge.openWebGui();
      if (!mounted) return;
      if (!outcome.opened) {
        await showOperationError(
          context,
          operation: l10n.settingsOperationOpenWebGui,
          error: outcome.error ?? l10n.settingsWebGuiNotOpened,
        );
      }
    } on PlatformExceptionWithCode catch (e) {
      if (!mounted) return;
      await showOperationError(context,
          operation: l10n.settingsOperationOpenWebGui, error: e);
    }
  }

  // ------------------------------------------- M5: backup/restore (D20)

  Future<void> _exportBackup() async {
    if (_backupBusy) return;
    // v1.11.3: decision-point re-check (the same pattern the folders screen
    // uses for storage): the button's enabled state comes from a snapshot,
    // the action itself must run against a fresh probe. If the config
    // still does not exist, the native export would fail with exactly that
    // reason — bail out silently instead (the row's note already says so).
    await widget.controller.refreshBootstrapInfo();
    if (!mounted) return;
    if (widget.controller.bootstrapInfo?.configExists != true) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.settingsExportConfirmTitle,
      message: l10n.settingsExportConfirmMessage,
      confirm: l10n.settingsExportConfirmAction,
      isDangerous: false,
    );
    if (!confirmed || !mounted) return;
    final suggested = configBackupSuggestedName(kAppVersion, DateTime.now());
    setState(() => _backupBusy = true);
    try {
      final uri = await _storage.createBackupFile(suggestedName: suggested);
      if (!mounted) return;
      if (uri == null) {
        setState(() {
          _backupBusy = false;
          _backupMessage = null;
        });
        return;
      }
      final result = await widget.controller.bridge.exportConfigBackup(uri);
      if (!mounted) return;
      setState(() {
        _backupBusy = false;
        _backupMessage = l10n.settingsBackupWritten(
            result.fileCount, (result.totalBytes / 1024).toStringAsFixed(1));
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _backupBusy = false;
        _backupMessage = null;
      });
      await showOperationError(context,
          operation: l10n.settingsOperationExportConfig, error: e);
    }
  }

  Future<void> _importBackup() async {
    if (_backupBusy) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _backupBusy = true);
    String? uri;
    try {
      uri = await _storage.openBackupFile();
      if (!mounted) return;
      if (uri == null) {
        setState(() => _backupBusy = false);
        return;
      }
      final contents = await widget.controller.bridge.inspectConfigBackup(uri);
      if (!mounted) return;
      if (!contents.restorable) {
        setState(() => _backupBusy = false);
        await showOperationError(
          context,
          operation: l10n.settingsOperationImportConfig,
          error: l10n.settingsImportNotABackup,
        );
        return;
      }
      setState(() => _backupBusy = false);
      final proceed = await _confirmImport(contents);
      if (!proceed || !mounted) return;
      await _runImport(uri);
    } catch (e) {
      if (!mounted) return;
      setState(() => _backupBusy = false);
      await showOperationError(context,
          operation: l10n.settingsOperationImportConfig, error: e);
    }
  }

  Future<bool> _confirmImport(ConfigBackupContents contents) async {
    final l10n = AppLocalizations.of(context);
    final engineRunning =
        widget.controller.engineState.status == EngineStatus.active ||
            widget.controller.engineState.status == EngineStatus.starting;
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.settingsImportConfirmTitle,
      message: l10n.settingsImportConfirmMessage(
        contents.deviceCount,
        contents.folderCount,
        engineRunning ? l10n.settingsImportEngineRunningWarning : '',
      ),
      confirm: l10n.settingsImportConfirmAction,
    );
    return confirmed;
  }

  Future<void> _runImport(String uri) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _backupBusy = true);
    try {
      // The platform refuses with engineRunning while the engine is up —
      // stop it first, but only through an explicit user-approved path.
      var needsStop = false;
      try {
        await widget.controller.bridge.importConfigBackup(uri);
      } on PlatformExceptionWithCode catch (e) {
        if (e.code == 'engineRunning') {
          needsStop = true;
        } else {
          rethrow;
        }
      }
      if (needsStop) {
        if (!mounted) {
          setState(() => _backupBusy = false);
          return;
        }
        final stopConfirmed = await confirmDestructiveAction(
          context,
          title: l10n.settingsStopToImportTitle,
          message: l10n.settingsStopToImportMessage,
          confirm: l10n.settingsStopToImportAction,
        );
        if (!stopConfirmed || !mounted) {
          setState(() => _backupBusy = false);
          return;
        }
        await widget.controller.stop();
        final settled = await _waitForEngineStopped();
        if (!mounted) return;
        if (!settled) {
          setState(() => _backupBusy = false);
          await showOperationError(
            context,
            operation: l10n.settingsOperationImportConfig,
            error: l10n.settingsImportTimeoutError,
          );
          return;
        }
        await widget.controller.bridge.importConfigBackup(uri);
      }
      if (!mounted) return;
      setState(() {
        _backupBusy = false;
        _backupMessage = null;
      });
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.settingsImportedTitle),
          content: Text(
            l10n.settingsImportedBody,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.settingsUnderstood),
            ),
          ],
        ),
      );
      // v1.11.3: the imported config.xml may carry a different GUI address,
      // API key and certificate. Re-run the bootstrap so the REST client is
      // rebuilt from the engine's NEW configuration — without this, every
      // REST read failed authentication until the next full app restart
      // (the same stale-state class as the export gate).
      await widget.controller.bootstrap();
    } on PlatformExceptionWithCode catch (e) {
      if (!mounted) return;
      setState(() => _backupBusy = false);
      await showOperationError(context,
          operation: l10n.settingsOperationImportConfig, error: e);
    } catch (e) {
      if (!mounted) return;
      setState(() => _backupBusy = false);
      await showOperationError(context,
          operation: l10n.settingsOperationImportConfig, error: e);
    }
  }

  /// Polls the engine state until DISABLED/ERROR (bounded ~20 s).
  Future<bool> _waitForEngineStopped() async {
    for (var i = 0; i < 40; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      try {
        final snapshot = await widget.controller.bridge.getEngineState();
        if (snapshot.status == EngineStatus.disabled ||
            snapshot.status == EngineStatus.error) {
          return true;
        }
      } catch (_) {
        // Keep polling; the state read is retried.
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = widget.controller;
    final dashboard = widget.dashboard;
    final info = controller.bootstrapInfo;
    final version = controller.version;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([controller, dashboard]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (widget.language != null && widget.languageMaps != null)
                _LanguageSection(
                  language: widget.language!,
                  maps: widget.languageMaps!,
                ),
              if (widget.appearance != null)
                _AppearanceSection(appearance: widget.appearance!),
              if (widget.config != null)
                _Section(
                  title: l10n.settingsSyncthingSectionTitle,
                  children: [
                    Text(
                      l10n.settingsSyncthingSectionBody,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilledButton.tonalIcon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SyncSettingsScreen(
                              config: widget.config!,
                              syncPrefs: widget.syncPrefs ??
                                  SyncPrefsController(_NullStore()),
                            ),
                          ),
                        ),
                        icon: const AppIcon(AppIcons.settings, size: 18),
                        label: Text(l10n.settingsOpenSyncthingSettings),
                      ),
                    ),
                  ],
                ),
              _Section(
                title: l10n.settingsHelpSectionTitle,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const TroubleshootScreen(),
                            ),
                          ),
                          icon: const AppIcon(AppIcons.help, size: 18),
                          label: Text(l10n.settingsTroubleshootButton),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DiagnosticsScreen(
                                  controller: widget.controller),
                            ),
                          ),
                          icon: const AppIcon(AppIcons.terminal, size: 18),
                          label: Text(l10n.settingsDiagnosticsButton),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              _Section(
                title: l10n.settingsBuildIdentityTitle,
                children: [
                  _KeyValue(
                      label: l10n.settingsUiBuildLabel, value: kAppVersionLabel),
                  if (info != null && info.versionName.isNotEmpty)
                    _KeyValue(
                      label: l10n.settingsApkBuildLabel,
                      value: l10n.settingsApkBuildValue(
                              info.versionName, info.versionCode) +
                          (info.versionName == kAppVersion
                              ? ''
                              : l10n.settingsApkBuildMismatch),
                      mono: true,
                    ),
                ],
              ),
              _Section(
                title: l10n.settingsEngineSectionTitle,
                children: [
                  _KeyValue(
                    label: l10n.settingsVersionLabel,
                    value: version == null
                        ? (controller.engineState.status.name == 'active'
                            ? l10n.settingsReading
                            : l10n.settingsStartEngineToRead)
                        : l10n.settingsEngineVersionValue(
                            version.version, version.codename),
                  ),
                  _KeyValue(
                      label: l10n.settingsPinnedLabel,
                      // v1.11.4 (D28): renders from the single pinned-engine
                      // identity constant (kPinnedEngineLabel) — the literal
                      // here went stale at the v1.11.2 engine bump
                      // (a stale-identity regression). Guarded by
                      // test/version_test.dart.
                      value: kPinnedEngineLabel),
                  if (info != null) ...[
                    _KeyValue(label: l10n.settingsAbiLabel, value: info.abi),
                    _KeyValue(
                        label: l10n.settingsBinaryLabel,
                        value: info.binaryPath,
                        mono: true),
                    _KeyValue(
                        label: l10n.settingsDataDirLabel,
                        value: info.configDir,
                        mono: true),
                  ],
                ],
              ),
              _Section(
                title: l10n.settingsThisDeviceTitle,
                children: [
                  _KeyValue(
                    label: l10n.settingsDeviceIdLabel,
                    value: controller.localDeviceId ??
                        l10n.settingsStartEngineToRead,
                    mono: true,
                    copyable: controller.localDeviceId != null,
                  ),
                ],
              ),
              _Section(
                title: l10n.settingsSyncOverviewTitle,
                children: [
                  _buildSyncRow(theme, dashboard, l10n),
                ],
              ),
              _Section(
                title: l10n.settingsBackgroundTitle,
                children: [
                  _buildBackgroundRow(theme, l10n),
                  const SizedBox(height: 8),
                  _buildAlwaysOnCard(theme, l10n),
                  const SizedBox(height: 8),
                  _buildBatteryRow(theme, l10n),
                  const SizedBox(height: 12),
                  _buildOemCard(theme, l10n),
                ],
              ),
              _Section(
                title: l10n.settingsSecurityTitle,
                children: [
                  _buildSecurityRow(theme, l10n),
                  // v1.18.0: the app lock — the device-credential gate for
                  // the app surface itself (the row above guards the
                  // engine's Web GUI).
                  if (widget.appLock != null) ...[
                    const SizedBox(height: 8),
                    _AppLockRow(controller: widget.appLock!),
                  ],
                ],
              ),
              _Section(
                title: l10n.settingsWebGuiTitle,
                children: [
                  _buildWebGuiRow(theme, l10n),
                ],
              ),
              _Section(
                title: l10n.settingsBackupRestoreTitle,
                children: [
                  _buildBackupRow(theme, l10n),
                ],
              ),
              _Section(
                title: l10n.settingsNotificationsTitle,
                children: [
                  _buildPermissionRow(theme, l10n),
                ],
              ),
              _Section(
                title: l10n.settingsStorageTitle,
                children: [
                  _buildStorageRow(theme, l10n),
                ],
              ),
              _Section(
                title: l10n.settingsAboutTitle,
                children: [
                  _buildAboutFooter(theme),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSyncRow(ThemeData theme, DashboardController? dashboard,
      AppLocalizations l10n) {
    final snapshot = dashboard?.snapshot;
    if (snapshot == null) {
      return Text(l10n.settingsStartEngineToReadConfig);
    }
    final remoteDevices = snapshot.deviceConfigs
        .where((d) => d.deviceId != widget.controller.localDeviceId)
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _KeyValue(
            label: l10n.settingsFoldersLabel,
            value: '${snapshot.folderConfigs.length}'),
        _KeyValue(
            label: l10n.settingsRemoteDevicesLabel, value: '$remoteDevices'),
        if (snapshot.hasErrors)
          Text(
            l10n.settingsSyncReadErrors,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
      ],
    );
  }

  // ------------------------------------------------ About (v1.9.0)

  // ------------------------------------------------ Updates (v1.11.4, D29)

  /// Loads the persisted update state and, when the weekly auto-check is
  /// enabled and due, runs it silently (no dialog; only the About button's
  /// label changes when it finds something).
  Future<void> _loadUpdatePrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final auto = prefs.getBool(_kPrefAutoCheck) ?? false;
      final lastMs = prefs.getInt(_kPrefLastCheckMs);
      final lastResult = prefs.getString(_kPrefLastResult);
      setState(() {
        _updatesAutoCheck = auto;
        if (lastResult != null) {
          final restored = decodeUpdateState(lastResult);
          if (restored != null) {
            _updateResult = restored.result;
            _updateLastChecked = restored.checkedAt;
          }
        }
        if (_updateLastChecked == null && lastMs != null) {
          _updateLastChecked = DateTime.fromMillisecondsSinceEpoch(lastMs);
        }
      });
      if (!auto) return;
      final due = lastMs == null ||
          DateTime.now().millisecondsSinceEpoch - lastMs >=
              _kAutoCheckInterval.inMilliseconds;
      if (due) unawaited(_runUpdateCheck());
    } catch (_) {
      // Prefs unavailable — the manual path still works; nothing to heal.
    }
  }

  Future<void> _setAutoCheck(bool value) async {
    setState(() => _updatesAutoCheck = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPrefAutoCheck, value);
    } catch (_) {
      // Persisted best-effort; the switch reflects the in-session state.
    }
  }

  /// One silent check (the weekly auto path). The update dialog runs its
  /// own checks and reports back through [_absorbCheckResult].
  Future<void> _runUpdateCheck() async {
    if (_updateChecking) return;
    setState(() => _updateChecking = true);
    final result = await _updates.check();
    if (!mounted) return;
    setState(() => _updateChecking = false);
    await _absorbCheckResult(result);
  }

  /// Absorbs a completed check (from the weekly auto path or the update
  /// dialog). On success the outcome is persisted (the About button's found
  /// state survives restarts); on failure the previous successful outcome
  /// is KEPT — the release is still on the feed, so a transient network
  /// error must not un-find it.
  Future<void> _absorbCheckResult(UpdateCheckResult result) async {
    if (!mounted) return;
    final now = DateTime.now();
    if (result.succeeded) {
      setState(() {
        _updateResult = result;
        _updateError = null;
        _updateLastChecked = now;
      });
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_kPrefLastCheckMs, now.millisecondsSinceEpoch);
        await prefs.setString(
          _kPrefLastResult,
          encodeUpdateState(
            PersistedUpdateState(result: result, checkedAt: now),
          ),
        );
      } catch (_) {
        // Best-effort persistence; the in-session state is already updated.
      }
    } else {
      setState(() {
        _updateError = result.error ?? 'unknown error';
        _updateLastChecked = now;
      });
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_kPrefLastCheckMs, now.millisecondsSinceEpoch);
      } catch (_) {
        // Best-effort; the failure is already visible in-session.
      }
    }
  }

  /// Opens the changelog-style update dialog (v1.12.0).
  /// The dialog runs its own check on open and reports every completed
  /// attempt back through [_absorbCheckResult]; this State only supplies
  /// the persisted state.
  Future<void> _openUpdateDialog() async {
    await showDialog<void>(
      context: context,
      builder: (_) => UpdateDialog(
        checker: _updates,
        initialResult: _updateResult,
        initialError: _updateError,
        lastChecked: _updateLastChecked,
        autoCheckWeekly: _updatesAutoCheck,
        onChecked: (result) => unawaited(_absorbCheckResult(result)),
        onAutoCheckChanged: (value) => unawaited(_setAutoCheck(value)),
      ),
    );
  }

  /// The About button rows (v1.12.0): equal-size buttons
  /// filling three rows — changelog | check-for-update, mackeos.com |
  /// Github, licences. The update button's label changes once an update
  /// has been found (manual check or weekly auto-check) and stays changed
  /// until a successful check reports the running version as current.
  Widget _buildAboutButtons(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    final result = _updateResult;
    final found = result != null && result.isNewer && result.feed != null;
    final updateLabel = found
        ? l10n.settingsUpdatesFoundShort(result.feed!.version)
        : l10n.settingsUpdatesButton;
    Widget rowButton({
      required Widget icon,
      required String label,
      required VoidCallback? onPressed,
      bool emphasized = false,
    }) {
      final button = emphasized
          ? FilledButton.tonalIcon(
              onPressed: onPressed,
              icon: icon,
              label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              icon: icon,
              label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            );
      return Expanded(child: SizedBox(height: 44, child: button));
    }

    return Column(
      children: [
        Row(
          children: [
            rowButton(
              icon: const AppIcon(AppIcons.file, size: 16),
              label: l10n.settingsChangelogButton,
              onPressed: () => showChangelogDialog(context),
            ),
            const SizedBox(width: 8),
            rowButton(
              icon: AppIcon(
                found ? AppIcons.download : AppIcons.refresh,
                size: 16,
              ),
              label: updateLabel,
              onPressed: () => unawaited(_openUpdateDialog()),
              emphasized: found,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            rowButton(
              icon: const AppIcon(AppIcons.global, size: 16),
              label: l10n.settingsMackeosButton,
              onPressed: () => _launchAboutLink(
                context,
                Uri.parse('https://mackeos.com'),
              ),
            ),
            const SizedBox(width: 8),
            rowButton(
              icon: const AppIcon(AppIcons.link, size: 16),
              label: l10n.settingsGitHubButton,
              onPressed: () => _launchAboutLink(
                context,
                Uri.parse(kProjectRepoUrl),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            rowButton(
              icon: const AppIcon(AppIcons.verified, size: 16),
              label: l10n.settingsLicensesButton,
              // v1.16.0 (A4): two-tier screen — core components as featured
              // cards with full license texts, the stock pub-package page
              // one tap below.
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                    builder: (_) => const LicensesScreen()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// LocalSend-style About footer: giant living-mark identity, version,
  /// engine version, changelog, project links, notices — at the bottom of
  /// Settings (no separate About page).
  Widget _buildAboutFooter(ThemeData theme) {
    final l10n = AppLocalizations.of(context);
    final engineVersion = widget.controller.version;
    final brightness = Theme.of(context).brightness;
    final palette = ringPaletteFor(
      brightness == Brightness.dark
          ? (widget.appearance?.darkPalette ??
              paletteById('flow', Brightness.dark))
          : (widget.appearance?.lightPalette ??
              paletteById('flow', Brightness.light)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 8),
        SizedBox(
          width: 148,
          height: 148,
          child: BrandMark(palette: palette, size: 148),
        ),
        const SizedBox(height: 12),
        Text(kAppName, style: theme.textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(
          l10n.settingsAboutTagline,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        // v1.17.0 (spacing pass): the four identity lines below the
        // title — tagline, credit, version, engine — carry one even 4 px
        // rhythm. The previous 6/2/0 mix read as the tagline floating too
        // far from the credit while version and engine sat glued together.
        const SizedBox(height: 4),
        Text(
          // v1.16.0 (A3): the credit line. The formal
          // details (version pin, license texts) live on the licenses
          // screen's Core cards, one tap away. v1.17.0:
          // the credit moved ABOVE the version — mark, title, tagline,
          // credit, version.
          l10n.settingsAboutPoweredBy,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          kAppVersionLabel,
          style: theme.textTheme.bodySmall,
        ),
        if (engineVersion != null) ...[
          const SizedBox(height: 4),
          Text(
            l10n.settingsAboutEngineVersion(engineVersion.version),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        const SizedBox(height: 12),
        _buildAboutButtons(theme),
        const SizedBox(height: 12),
        Text(
          // The engine identity is parameterized so the legal line can
          // never go stale again (the v1.11.4 lesson — the literal froze
          // at v2.1.6 inside both arb files until this release).
          l10n.settingsAboutLegal(kPinnedEngineVersion),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(
          // v1.18.0: the public-release privacy line (Phase R prep). The
          // claim is true by construction: no analytics code exists, and
          // the update feed is the only app-initiated endpoint.
          l10n.settingsAboutPrivacy,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }

  Future<void> _launchAboutLink(BuildContext context, Uri uri) async {
    final l10n = AppLocalizations.of(context);
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        await showOperationError(
          context,
          operation: l10n.settingsOperationOpenLink,
          error: l10n.settingsOpenLinkError(uri.toString()),
        );
      }
    } catch (e) {
      if (context.mounted) {
        await showOperationError(
          context,
          operation: l10n.settingsOperationOpenLink,
          error: e.toString(),
        );
      }
    }
  }

  // ----------------------------------------------------------- M5 rows

  Widget _buildBackgroundRow(ThemeData theme, AppLocalizations l10n) {
    return Text(
      l10n.settingsBackgroundExplainer,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }

  // ------------------------------------------- v1.11.0 (WS-A): always-on

  /// The "Always-on" card: run conditions (Wi-Fi only / charging only, both
  /// default OFF), the explicit resume-after-boot switch, and event
  /// notifications — every value mirrored from the NATIVE store (the same
  /// SharedPreferences the boot receiver and the enforcement loop read),
  /// written through immediately, failures surfaced verbatim.
  Widget _buildAlwaysOnCard(ThemeData theme, AppLocalizations l10n) {
    return ListenableBuilder(
      listenable: _bgPrefs,
      builder: (context, _) {
        final conditions = _bgPrefs.conditions;
        if (_bgPrefs.error != null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _bgPrefs.error!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: _bgPrefs.load,
                child: Text(l10n.settingsRetry),
              ),
            ],
          );
        }
        if (conditions == null) {
          return Text(
            l10n.settingsReading,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SettingsSwitchRow(
              icon: AppIcons.wifiOff,
              label: l10n.settingsWifiOnlyLabel,
              hint: l10n.settingsWifiOnlyHint,
              value: conditions.wifiOnly,
              onChanged: (v) => _bgPrefs.setWifiOnly(v),
            ),
            _SettingsSwitchRow(
              icon: AppIcons.battery,
              label: l10n.settingsChargingOnlyLabel,
              hint: l10n.settingsChargingOnlyHint,
              value: conditions.chargingOnly,
              onChanged: (v) => _bgPrefs.setChargingOnly(v),
            ),
            _SettingsSwitchRow(
              icon: AppIcons.power,
              label: l10n.settingsResumeAfterBootLabel,
              hint: l10n.settingsResumeAfterBootHint,
              value: conditions.resumeAfterBoot,
              onChanged: (v) => _bgPrefs.setResumeAfterBoot(v),
            ),
            _SettingsSwitchRow(
              icon: AppIcons.notifications,
              label: l10n.settingsEventsLabel,
              hint: l10n.settingsEventsHint,
              value: conditions.eventsEnabled,
              onChanged: (v) => _bgPrefs.setEventsEnabled(v),
            ),
            if (conditions.suspended)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    AppIcon(AppIcons.pause,
                        size: 16, color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _suspensionText(conditions.suspendReason, l10n),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  /// The honest live suspension line — mirrors the native store, so the UI
  /// and the notification shade always agree.
  String _suspensionText(String reason, AppLocalizations l10n) {
    switch (reason) {
      case 'no_wifi':
        return l10n.settingsSuspendedWifi;
      case 'not_charging':
        return l10n.settingsSuspendedCharging;
      case 'no_wifi_or_charger':
        return l10n.settingsSuspendedBoth;
      case 'manual':
        return l10n.settingsSuspendedManual;
      default:
        return l10n.settingsSuspendedGeneric;
    }
  }

  /// OEM battery-killer guidance (v1.11.0): explains that some manufacturers
  /// kill background apps regardless of battery optimization, and offers the
  /// direct jump into the vendor's autostart screen (falls back to the
  /// system app-details page — reported honestly).
  Widget _buildOemCard(ThemeData theme, AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIcon(AppIcons.smartphone,
                  size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.settingsOemCardTitle,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.settingsOemCardBody,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: FilledButton.tonal(
              onPressed: _openOemSettings,
              child: Text(l10n.settingsOemOpenButton),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openOemSettings() async {
    final l10n = AppLocalizations.of(context);
    try {
      final outcome = await _bgPrefs.openOemAutostartSettings();
      if (outcome.opened) return; // observed opened (direct or fallback)
      if (!mounted) return;
      await showOperationError(
        context,
        operation: l10n.settingsOemOpenButton,
        error: outcome.error ?? l10n.settingsOemNotOpened,
      );
    } catch (e) {
      if (!mounted) return;
      await showOperationError(
        context,
        operation: l10n.settingsOemOpenButton,
        error: e.toString(),
      );
    }
  }

  Widget _buildBatteryRow(ThemeData theme, AppLocalizations l10n) {
    if (_batteryError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsBatteryStateError(_batteryError!),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _readBatteryState,
            child: Text(l10n.settingsRetry),
          ),
        ],
      );
    }
    final state = _batteryState;
    final (label, color) = switch (state) {
      null => (l10n.settingsReading, theme.colorScheme.outline),
      _ when state.ignoring => (
          l10n.settingsBatteryExempted,
          Colors.green.shade700,
        ),
      _ => (
          l10n.settingsBatteryOptimized,
          theme.colorScheme.error,
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              state?.ignoring == true
                  ? Icons.battery_saver
                  : Icons.battery_alert_outlined,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: _requestingBattery ? null : _requestBatteryExemption,
          child: Text(
            _requestingBattery
                ? l10n.settingsAsking
                : state?.ignoring == true
                    ? l10n.settingsOpenBatterySettings
                    : l10n.settingsRequestExemption,
          ),
        ),
      ],
    );
  }

  Widget _buildWebGuiRow(ThemeData theme, AppLocalizations l10n) {
    if (_webGuiError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsWebGuiStateError(_webGuiError!),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          // v1.11.1: a captured failure (e.g. read before the first-run
          // generate completed) is no longer a dead end — the user can
          // always re-read without leaving the screen.
          FilledButton.tonal(
            onPressed: _readWebGuiUrl,
            child: Text(l10n.settingsRetry),
          ),
          const SizedBox(height: 8),
        ],
      );
    }
    final engineActive =
        widget.controller.engineState.status == EngineStatus.active;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsWebGuiExplainer,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (_webGuiUrl != null) ...[
          const SizedBox(height: 8),
          _KeyValue(label: l10n.settingsAddressLabel, value: _webGuiUrl!, mono: true),
        ],
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton.tonalIcon(
                onPressed:
                    engineActive && _webGuiUrl != null ? _openWebGuiInApp : null,
                icon: const AppIcon(AppIcons.global),
                label: Text(
                  engineActive
                      ? l10n.settingsOpenWebGuiButton
                      : l10n.settingsStartEngineFirst,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    engineActive && _webGuiUrl != null ? _openWebGui : null,
                icon: const AppIcon(AppIcons.link),
                label: Text(
                  l10n.settingsOpenInBrowser,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// v1.12.0: the in-app Web GUI. The screen pins the engine certificate
  /// (the same fingerprint the REST client trusts) and locks navigation to
  /// the GUI origin; the external-browser path stays available in its
  /// app bar.
  Future<void> _openWebGuiInApp() async {
    final url = _webGuiUrl;
    if (url == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WebGuiScreen(
          bridge: widget.controller.bridge,
          guiUrl: url,
        ),
      ),
    );
  }

  // ------------------------------------------- v1.13.0: GUI access credentials

  /// One GUI-access read attempt through the authenticated REST client.
  /// Returns true when the state is loaded — or when there is no client at
  /// all (engine off is a terminal, honest state, never retried).
  /// Failure lands in [_guiError] with a Retry — an engine that is starting,
  /// stopped, or unreachable is an honest visible state, never a blank card.
  Future<bool> _fetchGuiAccess() async {
    final client = widget.controller.restClient;
    if (client == null) {
      if (!mounted) return true;
      setState(() {
        _guiAccess = null;
        _guiError = null;
      });
      return true;
    }
    try {
      final access = await client.configGui();
      if (!mounted) return true;
      // Prefill the username (never clobber active edits on a re-read).
      if (_guiUser.text.isEmpty && _guiUser.text != access.user) {
        _guiUser.text = access.user;
      }
      setState(() {
        _guiAccess = access;
        _guiError = null;
      });
      return true;
    } catch (e) {
      if (!mounted) return false;
      setState(() => _guiError = e.toString());
      return false;
    }
  }

  /// Reads the GUI access state; on failure it self-heals on a bounded
  /// 1/3/6 s ladder — but ONLY while the engine is starting or active,
  /// where "Connection refused" is the GUI listener being a beat behind
  /// the state flip (v1.18.1 regression: the error card + Retry
  /// appeared "once in a while" and stayed until a manual retry). A
  /// stopped engine keeps the honest error card, no background retries.
  Future<void> _readGuiAccess() async {
    if (await _fetchGuiAccess()) return;
    final status = widget.controller.engineState.status;
    if (status != EngineStatus.starting && status != EngineStatus.active) {
      return;
    }
    for (final delay in const [
      Duration(seconds: 1),
      Duration(seconds: 3),
      Duration(seconds: 6),
    ]) {
      await Future<void>.delayed(delay);
      if (!mounted) return;
      if (await _fetchGuiAccess()) return;
    }
  }

  /// Saves the credentials. PATCH semantics (verified against the engine):
  /// a typed password is sent as plaintext ONCE and bcrypt-hashed by the
  /// engine; with protection already on, a blank password omits the key and
  /// keeps the stored hash. The plaintext never reaches storage or logs.
  Future<void> _saveGuiAccess() async {
    final l10n = AppLocalizations.of(context);
    final client = widget.controller.restClient;
    if (client == null || _guiSaving) return;
    final issue = guiCredentialSaveIssue(
      authEnabled: _guiAccess?.authEnabled ?? false,
      user: _guiUser.text,
      password: _guiPassword.text,
      confirm: _guiConfirm.text,
    );
    if (issue != GuiSaveIssue.none) {
      setState(() => _guiFieldError = switch (issue) {
            GuiSaveIssue.userRequired => l10n.settingsSecurityIssueUser,
            GuiSaveIssue.passwordRequired =>
              l10n.settingsSecurityIssuePassword,
            GuiSaveIssue.confirmMismatch =>
              l10n.settingsSecurityIssueConfirm,
            GuiSaveIssue.none => null,
          });
      return;
    }
    setState(() {
      _guiSaving = true;
      _guiFieldError = null;
    });
    try {
      final password = _guiPassword.text;
      await client.updateGuiCredentials(
        user: _guiUser.text.trim(),
        password: password.isEmpty ? null : password,
      );
      await _readGuiAccess();
      if (!mounted) return;
      _guiPassword.clear();
      _guiConfirm.clear();
      setState(() => _guiObscure = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsSecuritySaved)),
      );
    } catch (e) {
      if (!mounted) return;
      await showOperationError(
        context,
        operation: l10n.settingsSecurityOpSave,
        error: e,
      );
    } finally {
      if (mounted) setState(() => _guiSaving = false);
    }
  }

  /// Removes GUI protection entirely (the recovery path for a forgotten
  /// WebGUI password — the app authenticates with its API key, which the
  /// engine accepts regardless of GUI credentials; verified). Confirms
  /// first, because after this the GUI is open to anyone on the network.
  Future<void> _removeGuiAccess() async {
    final l10n = AppLocalizations.of(context);
    final client = widget.controller.restClient;
    if (client == null || _guiSaving) return;
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.settingsSecurityRemoveTitle,
      message: l10n.settingsSecurityRemoveMessage,
      confirm: l10n.settingsSecurityRemoveConfirm,
      isDangerous: true,
    );
    if (!confirmed || !mounted) return;
    setState(() => _guiSaving = true);
    try {
      await client.updateGuiCredentials(user: '', password: '');
      await _readGuiAccess();
      if (!mounted) return;
      _guiPassword.clear();
      _guiConfirm.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.settingsSecurityRemoved)),
      );
    } catch (e) {
      if (!mounted) return;
      await showOperationError(
        context,
        operation: l10n.settingsSecurityOpRemove,
        error: e,
      );
    } finally {
      if (mounted) setState(() => _guiSaving = false);
    }
  }

  Widget _buildSecurityRow(ThemeData theme, AppLocalizations l10n) {
    final client = widget.controller.restClient;
    if (_guiError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsSecurityStateError(_guiError!),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _readGuiAccess,
            child: Text(l10n.settingsRetry),
          ),
        ],
      );
    }
    final enabled = _guiAccess?.authEnabled ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsSecurityExplainer,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const AppIcon(AppIcons.shield),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                client == null
                    ? l10n.settingsSecurityEngineOff
                    : enabled
                        ? l10n.settingsSecurityStatusOn(_guiAccess!.user)
                        : l10n.settingsSecurityStatusOff,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
        if (client != null) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _guiUser,
            enabled: !_guiSaving,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username],
            decoration: InputDecoration(
              labelText: l10n.settingsSecurityUsername,
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _guiPassword,
            enabled: !_guiSaving,
            obscureText: _guiObscure,
            autocorrect: false,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: enabled
                  ? l10n.settingsSecurityPasswordKeep
                  : l10n.settingsSecurityPassword,
              isDense: true,
              suffixIcon: IconButton(
                icon: AppIcon(_guiObscure ? AppIcons.eyeOff : AppIcons.eye),
                onPressed: () => setState(() => _guiObscure = !_guiObscure),
              ),
            ),
          ),
          if (guiSaveSendsPassword(
            authEnabled: enabled,
            password: _guiPassword.text,
          )) ...[
            const SizedBox(height: 8),
            TextField(
              controller: _guiConfirm,
              enabled: !_guiSaving,
              obscureText: _guiObscure,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              decoration: InputDecoration(
                labelText: l10n.settingsSecurityConfirm,
                isDense: true,
              ),
            ),
          ],
          if (_guiFieldError != null) ...[
            const SizedBox(height: 8),
            Text(
              _guiFieldError!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _guiSaving ? null : _saveGuiAccess,
                  icon: const AppIcon(AppIcons.save),
                  label: Text(l10n.settingsSecuritySave),
                ),
              ),
              if (enabled) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _guiSaving ? null : _removeGuiAccess,
                    icon: const AppIcon(AppIcons.delete),
                    label: Text(l10n.settingsSecurityRemove),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildBackupRow(ThemeData theme, AppLocalizations l10n) {
    final hasConfig = widget.controller.bootstrapInfo?.configExists ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsBackupExplainer,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (_backupMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _backupMessage!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _backupBusy || !hasConfig ? null : _exportBackup,
              icon: const AppIcon(AppIcons.upload),
              label: Text(_backupBusy
                  ? l10n.settingsWorking
                  : l10n.settingsExportButton),
            ),
            OutlinedButton.icon(
              onPressed: _backupBusy ? null : _importBackup,
              icon: const AppIcon(AppIcons.import),
              label: Text(_backupBusy
                  ? l10n.settingsWorking
                  : l10n.settingsImportButton),
            ),
          ],
        ),
        if (!hasConfig) ...[
          const SizedBox(height: 8),
          Text(
            l10n.settingsNothingToExport,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ],
    );
  }

  // ------------------------------------------------- existing M2/M3 rows

  Widget _buildStorageRow(ThemeData theme, AppLocalizations l10n) {
    if (_storageError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsStorageStateError(_storageError!),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _readStorageState,
            child: Text(l10n.settingsRetry),
          ),
        ],
      );
    }
    final granted = _storageGranted;
    final (label, color) = switch (granted) {
      null => (l10n.settingsReading, theme.colorScheme.outline),
      true => (
          l10n.settingsStorageGranted,
          Colors.green.shade700,
        ),
      false => (
          l10n.settingsStorageNotGranted,
          theme.colorScheme.error,
        ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(AppIcons.folders, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
          ],
        ),
        if (_appStorageDir != null) ...[
          const SizedBox(height: 8),
          _KeyValue(
              label: l10n.settingsAppStorageLabel,
              value: _appStorageDir!,
              mono: true),
        ],
        const SizedBox(height: 8),
        if (granted == false)
          FilledButton.tonal(
            onPressed: _requestStorageAccess,
            child: Text(l10n.settingsGrantStorage),
          ),
      ],
    );
  }

  Widget _buildPermissionRow(ThemeData theme, AppLocalizations l10n) {
    final info = _permissionInfo;
    if (_permissionError != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.settingsPermissionStateError(_permissionError!),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.error),
          ),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: _readPermissionState,
            child: Text(l10n.settingsRetry),
          ),
        ],
      );
    }
    final (label, color) = switch (info) {
      null => (l10n.settingsReading, theme.colorScheme.outline),
      _ when info.sdkInt < 33 => (
          l10n.settingsPermissionGrantedPre33(info.sdkInt),
          Colors.green.shade700,
        ),
      _ when info.granted == true => (
          l10n.settingsPermissionGranted,
          Colors.green.shade700,
        ),
      _ when info.granted == false && info.asked => (
          l10n.settingsPermissionDenied,
          theme.colorScheme.error,
        ),
      _ when info.error != null => (
          l10n.settingsPermissionAskFailed(info.error!),
          theme.colorScheme.error,
        ),
      _ => (l10n.settingsPermissionNotAsked, theme.colorScheme.outline),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(AppIcons.notifications, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(
              child: Text(label, style: theme.textTheme.bodyMedium),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton.tonal(
          onPressed: _requesting ? null : _requestPermission,
          child: Text(_requesting
              ? l10n.settingsAsking
              : l10n.settingsAskForPermission),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({
    required this.label,
    required this.value,
    this.mono = false,
    this.copyable = false,
  });

  final String label;
  final String value;
  final bool mono;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: theme.textTheme.labelMedium),
          ),
          Expanded(
            child: Text(
              value,
              style: mono
                  ? theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')
                  : theme.textTheme.bodyMedium,
            ),
          ),
          if (copyable)
            IconButton(
              tooltip: AppLocalizations.of(context).settingsCopyTooltip(label),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                      content: Text(
                          AppLocalizations.of(context).settingsCopied(label))),
                );
              },
              icon: const AppIcon(AppIcons.copy, size: 18),
            ),
        ],
      ),
    );
  }
}

/// Appearance controls (decisions D23/D24): Theme mode, color palette for the
/// effective brightness, and the launcher icon finish.
class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({required this.appearance});

  final AppearanceController appearance;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: appearance,
      builder: (context, _) {
        final effectiveDark = switch (appearance.mode) {
          ThemeModePref.dark => true,
          ThemeModePref.light => false,
          ThemeModePref.system =>
            MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        final palettes = effectiveDark ? kDarkPalettes : kLightPalettes;
        final selectedId = effectiveDark
            ? appearance.darkPaletteId
            : appearance.lightPaletteId;
        return _Section(
          title: l10n.settingsAppearanceTitle,
          children: [
            DropdownButtonFormField<ThemeModePref>(
              key: const ValueKey('appearance-theme'),
              initialValue: appearance.mode,
              decoration: InputDecoration(
                labelText: l10n.settingsThemeLabel,
              ),
              items: [
                DropdownMenuItem(
                    value: ThemeModePref.system,
                    child: Text(l10n.settingsThemeFollowSystem)),
                DropdownMenuItem(
                    value: ThemeModePref.light,
                    child: Text(l10n.settingsThemeLight)),
                DropdownMenuItem(
                    value: ThemeModePref.dark,
                    child: Text(l10n.settingsThemeDark)),
              ],
              onChanged: (mode) {
                if (mode != null) appearance.setMode(mode);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const ValueKey('appearance-colors'),
              initialValue: selectedId,
              decoration: InputDecoration(
                labelText: effectiveDark
                    ? l10n.settingsColorsDark
                    : l10n.settingsColorsLight,
                helperText: effectiveDark
                    ? l10n.settingsColorsHelperDark
                    : l10n.settingsColorsHelperLight,
              ),
              items: [
                for (final p in palettes)
                  DropdownMenuItem(value: p.id, child: Text(p.label)),
              ],
              onChanged: (id) {
                if (id == null) return;
                if (effectiveDark) {
                  appearance.setDarkPalette(id);
                } else {
                  appearance.setLightPalette(id);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: const ValueKey('appearance-launcher'),
              initialValue: appearance.launcherIcon,
              decoration: InputDecoration(
                labelText: l10n.settingsLauncherLabel,
                helperText: l10n.settingsLauncherHelper,
              ),
              items: [
                DropdownMenuItem(
                    value: 'dark', child: Text(l10n.settingsThemeDark)),
                DropdownMenuItem(
                    value: 'light', child: Text(l10n.settingsThemeLight)),
              ],
              onChanged: (variant) {
                if (variant == null) return;
                appearance.setLauncherIcon(variant);
                LauncherIconBridge.apply(variant);
              },
            ),
            const SizedBox(height: 12),
            // v1.10.0 (WS3): user-facing layout-direction toggle. system
            // follows the app language; the explicit picks wrap the whole
            // shell in a fixed Directionality (main.dart builder).
            DropdownButtonFormField<LayoutDirectionPref>(
              key: const ValueKey('appearance-layout-direction'),
              initialValue: appearance.layoutDirection,
              decoration: InputDecoration(
                labelText: l10n.settingsLayoutDirectionLabel,
                helperText: l10n.settingsLayoutDirectionHelper,
              ),
              items: [
                DropdownMenuItem(
                    value: LayoutDirectionPref.system,
                    child: Text(l10n.settingsLayoutDirectionSystem)),
                DropdownMenuItem(
                    value: LayoutDirectionPref.ltr,
                    child: Text(l10n.settingsLayoutDirectionLtr)),
                DropdownMenuItem(
                    value: LayoutDirectionPref.rtl,
                    child: Text(l10n.settingsLayoutDirectionRtl)),
              ],
              onChanged: (dir) {
                if (dir != null) appearance.setLayoutDirection(dir);
              },
            ),
            const SizedBox(height: 8),
            Text(
              l10n.settingsAppearanceNote,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        );
      });
    }
  }

/// Fallback KV store for the (test-only) case where no real sync-prefs
/// controller was provided: reads return null → defaults apply, writes are
/// discarded.
class _NullStore implements AppearanceStore {
  @override
  int? readInt(String key) => null;
  @override
  String? readString(String key) => null;
  @override
  Future<void> writeInt(String key, int value) async {}
  @override
  Future<void> writeString(String key, String value) async {}
}

/// v1.10.0 (WS4/WS5): app language + the custom language-maps manager.
/// Hidden when no [LanguageController] was provided (bare tests).
class _LanguageSection extends StatelessWidget {
  const _LanguageSection({required this.language, required this.maps});

  final LanguageController language;
  final LanguageMapStore maps;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([language, maps]),
      builder: (context, _) {
        return _Section(
          title: l10n.settingsLanguageSectionTitle,
          children: [
            DropdownButtonFormField<LanguagePref>(
              key: const ValueKey('language-pref'),
              initialValue: language.pref,
              decoration: InputDecoration(
                labelText: l10n.settingsLanguageLabel,
                helperText: l10n.settingsLanguageHelper,
              ),
              items: [
                DropdownMenuItem(
                    value: LanguagePref.system,
                    child: Text(l10n.settingsLanguageSystem)),
                DropdownMenuItem(
                    value: LanguagePref.english,
                    child: Text(l10n.settingsLanguageEnglish)),
                DropdownMenuItem(
                    value: LanguagePref.persian,
                    child: Text(l10n.settingsLanguagePersian)),
              ],
              onChanged: (pref) {
                if (pref != null) language.setPref(pref);
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const ValueKey('language-maps-open'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LanguageMapsScreen(maps: maps),
                  ),
                ),
                icon: const AppIcon(AppIcons.global, size: 18),
                label: Text(l10n.settingsLanguageMapsRow),
              ),
            ),
            Text(
              l10n.settingsLanguageMapsHelper,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        );
      },
    );
  }
}

/// One switch row for the always-on card (v1.11.0, WS-A) — same visual
/// contract as the Syncthing settings switch rows: icon, label, hint, and
/// an immediate write-through switch.
class _SettingsSwitchRow extends StatelessWidget {
  const _SettingsSwitchRow({
    required this.icon,
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  // HugeIcons glyphs are path data (List<List<dynamic>>), not IconData —
  // the AppIcon widget renders them. Same type as the AppIcons catalog.
  final List<List<dynamic>> icon;
  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 28, bottom: 6),
          child: Text(
            hint,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}


/// v1.18.0: the app lock toggle (device-credential gate). Enabling runs
/// one live credential check — the toggle only sticks when the prompt
/// actually succeeded, so a device without a screen lock can never arm a
/// gate that would then lock its owner out.
class _AppLockRow extends StatefulWidget {
  const _AppLockRow({required this.controller});

  final AppLockController controller;

  @override
  State<_AppLockRow> createState() => _AppLockRowState();
}

class _AppLockRowState extends State<_AppLockRow> {
  bool? _deviceSecured; // null = probe in flight

  @override
  void initState() {
    super.initState();
    widget.controller.authenticator.canAuthenticate().then((ok) {
      if (mounted) setState(() => _deviceSecured = ok);
    });
  }

  Future<void> _toggle(bool value) async {
    final l10n = AppLocalizations.of(context);
    final controller = widget.controller;
    if (value) {
      // Prove the credential works BEFORE the gate is armed.
      final ok =
          await controller.authenticator.authenticate(
        l10n.appLockAuthReason,
      );
      if (!ok || !mounted) return;
    }
    await controller.setEnabled(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final unsecured = _deviceSecured == false;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(l10n.appLockToggleTitle),
      subtitle: Text(
        unsecured ? l10n.appLockNoScreenLock : l10n.appLockToggleHelper,
      ),
      value: widget.controller.enabled,
      onChanged: unsecured ? null : (v) => unawaited(_toggle(v)),
    );
  }
}
