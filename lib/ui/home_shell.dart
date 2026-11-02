/// Syncthing Flow — app shell (v1.7.0).
///
/// The bottom navigation bar is BACK (build-12 style, four options) with one
/// deliberate difference: it has NO background of its own. The bar sits
/// directly on the scaffold background so the whole screen — including the
/// area behind the Android system navigation bar — reads as one flush color;
/// only the icons (and labels) are visible.
///
/// Tabs live in an [IndexedStack], so each tab keeps its scroll position and
/// its controllers (owned by the shell's parent) keep refreshing while
/// another tab is shown. Recent activity, QR and connection details are
/// bottom sheets inside Home itself.
library;

import 'package:flutter/material.dart';

import '../engine/dashboard_controller.dart';
import '../engine/engine_controller.dart';
import '../engine/engine_state.dart';
import '../engine/files_controller.dart';
import '../engine/sync_config_controller.dart';
import '../l10n/app_localizations.dart';
import '../i18n/flow_localizations.dart' show LanguageController;
import '../i18n/language_map.dart';
import '../security/app_lock.dart';
import '../storage/storage_bridge.dart';
import 'app_icon.dart';
import 'devices_screen.dart';
import 'folders_screen.dart';
import 'settings_screen.dart';
import 'status_screen.dart';
import 'theme.dart';
import '../storage/sync_prefs.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.appearance,
    required this.syncPrefs,
    required this.engine,
    required this.dashboard,
    required this.config,
    required this.files,
    this.language,
    this.languageMaps,
    this.appLock,
  });

  final AppearanceController appearance;
  final SyncPrefsController syncPrefs;
  final EngineController engine;
  final DashboardController dashboard;
  final SyncConfigController config;
  final FilesController files;

  /// v1.10.0 (WS4/WS5): language prefs + installed maps; null in some tests
  /// (the Settings Language section hides then).
  final LanguageController? language;
  final LanguageMapStore? languageMaps;

  /// v1.18.1 (regression found on v1.18.0+31): the app-lock controller
  /// handed to the Settings screen. v1.18.0 shipped the parameter on
  /// SettingsScreen but never wired it through the shell — the
  /// "Require screen unlock" row silently never rendered on device.
  final AppLockController? appLock;

  @override
  State<HomeShell> createState() => HomeShellState();
}

class HomeShellState extends State<HomeShell> {
  final StorageBridge _storage = StorageBridge();
  int _tab = 0;

  /// v1.15.0: launcher shortcuts (Add folder) land on the Folders tab so
  /// dismissing the form sheet reveals the folder list, not a stray tab.
  void jumpToTab(int index) => setState(() => _tab = index.clamp(0, 3));

  bool get _engineActive =>
      widget.engine.engineState.status == EngineStatus.active;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.engine, widget.appearance]),
      builder: (context, _) {
        return Scaffold(
          body: IndexedStack(
            index: _tab,
            children: [
              StatusScreen(
                controller: widget.engine,
                dashboard: widget.dashboard,
                // v1.9.0 fix: the living mark must follow the active palette
                // (defect: the living mark was supposed to follow the theme
                // palette but never changed). StatusScreen's palette
                // parameter was left null here, so the mark permanently
                // rendered the Flow fallback ink regardless of the Colors
                // dropdown. The controller already rebuilds on appearance
                // changes — only this last hop was missing.
                palette: Theme.of(context).brightness == Brightness.dark
                    ? widget.appearance.darkPalette
                    : widget.appearance.lightPalette,
              ),
              FoldersScreen(
                config: widget.config,
                storage: _storage,
                filesController: widget.files,
                dashboard: widget.dashboard,
                engineActive: _engineActive,
                restReady: widget.engine.restClient != null,
                syncPrefs: widget.syncPrefs,
                appearance: widget.appearance,
              ),
              DevicesScreen(
                config: widget.config,
                storage: _storage,
                dashboard: widget.dashboard,
                engineActive: _engineActive,
                restReady: widget.engine.restClient != null,
                appearance: widget.appearance,
              ),
              SettingsScreen(
                controller: widget.engine,
                dashboard: widget.dashboard,
                appearance: widget.appearance,
                config: widget.config,
                syncPrefs: widget.syncPrefs,
                language: widget.language,
                languageMaps: widget.languageMaps,
                appLock: widget.appLock,
                // v1.11.1: IndexedStack keeps every tab mounted, so the
                // settings screen must know when it becomes visible to
                // re-read its native status tiles (permission, storage,
                // battery, Web GUI, background prefs) instead of showing
                // values captured at app cold start.
                isCurrentTab: _tab == 3,
              ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (index) => setState(() => _tab = index),
            destinations: [
              NavigationDestination(
                icon: const AppIcon(AppIcons.home),
                label: AppLocalizations.of(context).navHome,
              ),
              NavigationDestination(
                icon: const AppIcon(AppIcons.folders),
                label: AppLocalizations.of(context).navFolders,
              ),
              NavigationDestination(
                icon: const AppIcon(AppIcons.devices),
                label: AppLocalizations.of(context).navDevices,
              ),
              NavigationDestination(
                icon: const AppIcon(AppIcons.settings),
                label: AppLocalizations.of(context).navSettings,
              ),
            ],
          ),
        );
      },
    );
  }
}
