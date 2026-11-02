/// Folders management screen (M3 → v1.6.0): list, add (SAF picker), edit,
/// share, pause, remove, and accept incoming folder offers.
///
/// v1.6.0: every card is FULL-FEATURED — live status (up to date / syncing /
/// scanning / paused / errors), size, file count and the sync progress bar,
/// fed by the live DashboardController snapshot (the listing that used to be
/// on the old Home dashboard panel).
///
/// Every mutating action posts to the engine's verified config REST API and
/// re-reads state afterwards; destructive actions (remove, ignore offer)
/// require explicit confirmation. No fake success: failures surface the
/// engine's verbatim error text.
library;

import 'package:flutter/material.dart';

import '../engine/dashboard_controller.dart';
import '../engine/device_id.dart';
import '../engine/files_controller.dart';
import '../engine/sync_config_controller.dart';
import '../engine/sync_models.dart';
import '../l10n/app_localizations.dart';
import '../storage/storage_bridge.dart';
import '../storage/sync_prefs.dart';
import 'common.dart';
import 'folder_detail_screen.dart';
import 'folder_visuals.dart';
import 'brand_mark.dart';
import 'theme.dart';
import 'status_screen.dart' show humanBytes;
import 'app_icon.dart';

/// Initial share-list selection for the folder form (v1.9.0).
///
/// Official-behavior share-back: when ACCEPTING a folder offer and auto
/// share-back is on (the default), the offering device is pre-checked so the
/// accepted folder is immediately shared back to whoever offered it — the
/// exact behavior the v1.8.x form lacked (it started empty, so accepting
/// without manually ticking the offerer created an unshared folder). Edits
/// prefill from the folder's existing share list (minus self, which the
/// engine always re-adds — verified M3).
Set<String> initialFolderShareSelection({
  required FolderConfig? existing,
  required PendingFolderOffer? offer,
  required String? selfDeviceId,
  required bool autoShareBack,
}) {
  final selection = <String>{};
  if (existing != null) selection.addAll(existing.deviceIds);
  if (existing == null && offer != null && autoShareBack) {
    selection.add(offer.offeredByDeviceId);
  }
  if (selfDeviceId != null) selection.remove(selfDeviceId);
  return selection;
}

class FoldersScreen extends StatefulWidget {
  const FoldersScreen({
    super.key,
    required this.config,
    required this.storage,
    required this.filesController,
    this.dashboard,
    this.engineActive = true,
    this.restReady = true,
    this.syncPrefs,
    this.appearance,
  });

  final SyncConfigController config;
  final StorageBridge storage;

  /// M5: shared file-browser controller — tapping a folder opens the folder
  /// detail screen, which browses files through it.
  final FilesController filesController;

  /// Live dashboard snapshot feeding the folder cards' status / size /
  /// file-count / progress. Null in some tests; cards then show config-only
  /// content (NO DATA badge) instead of inventing values.
  final DashboardController? dashboard;

  /// Engine liveness flags from the status controller; management actions
  /// are disabled while the engine is not ACTIVE + authenticated.
  final bool engineActive;
  final bool restReady;

  /// v1.9.0: sync behavior prefs (auto share-back). Null in tests — the
  /// default (share back, official behavior) then applies.
  final SyncPrefsController? syncPrefs;

  /// v1.9.0: appearance controller so the empty-state watermark follows the
  /// selected palette (same living-mark fix as the hero mark). Null falls
  /// back to the Flow ink for the resolved brightness.
  final AppearanceController? appearance;

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen>
    with WidgetsBindingObserver {
  bool _storageAccess = true;
  bool _storageChecked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshStorageAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // v1.11.2: the user grants storage in the system settings page and
    // comes back — the state read that ran while they were away is stale
    // by definition, so re-read on resume. This is the same heal the
    // settings screen already had; the folders screen was the one screen
    // still missing it (regression on v1.11.1+20: the Add-folder
    // permission dialog replayed once after a successful grant).
    if (state == AppLifecycleState.resumed) {
      _refreshStorageAccess();
    }
  }

  /// v1.11.2: returns the currently-observed grant state so callers can
  /// use this directly as a [recheckUntil] probe.
  Future<bool> _refreshStorageAccess() async {
    try {
      final granted = await widget.storage.hasStorageAccess();
      if (!mounted) return false;
      setState(() {
        _storageAccess = granted;
        _storageChecked = true;
      });
      return granted;
    } catch (_) {
      if (!mounted) return false;
      setState(() => _storageChecked = true);
      return false;
    }
  }

  bool get _canManage => widget.engineActive && widget.restReady;

  /// v1.9.0: the empty-state watermark follows the selected palette (same
  /// living-mark rule as the hero). Falls back to the Flow ink for the
  /// resolved brightness when no appearance controller is wired (tests).
  RingPalette _watermarkPalette(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final appearance = widget.appearance;
    return ringPaletteFor(dark
        ? (appearance?.darkPalette ?? paletteById('flow', Brightness.dark))
        : (appearance?.lightPalette ?? paletteById('flow', Brightness.light)));
  }

  void _showDisabledHint() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).folderStartEngineHint,
        ),
      ),
    );
  }

  Future<void> _grantStorageAccess() async {
    final l10n = AppLocalizations.of(context);
    try {
      final result = await widget.storage.requestStorageAccess();
      if (!mounted) return;
      if (result.error != null) {
        await showOperationError(
          context,
          operation: l10n.folderOpGrantStorageAccess,
          error: result.error,
        );
        if (!mounted) return;
      }
      if (result.granted == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              l10n.folderAllFilesAccessHint,
            ),
          ),
        );
        // A system page was opened — the user grants there and returns an
        // unknown number of seconds later. Poll until the grant is
        // observed or the bounded schedule is exhausted (v1.11.2); the
        // resume observer re-runs the same probe regardless.
        await recheckUntil(_refreshStorageAccess);
      }
    } catch (e) {
      if (!mounted) return;
      await showOperationError(
          context, operation: l10n.folderOpGrantStorageAccess, error: e);
    }
    await _refreshStorageAccess();
  }

  Future<void> _openAddSheet({PendingFolderOffer? offer}) async {
    if (!_canManage) {
      _showDisabledHint();
      return;
    }
    if (!_storageAccess && _storageChecked) {
      // v1.11.2: the cached flag is exactly what replayed the dialog — the
      // user had already granted in system settings, but the screen never
      // re-read (the trailing refresh in _grantStorageAccess ran while the
      // user was still away). Re-check FRESH at the decision point; the
      // dialog must only appear when the CURRENT answer is still "no".
      final grantedNow = await _refreshStorageAccess();
      if (!mounted) return;
      if (!grantedNow) {
        final l10n = AppLocalizations.of(context);
        final proceed = await confirmDestructiveAction(
          context,
          title: l10n.folderStorageDialogTitle,
          message: l10n.folderStorageDialogMessage,
          confirm: l10n.folderOpenSettings,
          isDangerous: false,
        );
        if (proceed) {
          await _grantStorageAccess();
          if (!mounted || !_storageAccess) return;
        }
      }
    }
    if (!mounted) return;
    await showFolderForm(
      context,
      config: widget.config,
      storage: widget.storage,
      offer: offer,
      autoShareBack: widget.syncPrefs?.autoShareBack ?? true,
    );
    await _refreshStorageAccess();
  }

  Future<void> _openEditSheet(FolderConfig folder) async {
    if (!_canManage) {
      _showDisabledHint();
      return;
    }
    await showFolderForm(
      context,
      config: widget.config,
      storage: widget.storage,
      existing: folder,
    );
  }

  /// M5 UX: tapping a folder now opens its detail (sync state + file
  /// browser + per-file detail) instead of the edit form; editing keeps its
  /// explicit button (no dedicated Files tab).
  void _openDetail(FolderConfig folder) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FolderDetailScreen(
          folderId: folder.id,
          controller: widget.filesController,
          config: widget.config,
          storage: widget.storage,
          engineActive: widget.engineActive,
          restReady: widget.restReady,
        ),
      ),
    );
  }

  Future<void> _removeFolder(FolderConfig folder) async {
    if (!_canManage) {
      _showDisabledHint();
      return;
    }
    final title = folder.label.isEmpty ? folder.id : folder.label;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.folderRemoveConfirmTitle(title),
      message: l10n.folderRemoveConfirmMessage(folder.path),
      confirm: l10n.folderConfirmRemove,
    );
    if (!confirmed) return;
    final result = await widget.config.deleteFolder(folder.id);
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.folderOpRemove, error: result.error);
    }
  }

  Future<void> _togglePause(FolderConfig folder) async {
    if (!_canManage) {
      _showDisabledHint();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final result = await widget.config.updateFolder(
      FolderConfig(
        id: folder.id,
        label: folder.label,
        path: folder.path,
        type: folder.type,
        paused: !folder.paused,
        deviceIds: folder.deviceIds,
        rescanIntervalS: folder.rescanIntervalS,
        fsWatcherEnabled: folder.fsWatcherEnabled,
      ),
    );
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.folderOpUpdate, error: result.error);
    }
  }

  Future<void> _dismissOffer(PendingFolderOffer offer) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.folderIgnoreOfferTitle,
      message: l10n.folderIgnoreOfferMessage(
        offer.label.isEmpty ? offer.folderId : offer.label,
      ),
      confirm: l10n.folderIgnore,
    );
    if (!confirmed) return;
    final result = await widget.config.dismissPendingFolder(offer);
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.folderOpIgnoreOffer, error: result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(l10n.folderTitle, style: theme.textTheme.titleLarge),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _canManage ? () => _openAddSheet() : _showDisabledHint,
        icon: const AppIcon(AppIcons.folderPlus),
        label: Text(l10n.folderAddButton),
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          widget.config,
          if (widget.dashboard != null) widget.dashboard,
        ]),
        builder: (context, _) {
          final config = widget.config;
          final folders = config.folders;
          final offers = config.pendingFolders;
          final snapshot = widget.dashboard?.snapshot;
          final l10n = AppLocalizations.of(context);

          if (config.loadError != null && folders.isEmpty) {
            return _CenteredHint(
              icon: AppIcons.cloudOff,
              title: l10n.folderLoadErrorTitle,
              detail: config.loadError!,
            );
          }
          if (folders.isEmpty && offers.isEmpty) {
            return _EmptyFoldersHint(
              palette: _watermarkPalette(context),
              detail: _canManage
                  ? l10n.folderEmptyHintManage
                  : l10n.folderEmptyHintStartEngine,
            );
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
            children: [
              if (offers.isNotEmpty) ...[
                SectionHeader(
                  l10n.folderOffersHeader,
                  trailing: Badge(
                    label: Text('${offers.length}'),
                    backgroundColor: theme.colorScheme.tertiary,
                  ),
                ),
                for (final offer in offers)
                  _OfferCard(
                    offer: offer,
                    onAccept: () => _openAddSheet(offer: offer),
                    onDismiss: () => _dismissOffer(offer),
                  ),
              ],
              SectionHeader(
                l10n.folderSyncingHeader,
                trailing: folders.isEmpty
                    ? null
                    : Text(
                        '${folders.length}',
                        style: theme.textTheme.labelLarge,
                      ),
              ),
              if (folders.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(l10n.folderNoneConfigured),
                ),
              for (final folder in folders)
                _FolderCard(
                  folder: folder,
                  status: snapshot?.folderStatuses[folder.id],
                  statusError: snapshot?.folderErrors[folder.id],
                  localDeviceId: config.localDeviceId ?? '',
                  deviceName: (String id) => config.devices
                      .where((d) => d.deviceId == id)
                      .map((d) => d.name.isEmpty ? '${id.substring(0, 7)}…' : d.name)
                      .join(', '),
                  onOpenDetail: () => _openDetail(folder),
                  onEdit: () => _openEditSheet(folder),
                  onRemove: () => _removeFolder(folder),
                  onTogglePause: () => _togglePause(folder),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Empty-state watermark (v1.9.0): the hint text plus a faint brand mark —
/// identity without crowding the working screens.
class _EmptyFoldersHint extends StatelessWidget {
  const _EmptyFoldersHint({required this.palette, required this.detail});

  final RingPalette palette;

  final String detail;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandMark(
                palette: palette,
                size: 160,
                opacity: 0.08,
              ),
              const SizedBox(height: 8),
              Text(AppLocalizations.of(context).folderEmptyTitle,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.outline,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenteredHint extends StatelessWidget {
  const _CenteredHint({required this.icon, required this.title, required this.detail});

  final List<List<dynamic>> icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: 48, color: theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              detail,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.onAccept, required this.onDismiss});

  final PendingFolderOffer offer;
  final VoidCallback onAccept;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final title = offer.label.isEmpty ? offer.folderId : offer.label;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(AppIcons.inbox, size: 20, color: theme.colorScheme.tertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    // gen-l10n orders method parameters alphabetically:
                    // id, title.
                    l10n.folderOfferCardTitle(offer.folderId, title),
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            // 'receive-encrypted' is the engine's raw folder flag — kept
            // verbatim (spec DO-NOT-EXTRACT rule 2).
            Text(
              l10n.folderOfferedBy(offer.offeredByDeviceId.substring(0, 7)) +
                  (offer.receiveEncrypted ? ' · receive-encrypted' : ''),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                    onPressed: onDismiss, child: Text(l10n.folderIgnore)),
                const SizedBox(width: 4),
                FilledButton(
                    onPressed: onAccept, child: Text(l10n.folderAccept)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderCard extends StatelessWidget {
  const _FolderCard({
    required this.folder,
    required this.localDeviceId,
    required this.deviceName,
    required this.onOpenDetail,
    required this.onEdit,
    required this.onRemove,
    required this.onTogglePause,
    this.status,
    this.statusError,
  });

  final FolderConfig folder;
  final String localDeviceId;
  final String Function(String deviceId) deviceName;
  final VoidCallback onOpenDetail;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onTogglePause;

  /// Live engine state for this folder (null = not read yet → NO DATA).
  final FolderStatus? status;
  final String? statusError;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final shared = folder.sharedWith(localDeviceId);
    // 'sendonly'/'receiveonly' are the engine's raw type values (not
    // translated); the human labels below are.
    final typeLabel = switch (folder.type) {
      'sendonly' => l10n.folderTypeSendOnly,
      'receiveonly' => l10n.folderTypeReceiveOnly,
      _ => l10n.folderTypeSendReceive,
    };
    final s = status;
    final (stateLabel, stateColor) = folderStateVisual(
      status: s,
      paused: folder.paused,
      error: statusError,
      l10n: l10n,
    );
    final progress = folderShowsProgress(s) ? folderProgress(s) : null;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onOpenDetail,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 6, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      folder.label.isEmpty ? folder.id : folder.label,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (s != null && s.pullErrors > 0)
                    MiniBadge(
                      label: l10n.folderPullErrorsBadge(s.pullErrors),
                      color: theme.colorScheme.error,
                    ),
                  const SizedBox(width: 6),
                  MiniBadge(label: stateLabel, color: stateColor),
                ],
              ),
              const SizedBox(height: 2),
              if (s != null)
                Text(
                  // v1.8.0 rich line: "X of Y" bytes while
                  // anything is outstanding, plain total when up to date,
                  // plus the n/N file count.
                  [
                    if (s.needBytes > 0)
                      l10n.folderBytesOf(
                        humanBytes(s.globalBytes - s.needBytes),
                        humanBytes(s.globalBytes),
                      )
                    else
                      humanBytes(s.globalBytes),
                    // n/N derived from the global/need counts — the same
                    // identity as the byte progress, independent of whether
                    // the engine populated inSyncFiles on this read.
                    // v1.8.1: grouped form — thousands-grouped "1,024 / 2,048
                    // files". gen-l10n orders method parameters
                    // alphabetically: count, done, total.
                    l10n.folderFilesCount(
                      s.globalFiles,
                      groupThousands(s.globalFiles - s.needFiles),
                      groupThousands(s.globalFiles),
                    ),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
              Text(
                folder.path,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(
                [
                  typeLabel,
                  if (folder.paused) l10n.folderPausedLabel,
                  if (shared.isEmpty) l10n.folderNotShared,
                  if (shared.isNotEmpty)
                    l10n.folderSharedWith(shared.map(deviceName).join(', ')),
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: folder.paused
                      ? theme.colorScheme.outline
                      : theme.colorScheme.primary,
                ),
              ),
              if (progress != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${(progress * 100).round()}%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
              if (statusError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Read failed: $statusError',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l10n.folderTooltipEdit,
                      onPressed: onEdit,
                      icon: const AppIcon(AppIcons.edit),
                    ),
                    IconButton(
                      tooltip: folder.paused
                          ? l10n.folderTooltipResume
                          : l10n.folderTooltipPause,
                      onPressed: onTogglePause,
                      icon: AppIcon(
                          folder.paused ? AppIcons.play : AppIcons.pause),
                    ),
                    IconButton(
                      tooltip: l10n.folderTooltipRemove,
                      onPressed: onRemove,
                      icon: const AppIcon(AppIcons.delete),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Create/edit folder form. Path picking is SAF-first with an app-storage
/// shortcut; the path is FIXED after creation (editing the engine's path for
/// an existing folder risks desync with peers, so the form locks it and
/// explains why).
class _FolderFormSheet extends StatefulWidget {
  const _FolderFormSheet({
    required this.config,
    required this.storage,
    this.existing,
    this.offer,
    this.autoShareBack = true,
  });

  final SyncConfigController config;
  final StorageBridge storage;
  final FolderConfig? existing;
  final PendingFolderOffer? offer;

  /// v1.9.0 share-back: when accepting an offer with this on (default), the
  /// offering device starts pre-checked in the share list.
  final bool autoShareBack;

  @override
  State<_FolderFormSheet> createState() => _FolderFormSheetState();
}

class _FolderFormSheetState extends State<_FolderFormSheet> {
  late final TextEditingController _label;
  late final TextEditingController _id;
  late final TextEditingController _path;
  late String _type;
  late bool _watcher;

  // v1.14.0: file versioning ('' = off). The param field's meaning depends
  // on the type (keep count / days / days / command); staggered is entered
  // in DAYS and converted to the engine's seconds on save.
  late String _versioningType;
  late TextEditingController _versioningParam;

  /// Staggered maxAge values that are not a whole number of days (set by
  /// another GUI) are shown as-is; the flag marks that case so save does
  /// not multiply them again.
  bool _versioningParamIsRawSeconds = false;

  // v1.15.0: per-folder advanced options (engine contract verified 15/15 —
  // order dropdown guards the engine's silent normalize-to-random, the
  // maxConflicts field allows -1..∞ with 0 disabling conflict copies).
  late String _order;
  late bool _ignorePerms;
  late TextEditingController _maxConflicts;

  // v1.17.0: watcher rescan delay (flat float seconds, default 10) and the
  // min-free-disk pause floor ({value, unit}, default 1 %) — both live-
  // verified against the pinned v2.1.7 binary before this UI was written.
  late TextEditingController _watcherDelay;
  late TextEditingController _minDiskFree;
  late String _minDiskFreeUnit;

  /// v1.16.0 (A1): the Advanced tile opens pre-expanded only when an EDIT
  /// deviates from engine defaults (order=random, ignorePerms=false,
  /// maxConflicts=10; v1.17.0 adds delay=10 s and minDiskFree=1 %) — real
  /// state is never hidden behind a collapse.
  late final bool _advancedInitiallyExpanded;
  final Set<String> _sharedWith = {};
  String? _pathError;
  bool _picking = false;
  bool _submitting = false;
  String? _appStorageDir;

  /// Tracks whether the user hand-edited the folder ID (stops label→ID
  /// auto-suggestion once they take control).
  bool _idAuto = true;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final offer = widget.offer;
    _label = TextEditingController(text: existing?.label ?? offer?.label ?? '');
    _id = TextEditingController(text: existing?.id ?? offer?.folderId ?? '');
    _path = TextEditingController(text: existing?.path ?? '');
    // v1.11.3: a NEW folder starts with an official-style random ID (two
    // 5-char groups of the engine's unambiguous charset joined by a dash,
    // e.g. a1b2c-3d4e5) instead of an empty field — the official Web GUI
    // generates exactly such an ID when opening Add Folder. Collisions are
    // re-drawn at generation time and re-checked on submit. Accepting an
    // offer keeps the OFFERED folder ID untouched (protocol identity).
    // The prefill counts as the default taking effect, so the label→ID
    // auto-suggestion (built for the old empty-default flow) no longer
    // overwrites it; the user still owns the field via edit or regen.
    if (existing == null && offer == null) {
      _id.text = generateFolderId(taken: widget.config.folderIdExists);
      _idAuto = false;
    }
    _type = existing?.type ?? 'sendreceive';
    _watcher = existing?.fsWatcherEnabled ?? true;
    final existingVersioning = existing?.versioning;
    if (existingVersioning != null && existingVersioning.isEnabled) {
      _versioningType = existingVersioning.type;
      if (_versioningType == 'staggered') {
        final seconds = int.tryParse(existingVersioning.paramValue);
        if (seconds != null && seconds > 0 && seconds % 86400 == 0) {
          _versioningParam =
              TextEditingController(text: '${seconds ~/ 86400}');
        } else {
          // Not a whole-day multiple — surface the raw engine value and
          // keep it byte-identical on save instead of rounding it.
          _versioningParam = TextEditingController(
              text: seconds == null ? '' : '$seconds');
          _versioningParamIsRawSeconds = true;
        }
      } else {
        _versioningParam =
            TextEditingController(text: existingVersioning.paramValue);
      }
    } else {
      _versioningType = '';
      _versioningParam = TextEditingController();
    }
    // v1.15.0: advanced defaults mirror a fresh engine folder (verified:
    // order=random, maxConflicts=10). v1.17.0: delay=10 s, minDiskFree=1 %.
    _order = existing?.order ?? 'random';
    _ignorePerms = existing?.ignorePerms ?? false;
    _maxConflicts = TextEditingController(
        text: '${existing?.maxConflicts ?? 10}');
    _watcherDelay = TextEditingController(
        text: existing?.fsWatcherDelaySText ?? '10');
    _minDiskFree = TextEditingController(
        text: existing?.minDiskFreeValueText ?? '1');
    _minDiskFreeUnit = existing?.minDiskFreeUnit ?? '%';
    // v1.17.0: the collapsed tile's summary line reads the TEXT controllers
    // (maxConflicts, watcherDelay, minDiskFree) during build — without these
    // listeners a keystroke would not rebuild the sheet and the summary
    // would only refresh when some OTHER control triggered setState (the
    // exact v1.16.0 max-conflicts regression).
    _maxConflicts.addListener(_advancedTextChanged);
    _watcherDelay.addListener(_advancedTextChanged);
    _minDiskFree.addListener(_advancedTextChanged);
    _advancedInitiallyExpanded = existing != null &&
        (_order != 'random' ||
            _ignorePerms ||
            (int.tryParse(_maxConflicts.text.trim()) ?? 10) != 10 ||
            (double.tryParse(_watcherDelay.text.trim()) ?? 10.0) != 10.0 ||
            (double.tryParse(_minDiskFree.text.trim()) ?? 1.0) != 1.0 ||
            _minDiskFreeUnit != '%');
    if (existing != null) {
      _sharedWith.addAll(existing.deviceIds);
      // The local device is always a member; exclude it from the picker.
      final self = widget.config.localDeviceId;
      if (self != null) _sharedWith.remove(self);
    }
    // v1.9.0 share-back (official behavior): accepting an offer pre-checks
    // the offering device so the folder is shared back by default. The
    // selection helper centralizes the rule for unit tests.
    _sharedWith.addAll(initialFolderShareSelection(
      existing: existing,
      offer: offer,
      selfDeviceId: widget.config.localDeviceId,
      autoShareBack: widget.autoShareBack,
    ));
    widget.storage.appStorageDir().then((dir) {
      if (mounted) setState(() => _appStorageDir = dir);
    }).catchError((_) {});
  }

  /// v1.17.0: shared listener for every Advanced field the summary line
  /// renders — typing refreshes the collapsed tile's subtitle immediately.
  void _advancedTextChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _maxConflicts.removeListener(_advancedTextChanged);
    _watcherDelay.removeListener(_advancedTextChanged);
    _minDiskFree.removeListener(_advancedTextChanged);
    _label.dispose();
    _id.dispose();
    _path.dispose();
    _versioningParam.dispose();
    _maxConflicts.dispose();
    _watcherDelay.dispose();
    _minDiskFree.dispose();
    super.dispose();
  }

  /// v1.16.0 (A1): one-line summary for the collapsed tile. v1.17.0:
  /// EVERY inner setting is listed with its current value —
  /// defaults included, so the collapsed tile never hides real state (the
  /// "ignore permission (off/on)" ruling). Unknown order values (set by
  /// another GUI) render raw — never invented.
  String _advancedSummary(AppLocalizations l10n) {
    final orderLabel = switch (_order) {
      'random' => l10n.folderAdvancedSummaryOrderRandom,
      'alphabetic' => l10n.folderOrderAlphabetic,
      'newestFirst' => l10n.folderOrderNewestFirst,
      'oldestFirst' => l10n.folderOrderOldestFirst,
      'smallestFirst' => l10n.folderOrderSmallestFirst,
      'largestFirst' => l10n.folderOrderLargestFirst,
      _ => _order,
    };
    final delayText = _watcherDelay.text.trim();
    final freeText = _minDiskFree.text.trim();
    final parts = [
      l10n.folderAdvancedSummaryPullOrder(orderLabel),
      _ignorePerms
          ? l10n.folderAdvancedSummaryIgnorePermsOn
          : l10n.folderAdvancedSummaryIgnorePermsOff,
      l10n.folderAdvancedSummaryConflicts(
          int.tryParse(_maxConflicts.text.trim()) ?? 10),
      l10n.folderAdvancedSummaryWatchDelay(delayText.isEmpty ? '10' : delayText),
      l10n.folderAdvancedSummaryMinDiskFree(
          freeText.isEmpty ? '1' : freeText, _minDiskFreeUnit),
    ];
    return parts.join(' · ');
  }

  /// v1.14.0: the form's versioning selection as an engine config.
  VersioningConfig _versioningFromForm() {
    final type = _versioningType;
    if (type.isEmpty) return const VersioningConfig();
    final raw = _versioningParam.text.trim();
    if (type == 'staggered' && !_versioningParamIsRawSeconds) {
      final days = int.tryParse(raw);
      return VersioningConfig.forType(
          type, days == null || days <= 0 ? null : '${days * 86400}');
    }
    return VersioningConfig.forType(type, raw.isEmpty ? null : raw);
  }

  /// v1.14.0: form-level validation for the versioning parameter.
  String? _versioningParamIssue(AppLocalizations l10n) {
    final raw = _versioningParam.text.trim();
    switch (_versioningType) {
      case '':
      case 'external':
        return null; // external has no numeric contract; empty command = off
      case 'simple':
      case 'trashcan':
        if (raw.isEmpty) return null; // empty = engine default (honest)
        final n = int.tryParse(raw);
        if (n == null || n < 0) return l10n.folderVersioningParamInvalid;
        return null;
      case 'staggered':
        if (raw.isEmpty) return null;
        final n = int.tryParse(raw);
        if (n == null || n < 1) return l10n.folderVersioningParamInvalid;
        return null;
    }
    return null;
  }

  /// v1.15.0: form-level validation for max conflicts (empty = engine
  /// default 10; otherwise a whole number >= -1).
  String? _maxConflictsIssue(AppLocalizations l10n) {
    final raw = _maxConflicts.text.trim();
    if (raw.isEmpty) return null; // empty = engine default (honest)
    final n = int.tryParse(raw);
    if (n == null || n < -1) return l10n.folderAdvancedMaxConflictsInvalid;
    return null;
  }

  /// v1.15.0: the form's max-conflicts value (empty field = default 10).
  int _maxConflictsFromForm() => int.tryParse(_maxConflicts.text.trim()) ?? 10;

  /// v1.17.0: form-level validation for the watcher delay (empty = engine
  /// default 10 s; otherwise a number >= 0, decimals allowed — the engine
  /// stores a float, verified with 7.5).
  String? _watcherDelayIssue(AppLocalizations l10n) {
    final raw = _watcherDelay.text.trim();
    if (raw.isEmpty) return null; // empty = engine default (honest)
    final d = double.tryParse(raw);
    if (d == null || d < 0) return l10n.folderAdvancedWatchDelayInvalid;
    return null;
  }

  /// v1.17.0: the form's watcher-delay value (empty field = default 10 s).
  double _watcherDelayFromForm() =>
      double.tryParse(_watcherDelay.text.trim()) ?? 10.0;

  /// v1.17.0: form-level validation for the min-free-disk value (empty =
  /// engine default 1; otherwise a number >= 0; 0 disables the pause).
  String? _minDiskFreeIssue(AppLocalizations l10n) {
    final raw = _minDiskFree.text.trim();
    if (raw.isEmpty) return null; // empty = engine default (honest)
    final d = double.tryParse(raw);
    if (d == null || d < 0) return l10n.folderAdvancedMinDiskFreeInvalid;
    return null;
  }

  /// v1.17.0: the form's min-free-disk value (empty field = default 1).
  double _minDiskFreeFromForm() =>
      double.tryParse(_minDiskFree.text.trim()) ?? 1.0;

  Future<void> _pickWithSaf() async {
    setState(() {
      _picking = true;
      _pathError = null;
    });
    try {
      final picked = await widget.storage.pickFolder();
      if (!mounted) return;
      if (picked == null) return; // user cancelled
      setState(() {
        _path.text = picked.path;
        if (_label.text.isEmpty && picked.name.isNotEmpty) {
          _label.text = picked.name;
          if (!_isEdit && _id.text.isEmpty) {
            _id.text = suggestFolderId(picked.name);
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _pathError = e.toString());
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _useAppStorage() async {
    final dir = _appStorageDir;
    if (dir == null) return;
    final name = _label.text.trim().isEmpty ? 'syncthing' : _label.text.trim();
    setState(() {
      _path.text = '$dir/$name';
      _pathError = null;
      if (!_isEdit && _id.text.isEmpty) _id.text = suggestFolderId(name);
    });
  }

  Future<void> _submit() async {
    final config = widget.config;
    final l10n = AppLocalizations.of(context);
    final id = _id.text.trim();
    final label = _label.text.trim();
    final path = _path.text.trim();
    if (id.isEmpty) {
      setState(() => _pathError = l10n.folderErrorIdRequired);
      return;
    }
    if (path.isEmpty) {
      setState(() => _pathError = l10n.folderErrorPickLocation);
      return;
    }
    if (!_isEdit && config.folderIdExists(id)) {
      setState(() => _pathError = l10n.folderErrorIdInUse(id));
      return;
    }
    // v1.14.0: refuse an invalid versioning parameter (the field itself
    // shows the issue inline — no dialog round-trip). The failed check
    // must force a rebuild: typing alone doesn't rebuild this widget, so
    // the stale build would never paint errorText.
    if (_versioningParamIssue(l10n) != null) {
      setState(() {});
      return;
    }
    // v1.15.0: same for max conflicts. v1.17.0: and the two new fields.
    if (_maxConflictsIssue(l10n) != null ||
        _watcherDelayIssue(l10n) != null ||
        _minDiskFreeIssue(l10n) != null) {
      setState(() {});
      return;
    }
    setState(() => _submitting = true);
    final MutationResult result;
    if (_isEdit) {
      final existing = widget.existing!;
      result = await config.updateFolder(
        FolderConfig(
          id: existing.id,
          label: label,
          path: existing.path,
          type: _type,
          paused: existing.paused,
          // Engine re-adds the local device on save; send the selected
          // partners only (verified semantics).
          deviceIds: [..._sharedWith],
          rescanIntervalS: existing.rescanIntervalS,
          fsWatcherEnabled: _watcher,
          versioning: _versioningFromForm(),
          order: _order,
          ignorePerms: _ignorePerms,
          maxConflicts: _maxConflictsFromForm(),
          fsWatcherDelayS: _watcherDelayFromForm(),
          minDiskFreeValue: _minDiskFreeFromForm(),
          minDiskFreeUnit: _minDiskFreeUnit,
        ),
      );
    } else {
      result = await config.createFolder(
        FolderConfig(
          id: id,
          label: label,
          path: path,
          type: _type,
          paused: false,
          deviceIds: [..._sharedWith],
          fsWatcherEnabled: _watcher,
          versioning: _versioningFromForm(),
          order: _order,
          ignorePerms: _ignorePerms,
          maxConflicts: _maxConflictsFromForm(),
          fsWatcherDelayS: _watcherDelayFromForm(),
          minDiskFreeValue: _minDiskFreeFromForm(),
          minDiskFreeUnit: _minDiskFreeUnit,
        ),
      );
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result.isFailed) {
      await showOperationError(
        context,
        operation:
            _isEdit ? l10n.folderOpSaveFolder : l10n.folderOpCreateFolder,
        error: result.error,
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final config = widget.config;
    final offer = widget.offer;
    // v1.16.0 (A1): one-line summary for the collapsed tile; v1.17.0: it is
    // ALWAYS non-null (defaults stay visible too).
    final advancedSummary = _advancedSummary(l10n);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? l10n.folderFormEditTitle : l10n.folderFormAddTitle,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (offer != null) ...[
              const SizedBox(height: 4),
              // gen-l10n orders method parameters alphabetically:
              // device, name.
              Text(
                l10n.folderAcceptOfferNote(
                  offer.offeredByDeviceId.substring(0, 7),
                  offer.label.isEmpty ? offer.folderId : offer.label,
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
              controller: _label,
              decoration: InputDecoration(
                labelText: l10n.folderFieldLabel,
                hintText: l10n.folderFieldLabelHint,
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) {
                if (!_isEdit && _idAuto) {
                  setState(() => _id.text = suggestFolderId(v));
                }
              },
            ),
            const SizedBox(height: 12),
            TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
              controller: _id,
              enabled: !_isEdit,
              onChanged: (_) => _idAuto = false,
              decoration: InputDecoration(
                labelText: l10n.folderFieldId,
                helperText: _isEdit
                    ? l10n.folderFieldIdHelperFixed
                    : l10n.folderFieldIdHelperUnique,
                border: const OutlineInputBorder(),
                // v1.11.3: re-draw a fresh random ID. Only for NEW folders
                // without an offer — an existing folder's ID is immutable
                // and an offered folder must keep the offered ID.
                suffixIcon: (!_isEdit && widget.offer == null)
                    ? IconButton(
                        tooltip: l10n.folderIdRegenerate,
                        icon: const AppIcon(AppIcons.refresh),
                        onPressed: () {
                          setState(() {
                            _idAuto = false;
                            _id.text = generateFolderId(
                              taken: widget.config.folderIdExists,
                            );
                          });
                        },
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            if (_isEdit)
              TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
                controller: _path,
                enabled: false,
                decoration: InputDecoration(
                  labelText: l10n.folderFieldLocationFixed,
                  helperText: l10n.folderFieldLocationFixedHelper,
                  border: const OutlineInputBorder(),
                ),
              )
            else
              TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
                controller: _path,
                decoration: InputDecoration(
                  labelText: l10n.folderFieldLocation,
                  helperText: _appStorageDir == null
                      ? l10n.folderFieldLocationHelper
                      : l10n.folderAppStorageHelper(_appStorageDir!),
                  border: const OutlineInputBorder(),
                  errorText: _pathError,
                ),
              ),
            const SizedBox(height: 8),
            if (!_isEdit)
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _picking ? null : _pickWithSaf,
                    icon: _picking
                        ? const SizedBox(
                            width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const AppIcon(AppIcons.folderOpen),
                    label: Text(l10n.folderPickButton),
                  ),
                  if (_appStorageDir != null)
                    OutlinedButton.icon(
                      onPressed: _useAppStorage,
                      icon: const AppIcon(AppIcons.shield),
                      label: Text(l10n.folderUseAppStorageButton),
                    ),
                ],
              ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'sendreceive', label: Text(l10n.folderSegmentSendReceive)),
                ButtonSegment(value: 'sendonly', label: Text(l10n.folderSegmentSendOnly)),
                ButtonSegment(value: 'receiveonly', label: Text(l10n.folderSegmentReceiveOnly)),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.folderWatchTitle),
              subtitle: Text(l10n.folderWatchSubtitle),
              value: _watcher,
              onChanged: (v) => setState(() => _watcher = v),
            ),
            // ---- v1.14.0: file versioning ------------------------------
            SectionHeader(l10n.folderVersioningTitle),
            Text(
              l10n.folderVersioningHelper,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _versioningType,
              decoration: InputDecoration(
                labelText: l10n.folderVersioningKind,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(value: '', child: Text(l10n.folderVersioningNone)),
                DropdownMenuItem(value: 'simple', child: Text(l10n.folderVersioningSimple)),
                DropdownMenuItem(value: 'trashcan', child: Text(l10n.folderVersioningTrashcan)),
                DropdownMenuItem(value: 'staggered', child: Text(l10n.folderVersioningStaggered)),
                DropdownMenuItem(value: 'external', child: Text(l10n.folderVersioningExternal)),
              ],
              onChanged: (value) =>
                  setState(() => _versioningType = value ?? ''),
            ),
            if (_versioningType.isNotEmpty) ...[
              const SizedBox(height: 8),
              TextField(
                // v1.10.0 (WS3 rule): inputs stay LTR.
                textDirection: TextDirection.ltr,
                controller: _versioningParam,
                keyboardType: _versioningType == 'external'
                    ? TextInputType.text
                    : TextInputType.number,
                decoration: InputDecoration(
                  labelText: switch (_versioningType) {
                    'simple' => l10n.folderVersioningParamKeep,
                    'trashcan' => l10n.folderVersioningParamCleanout,
                    'staggered' => _versioningParamIsRawSeconds
                        ? l10n.folderVersioningParamMaxAgeSeconds
                        : l10n.folderVersioningParamMaxAge,
                    _ => l10n.folderVersioningParamCommand,
                  },
                  helperText: _versioningType == 'external'
                      ? null
                      : l10n.folderVersioningParamDefaultNote,
                  border: const OutlineInputBorder(),
                  errorText: _versioningParamIssue(l10n),
                ),
              ),
            ],
            // ---- v1.15.0: per-folder advanced options ------------------
            // v1.16.0 (A1): collapsed by default under an expandable tile —
            // the Add flow stays short. An EDIT whose values deviate from
            // the engine defaults opens pre-expanded, and the collapsed
            // tile carries a one-line value summary (v1.17.0: always, even
            // when everything is default — honesty rules).
            // v1.17.0 (spacing report): the versioning dropdown above
            // sat flush against the tile's top divider — one gap so the
            // separator reads clearly.
            const SizedBox(height: 12),
            ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 4),
              // v1.17.0 (spacing report): childrenPadding zero clipped
              // the pull-order dropdown's floating label — top inset fixes it.
              childrenPadding: const EdgeInsets.only(top: 8, bottom: 4),
              initiallyExpanded: _advancedInitiallyExpanded,
              title: Text(
                l10n.folderAdvancedTitle,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                advancedSummary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _order,
                  decoration: InputDecoration(
                    labelText: l10n.folderAdvancedPullOrder,
                    helperText: l10n.folderAdvancedPullOrderHelper,
                    // v1.17.0: explanation lines wrap, they
                    // never clip mid-sentence — the default single helper
                    // line truncated the longer copies on narrow screens.
                    helperMaxLines: 3,
                    border: const OutlineInputBorder(),
                  ),
                  items: [
                    DropdownMenuItem(
                        value: 'random', child: Text(l10n.folderOrderRandom)),
                    DropdownMenuItem(
                        value: 'alphabetic',
                        child: Text(l10n.folderOrderAlphabetic)),
                    DropdownMenuItem(
                        value: 'newestFirst',
                        child: Text(l10n.folderOrderNewestFirst)),
                    DropdownMenuItem(
                        value: 'oldestFirst',
                        child: Text(l10n.folderOrderOldestFirst)),
                    DropdownMenuItem(
                        value: 'smallestFirst',
                        child: Text(l10n.folderOrderSmallestFirst)),
                    DropdownMenuItem(
                        value: 'largestFirst',
                        child: Text(l10n.folderOrderLargestFirst)),
                  ],
                  onChanged: (value) =>
                      setState(() => _order = value ?? 'random'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.folderAdvancedIgnorePerms),
                  subtitle: Text(l10n.folderAdvancedIgnorePermsHelper),
                  value: _ignorePerms,
                  onChanged: (v) => setState(() => _ignorePerms = v),
                ),
                TextField(
                  // v1.10.0 (WS3 rule): inputs stay LTR.
                  textDirection: TextDirection.ltr,
                  controller: _maxConflicts,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.folderAdvancedMaxConflicts,
                    helperText: l10n.folderAdvancedMaxConflictsHelper,
                    // wraps instead of clipping (v1.17.0)
                    helperMaxLines: 3,
                    border: const OutlineInputBorder(),
                    errorText: _maxConflictsIssue(l10n),
                  ),
                ),
                // ---- v1.17.0: watcher delay + min free disk --------------
                // Spacing report: these fields sat flush against the
                // helper text lines above them — the same 12 px field gap
                // the device sheet uses.
                const SizedBox(height: 12),
                TextField(
                  // v1.10.0 (WS3 rule): inputs stay LTR.
                  textDirection: TextDirection.ltr,
                  controller: _watcherDelay,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.folderAdvancedWatchDelay,
                    helperText: l10n.folderAdvancedWatchDelayHelper,
                    // wraps instead of clipping (v1.17.0)
                    helperMaxLines: 3,
                    border: const OutlineInputBorder(),
                    errorText: _watcherDelayIssue(l10n),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        // v1.10.0 (WS3 rule): inputs stay LTR.
                        textDirection: TextDirection.ltr,
                        controller: _minDiskFree,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: l10n.folderAdvancedMinDiskFree,
                          helperText: l10n.folderAdvancedMinDiskFreeHelper,
                          // wraps instead of clipping (v1.17.0)
                          helperMaxLines: 3,
                          border: const OutlineInputBorder(),
                          errorText: _minDiskFreeIssue(l10n),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        // Unit symbols (%, KiB, MiB, GiB) are LTR technical
                        // strings and render correctly without a textDirection
                        // override (DropdownButton has no such parameter).
                        initialValue: _minDiskFreeUnit,
                        decoration: InputDecoration(
                          labelText: l10n.folderAdvancedMinDiskFreeUnit,
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          for (final u in FolderConfig.kMinDiskFreeUnits)
                            DropdownMenuItem(value: u, child: Text(u)),
                        ],
                        onChanged: (v) => setState(
                            () => _minDiskFreeUnit = v ?? '%'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            SectionHeader(l10n.folderShareHeader),
            if (config.devices.where((d) => d.deviceId != config.localDeviceId).isEmpty)
              Text(
                l10n.folderNoDevicesHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              )
            else
              ...config.devices
                  .where((d) => d.deviceId != config.localDeviceId)
                  .map(
                    (d) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: Text(d.name.isEmpty ? '${d.deviceId.substring(0, 7)}…' : d.name),
                      subtitle: Text(
                        d.deviceId.substring(0, 7),
                        style: theme.textTheme.labelSmall,
                      ),
                      value: _sharedWith.contains(d.deviceId),
                      onChanged: (v) => setState(() {
                        if (v == true) {
                          _sharedWith.add(d.deviceId);
                        } else {
                          _sharedWith.remove(d.deviceId);
                        }
                      }),
                    ),
                  ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? l10n.folderFormSave : l10n.folderFormCreate),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens the shared create/edit folder form (used by the Folders list AND
/// the FolderDetailScreen edit action). M5: extracted from the two private
/// sheet-opening methods so both entry points share one code path.
Future<void> showFolderForm(
  BuildContext context, {
  required SyncConfigController config,
  required StorageBridge storage,
  FolderConfig? existing,
  PendingFolderOffer? offer,
  bool autoShareBack = true,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // v1.16.0 (A2): the route must reserve the top system inset — a
    // full-height form sheet painted its title under the status bar
    // (v1.16.0 regression). status_screen's sheets already proved this flag.
    useSafeArea: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: _FolderFormSheet(
        config: config,
        storage: storage,
        existing: existing,
        offer: offer,
        autoShareBack: autoShareBack,
      ),
    ),
  );
}
