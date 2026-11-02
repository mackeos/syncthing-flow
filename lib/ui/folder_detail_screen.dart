/// Folder detail screen (M5 UX restructure).
///
/// The dedicated Files TAB was removed: file browsing now lives INSIDE each
/// folder — Folders tab -> tap a folder -> this screen shows its live sync
/// state, operations, and the engine-reported file listing; tapping a file
/// opens the per-file detail (global vs local version, availability).
///
/// Honesty contract (inherited from the M4 browser, unchanged):
///   * every listing row comes from the engine — nothing is read from the
///     local filesystem behind the engine's back;
///   * an empty listing says the ENGINE REPORTS NO ENTRIES (the global
///     index can lag disk by seconds — verified) with a refresh action,
///     never "this folder is empty";
///   * override/revert confirmations state exactly what will happen, and
///     results report what was actually observed (requested / observed
///     complete / still running) — no assumed success;
///   * failures surface the engine's verbatim error text.
library;

import 'package:flutter/material.dart';

import '../engine/files_controller.dart';
import '../engine/sync_config_controller.dart';
import '../engine/sync_models.dart';
import '../l10n/app_localizations.dart';
import '../storage/storage_bridge.dart';
import 'common.dart';
import 'folders_screen.dart' show showFolderForm;
import 'folder_visuals.dart';
import 'ignore_editor_screen.dart';
import 'status_screen.dart' show humanBytes;
import 'app_icon.dart';

class FolderDetailScreen extends StatefulWidget {
  const FolderDetailScreen({
    super.key,
    required this.folderId,
    required this.controller,
    required this.config,
    required this.storage,
    this.engineActive = true,
    this.restReady = true,
  });

  /// The folder this screen is opened for; the live [FolderConfig] is
  /// re-read from [config] on every build so edits reflect immediately.
  final String folderId;
  final FilesController controller;
  final SyncConfigController config;
  final StorageBridge storage;
  final bool engineActive;
  final bool restReady;

  @override
  State<FolderDetailScreen> createState() => _FolderDetailScreenState();
}

class _FolderDetailScreenState extends State<FolderDetailScreen> {
  @override
  void initState() {
    super.initState();
    // Point the shared browser controller at this folder and load its root
    // listing. selectFolder is a no-op when already selected and healthy.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.controller.selectFolder(widget.folderId);
    });
  }

  /// v1.8.0: pause/resume from the top bar — same truthful round-trip as
  /// the Folders list (update config, surface the verbatim failure).
  Future<void> _togglePause(FolderConfig folder) async {
    if (!widget.engineActive || !widget.restReady) return;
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
      await showOperationError(
        context,
        operation: folder.paused
            ? l10n.detailResumingFolderOperation
            : l10n.detailPausingFolderOperation,
        error: result.error,
      );
    }
  }

  /// v1.8.0: remove from the top bar. The confirmation states exactly what
  /// happens (engine-side removal only, files untouched) — same contract as
  /// the Folders list. On success the screen pops back to the list.
  Future<void> _removeFolder(FolderConfig folder, String title) async {
    if (!widget.engineActive || !widget.restReady) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.detailRemoveFolderTitle(title),
      message: l10n.detailRemoveFolderMessage(folder.path),
      confirm: l10n.detailRemoveFolderAction,
    );
    if (!confirmed || !mounted) return;
    final result = await widget.config.deleteFolder(folder.id);
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: l10n.detailRemovingFolderOperation,
        error: result.error,
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([widget.controller, widget.config]),
      builder: (context, _) {
        final l10n = AppLocalizations.of(context);
        final folder = widget.config.folders
            .where((f) => f.id == widget.folderId)
            .firstOrNull;
        if (folder == null) {
          return Scaffold(
            appBar: AppBar(),
            body: _DetailNotice(
              icon: AppIcons.folderOff,
              title: l10n.detailFolderRemovedTitle,
              message: l10n.detailFolderRemovedMessage,
            ),
          );
        }
        final title = folder.label.isEmpty ? folder.id : folder.label;
        return Scaffold(
          appBar: AppBar(
            centerTitle: false,
            title: Text(title, overflow: TextOverflow.ellipsis),
            actions: [
              if (widget.engineActive && widget.restReady) ...[
                // v1.8.0 top bar: back · name · pause/play · edit ·
                // delete (delete always asks first).
                IconButton(
                  tooltip: folder.paused
                      ? l10n.detailResumeFolderTooltip
                      : l10n.detailPauseFolderTooltip,
                  icon: AppIcon(folder.paused ? AppIcons.play : AppIcons.pause),
                  onPressed: () => _togglePause(folder),
                ),
                IconButton(
                  tooltip: l10n.detailEditFolderTooltip,
                  icon: const AppIcon(AppIcons.edit),
                  onPressed: () => showFolderForm(
                    context,
                    config: widget.config,
                    storage: widget.storage,
                    existing: folder,
                  ),
                ),
                IconButton(
                  tooltip: l10n.detailRemoveFolderAction,
                  icon: const AppIcon(AppIcons.delete),
                  onPressed: () => _removeFolder(folder, title),
                ),
              ],
            ],
          ),
          body: !widget.engineActive || !widget.restReady
              ? _DetailNotice(
                  icon: AppIcons.pause,
                  title: l10n.detailEngineInactiveTitle,
                  message: l10n.detailEngineInactiveMessage,
                )
              : RefreshIndicator(
                  onRefresh: () => widget.controller.refresh(),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                    children: [
                      _FolderHeaderCard(
                        folder: folder,
                        localDeviceId: widget.config.localDeviceId ?? '',
                      ),
                      FolderSyncCard(
                        controller: widget.controller,
                        folder: folder,
                      ),
                      _ActionBar(controller: widget.controller, folder: folder),
                      const SizedBox(height: 4),
                      _Breadcrumb(),
                      if (widget.controller.conflictEntries.isNotEmpty)
                        _ConflictsBanner(),
                      const SizedBox(height: 4),
                      Text(
                        l10n.detailFilesReportedLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _Listing(),
                    ],
                  ),
                ),
        );
      },
    );
  }
}

/// Path/type/pause summary + sharing line at the top of the screen.
class _FolderHeaderCard extends StatelessWidget {
  const _FolderHeaderCard({required this.folder, required this.localDeviceId});

  final FolderConfig folder;
  final String localDeviceId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final typeLabel = switch (folder.type) {
      'sendonly' => l10n.detailTypeSendOnly,
      'receiveonly' => l10n.detailTypeReceiveOnly,
      _ => l10n.detailTypeSendReceive,
    };
    final shared = folder.sharedWith(localDeviceId);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(folder.path, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              [
                typeLabel,
                if (folder.paused) l10n.detailPausedTag,
                if (shared.isEmpty) l10n.detailNotSharedTag,
                if (shared.isNotEmpty) l10n.detailSharedWithCount(shared.length),
              ].join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-width informational states (engine off / folder gone).
class _DetailNotice extends StatelessWidget {
  const _DetailNotice({required this.icon, required this.title, required this.message});

  final List<List<dynamic>> icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Live per-folder sync progress + the receive-only / send-only banners.
/// Data comes from the dashboard snapshot (single source of truth); when no
/// snapshot exists yet the card says so instead of guessing zeros.
class FolderSyncCard extends StatelessWidget {
  const FolderSyncCard({super.key, required this.controller, required this.folder});

  final FilesController controller;
  final FolderConfig folder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final status = controller.statusOf(folder.id);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.detailSyncStateLabel(
                      status?.state ?? l10n.detailStateNotRead,
                    ),
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                // v1.8.0: a paused folder says so right here with a
                // grey chip, and its progress bar renders dimmed below.
                if (folder.paused)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: MiniBadge(
                      label: l10n.detailPausedChip,
                      color: const Color(0xFF6B7280),
                    ),
                  ),
                if (status != null)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Text(
                      // v1.8.1: thousands-grouped form, same as the
                      // Folders card rich line.
                      l10n.detailFilesCount(
                        groupThousands(status.inSyncFiles),
                        groupThousands(status.globalFiles),
                      ),
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (status == null)
              Text(
                l10n.detailWaitingForRead,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: _progressOf(status)),
                duration: const Duration(milliseconds: 300),
                builder: (context, value, _) => Semantics(
                  label: l10n.detailSyncProgressSemantics((value * 100).round()),
                  child: Opacity(
                    // v1.8.0: paused = dimmed progress bar.
                    opacity: folder.paused ? 0.4 : 1,
                    child: LinearProgressIndicator(
                      value: status.state == 'idle' ? 1 : value,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _progressDetail(status, l10n),
                style: theme.textTheme.bodySmall,
              ),
              if (status.pullErrors > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.detailPullErrors(status.pullErrors),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              if (folder.type == 'receiveonly' &&
                  status.receiveOnlyChangedFiles > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.detailReceiveOnlyNote(
                      status.receiveOnlyChangedFiles,
                      humanBytes(status.receiveOnlyChangedBytes),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.tertiary,
                    ),
                  ),
                ),
              if (folder.type == 'sendonly')
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    l10n.detailSendOnlyNote,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  double _progressOf(FolderStatus s) {
    if (s.globalBytes <= 0) return 1;
    final done = s.globalBytes - s.needBytes;
    return (done / s.globalBytes).clamp(0.0, 1.0);
  }

  // v1.10.0 (WS2): [l10n] threaded in — no context inside this helper.
  // The 'folder invalid' / 'error' fragments wrap RAW ENGINE OUTPUT and stay
  // literal (engine errors are never translated).
  String _progressDetail(FolderStatus s, AppLocalizations l10n) {
    final buf = StringBuffer(
      l10n.detailProgressInSync(
        humanBytes(s.globalBytes - s.needBytes),
        humanBytes(s.globalBytes),
      ),
    );
    if (s.needBytes > 0) {
      buf.write(l10n.detailProgressRemaining(humanBytes(s.needBytes)));
    }
    if (s.invalid != null && s.invalid!.isNotEmpty) {
      buf.write(' · folder invalid: ${s.invalid}');
    }
    if (s.error != null && s.error!.isNotEmpty) buf.write(' · error: ${s.error}');
    return buf.toString();
  }
}

/// Row of operations (v1.8.0 layout): Rescan as a FULL-WIDTH row,
/// then Ignore patterns and Folder errors each at 50% of one row; the
/// conditional sync-direction operations (Override / Revert) follow. All
/// inside the screen's standard safe padding — no overflow at any width.
class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.controller, required this.folder});

  final FilesController controller;
  final FolderConfig folder;

  @override
  Widget build(BuildContext context) {
    final status = controller.statusOf(folder.id);
    final errorCount = controller.folderErrors?.errors.length;
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          onPressed: () => _rescan(context),
          icon: const AppIcon(AppIcons.refresh),
          label: Text(l10n.detailRescanAction),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => IgnoreEditorScreen(controller: controller),
                  ),
                ),
                icon: const AppIcon(AppIcons.fileValidation),
                label: Text(l10n.detailIgnorePatternsButton),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _showErrors(context),
                icon: Badge(
                  isLabelVisible: (errorCount ?? 0) > 0,
                  label: Text('$errorCount'),
                  child: const AppIcon(AppIcons.warning),
                ),
                label: Text(l10n.detailFolderErrorsTitle),
              ),
            ),
          ],
        ),
        if (folder.type == 'sendonly') ...[
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () => _override(context),
            icon: const AppIcon(AppIcons.upload),
            label: Text(l10n.detailOverrideAction),
          ),
        ],
        if (folder.type == 'receiveonly' &&
            (status?.receiveOnlyChangedFiles ?? 0) > 0) ...[
          const SizedBox(height: 8),
          FilledButton.tonalIcon(
            onPressed: () => _revert(context),
            icon: const AppIcon(AppIcons.undo),
            label: Text(l10n.detailRevertAction),
          ),
        ],
      ],
    );
  }

  Future<void> _rescan(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final result = await controller.rescan();
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.detailRescanAction, error: result.error);
      return;
    }
    messenger.showSnackBar(
      SnackBar(content: Text(l10n.detailRescanAccepted)),
    );
  }

  Future<void> _override(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.detailOverrideDialogTitle,
      message: l10n.detailOverrideDialogMessage,
      confirm: l10n.detailOverrideAction,
    );
    if (!confirmed || !context.mounted) return;
    final result = await controller.requestOverride();
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.detailOverrideAction, error: result.error);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.detailOverrideRequested)),
    );
  }

  Future<void> _revert(BuildContext context) async {
    final status = controller.statusOf(folder.id);
    final changed = status?.receiveOnlyChangedFiles ?? 0;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.detailRevertDialogTitle,
      message: l10n.detailRevertDialogMessage(changed),
      confirm: l10n.detailRevertAction,
    );
    if (!confirmed || !context.mounted) return;
    final result = await controller.requestRevert();
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.detailRevertAction, error: result.error);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.error == null
              ? l10n.detailRevertCompleted
              : '${result.error}',
        ),
      ),
    );
  }

  Future<void> _showErrors(BuildContext context) async {
    await controller.loadFolderErrors();
    if (!context.mounted) return;
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final theme = Theme.of(sheetContext);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.detailFolderErrorsTitle, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  switch (controller.folderErrorsState) {
                    ReadState.loading => const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ReadState.error => Text(
                        controller.folderErrorsError ?? l10n.detailReadFailed,
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    _ => controller.folderErrors?.errors.isEmpty ?? true
                        ? Padding(
                            padding: const EdgeInsets.all(16),
                            child: Text(l10n.detailNoFileErrors),
                          )
                        : Flexible(
                            child: ListView(
                              shrinkWrap: true,
                              children: [
                                for (final e in controller.folderErrors!.errors)
                                  ListTile(
                                    dense: true,
                                    leading: const AppIcon(AppIcons.file),
                                    title: Text(e.path),
                                    subtitle: Text(e.error),
                                  ),
                              ],
                            ),
                          ),
                  },
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Breadcrumb (v1.8.0 design): ancestor segments are tappable PILLS
/// (folder glyph + label) separated by `›`, the current segment is plain
/// bold text, the row scrolls horizontally, and deep paths collapse to a
/// `…` pill. No explanatory copy.
class _Breadcrumb extends StatelessWidget {
  const _Breadcrumb();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final controller = _controllerOf(context);
    final segments = controller.path;
    final current =
        segments.isEmpty ? l10n.detailBreadcrumbRoot : segments.last;
    final ancestorCount = segments.isEmpty ? 0 : segments.length - 1;
    // Ancestors of the current segment: Root first (navigates to the folder
    // root), then every directory above the current one.
    final ancestorTargets = <List<String>>[
      const [],
      for (var i = 0; i < ancestorCount; i++) segments.sublist(0, i + 1),
    ];
    final ancestorLabels = <String>[
      l10n.detailBreadcrumbRoot,
      for (final s in segments.take(ancestorCount)) s,
    ];

    Widget pill(String label, VoidCallback? onTap, {bool ellipsis = false}) {
      return InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!ellipsis) ...[
                AppIcon(
                  AppIcons.folderOpen,
                  size: 14,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
              ] else
                Text(
                  '…',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              if (!ellipsis)
                Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      );
    }

    Widget separator() => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Text(
            '›',
            style: theme.textTheme.labelLarge
                ?.copyWith(color: theme.colorScheme.outline),
          ),
        );

    // Collapse deep paths: first ancestor, `…`, last ancestor, current.
    // `…` jumps to the parent of the deepest visible ancestor.
    final collapse = ancestorLabels.length > 3;
    final children = <Widget>[];
    if (collapse) {
      children
        ..add(pill(ancestorLabels.first, () => controller.navigateTo(const [])))
        ..add(separator())
        ..add(pill('', () {
          final target = ancestorTargets.length >= 2
              ? ancestorTargets[ancestorTargets.length - 2]
              : const <String>[];
          controller.navigateTo(target);
        }, ellipsis: true))
        ..add(separator())
        ..add(pill(
          ancestorLabels.last,
          () => controller.navigateTo(ancestorTargets.last),
        ));
    } else {
      // At the folder root the current segment IS "Root": plain bold text
      // only, no pill.
      for (var i = 0; segments.isNotEmpty && i < ancestorLabels.length; i++) {
        if (i > 0) children.add(separator());
        children.add(pill(
          ancestorLabels[i],
          () => controller.navigateTo(ancestorTargets[i]),
        ));
      }
    }
    if (children.isNotEmpty) children.add(separator());
    children.add(_CurrentSegment(current));

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      // Stable test hook: the v1.10.0 height-equality contract is pinned by
      // measuring THIS box at the folder root vs inside a subfolder.
      key: const ValueKey('breadcrumb'),
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: children),
        ),
      ),
    );
  }
}

/// The current breadcrumb segment: plain bold text (v1.8.0 design),
/// carried in the SAME vertical geometry box as an ancestor pill — the
/// pill's Container pads its content 5dp top/bottom, so the bare text gets
/// exactly the same inset. Entering a subfolder prepends pills of exactly
/// this height in front of the current segment; without the shared box the
/// root row was ~10dp shorter and every navigation shifted the listing
/// below (v1.10.0 fix: the root row had the same padding margin as the
/// button root). Pinned by the height-equality widget test.
class _CurrentSegment extends StatelessWidget {
  const _CurrentSegment(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Text(
        label,
        style: theme.textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w600),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

FilesController _controllerOf(BuildContext context) {
  final state = context.findAncestorStateOfType<_FolderDetailScreenState>();
  return state!.widget.controller;
}

/// Banner shown when the current listing contains conflict copies; toggles
/// the conflicts-only filter.
class _ConflictsBanner extends StatelessWidget {
  const _ConflictsBanner();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final controller = _controllerOf(context);
    final conflicts = controller.conflictEntries;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      color: theme.colorScheme.tertiaryContainer,
      child: ListTile(
        dense: true,
        leading: AppIcon(AppIcons.copy, color: theme.colorScheme.tertiary),
        title: Text(
          // v1.10.0 (WS2): ICU plural replaces the cop/copies string hack.
          l10n.detailConflictsBanner(conflicts.length),
          style: theme.textTheme.bodyMedium,
        ),
        subtitle: Text(
          l10n.detailConflictsSubtitle,
          style: theme.textTheme.bodySmall,
        ),
        trailing: FilterChip(
          label: Text(l10n.detailOnlyConflictsChip),
          selected: controller.conflictsOnly,
          onSelected: (_) => controller.toggleConflictsOnly(),
        ),
      ),
    );
  }
}

/// The directory listing with loading / empty / error states.
class _Listing extends StatelessWidget {
  const _Listing();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final controller = _controllerOf(context);
    switch (controller.browseState) {
      case ReadState.idle:
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.detailOpeningRoot),
        );
      case ReadState.loading when controller.entries.isEmpty:
        return const Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        );
      case ReadState.error:
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          color: theme.colorScheme.errorContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  controller.browseError ?? l10n.detailListingErrorFallback,
                  style: TextStyle(color: theme.colorScheme.onErrorContainer),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: controller.refresh,
                  child: Text(l10n.detailRetryAction),
                ),
              ],
            ),
          ),
        );
      case ReadState.ready:
      case ReadState.loading:
        final items = controller.conflictsOnly
            ? controller.conflictEntries
            : controller.entries;
        if (items.isEmpty && controller.conflictsOnly) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l10n.detailNoConflictsInListing),
          );
        }
        if (items.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(l10n.detailEngineNoEntries),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: controller.refresh,
                  icon: const AppIcon(AppIcons.refresh),
                  label: Text(l10n.detailRefreshAction),
                ),
              ],
            ),
          );
        }
        return Column(
          children: [
            if (controller.conflictsOnly) ...[
              // v1.14.0: bulk action for the conflicts-only view (Data
              // Safety release direction). Confirmation below; per-entry
              // actions live on each conflict tile.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: items.isEmpty
                        ? null
                        : () => _confirmDeleteAllConflicts(
                            context, controller, items.length),
                    icon: const AppIcon(AppIcons.delete, size: 18),
                    label: Text(
                        l10n.detailConflictsDeleteAll(items.length)),
                  ),
                ),
              ),
            ],
            for (final entry in items)
              _EntryTile(controller: controller, entry: entry),
          ],
        );
    }
  }

  /// v1.14.0: confirmed bulk deletion of every conflict copy in the
  /// current listing. Failures surface verbatim via the shared error bar.
  static Future<void> _confirmDeleteAllConflicts(
    BuildContext context,
    FilesController controller,
    int count,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.detailConflictsDeleteAllTitle,
      message: l10n.detailConflictsDeleteAllBody(count),
      confirm: l10n.detailConflictsDeleteAllConfirm,
      isDangerous: true,
    );
    if (!confirmed || !context.mounted) return;
    final result = await controller.deleteAllConflicts();
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: l10n.detailConflictsDeleteAllOp,
        error: result.error ?? '',
      );
    }
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.controller, required this.entry});

  final FilesController controller;
  final BrowseEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final subtitleParts = <String>[
      if (!entry.isDirectory) humanBytes(entry.size),
      _shortTime(entry.modTime, l10n),
      if (entry.isSymlink) l10n.detailSymlinkTag,
    ];
    return ListTile(
      leading: AppIcon(
        entry.isDirectory
            ? AppIcons.folders
            : entry.isConflict
                ? AppIcons.copy
                : entry.isSymlink
                    ? AppIcons.link
                    : AppIcons.file,
        color: entry.isConflict ? theme.colorScheme.tertiary : null,
        semanticLabel: entry.isDirectory
            ? l10n.detailEntryFolderSemantics
            : l10n.detailEntryFileSemantics,
      ),
      title: Text(
        entry.name,
        style: entry.isConflict
            ? theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.tertiary,
              )
            : null,
      ),
      subtitle: Text(subtitleParts.where((p) => p.isNotEmpty).join(' · ')),
      trailing: entry.isDirectory
          ? const AppIcon(AppIcons.arrowRight)
          : entry.isConflict
              // v1.14.0: per-copy resolution menu (restore over original /
              // delete copy) — the Data Safety answer to the view-only
              // conflicts filter.
              ? _ConflictEntryMenu(controller: controller, entry: entry)
              : const AppIcon(AppIcons.info),
      onTap: () async {
        if (entry.isDirectory) {
          await controller.enterDirectory(entry.name);
        } else if (entry.isSymlink) {
          await showOperationError(
            context,
            operation: l10n.detailSymlinkOperation,
            error: l10n.detailSymlinkMessage,
          );
        } else {
          // The file-detail view (UX directive: tapping a file opens
          // its detail directly — no extra tab hop).
          final relPath = [...controller.path, entry.name].join('/');
          await controller.loadFileDetail(relPath);
          if (!context.mounted) return;
          await showModalBottomSheet<void>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            // v1.16.0 (A2): same status-bar fix as the folder form sheet.
            useSafeArea: true,
            builder: (_) => _FileDetailSheet(
              controller: controller,
              relativePath: relPath,
            ),
          ).then((_) => controller.clearFileDetail());
        }
      },
    );
  }

  String _shortTime(String iso, AppLocalizations l10n) {
    final t = DateTime.tryParse(iso);
    if (t == null) return '';
    return l10n.detailModifiedAt(t.toLocal().toString().substring(0, 16));
  }
}

/// v1.14.0: per-conflict-copy action menu. "Restore over original" only
/// appears when the original name is derivable from the engine's conflict
/// template; both actions confirm first (destructive).
class _ConflictEntryMenu extends StatelessWidget {
  const _ConflictEntryMenu({required this.controller, required this.entry});

  final FilesController controller;
  final BrowseEntry entry;

  Future<void> _run(BuildContext context, Future<MutationResult> op) async {
    final result = await op;
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: AppLocalizations.of(context).detailConflictsResolveOp,
        error: result.error ?? '',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canRestore =
        FilesController.originalNameOf(entry.name) != null;
    return PopupMenuButton<String>(
      icon: const AppIcon(AppIcons.more),
      tooltip: l10n.detailConflictsResolveTooltip,
      onSelected: (value) async {
        final l10n = AppLocalizations.of(context);
        if (value == 'restore') {
          final confirmed = await confirmDestructiveAction(
            context,
            title: l10n.detailConflictsRestoreTitle,
            message: l10n.detailConflictsRestoreBody(
                FilesController.originalNameOf(entry.name) ?? entry.name),
            confirm: l10n.detailConflictsRestoreConfirm,
            isDangerous: true,
          );
          if (!confirmed || !context.mounted) return;
          await _run(context, controller.restoreConflict(entry));
        } else if (value == 'delete') {
          final confirmed = await confirmDestructiveAction(
            context,
            title: l10n.detailConflictsDeleteTitle,
            message: l10n.detailConflictsDeleteBody(entry.name),
            confirm: l10n.detailConflictsDeleteConfirm,
            isDangerous: true,
          );
          if (!confirmed || !context.mounted) return;
          await _run(context, controller.deleteConflict(entry));
        }
      },
      itemBuilder: (_) => [
        if (canRestore)
          PopupMenuItem(
            value: 'restore',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: const AppIcon(AppIcons.undo),
              title: Text(l10n.detailConflictsRestoreItem),
            ),
          ),
        PopupMenuItem(
          value: 'delete',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: const AppIcon(AppIcons.delete),
            title: Text(l10n.detailConflictsDeleteItem),
          ),
        ),
      ],
    );
  }
}

/// Bottom sheet with the engine's per-file detail (global vs local version,
/// availability). Everything shown is from GET /rest/db/file.
class _FileDetailSheet extends StatelessWidget {
  const _FileDetailSheet({required this.controller, required this.relativePath});

  final FilesController controller;
  final String relativePath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  relativePath.split('/').last,
                  style: theme.textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  relativePath,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                switch (controller.fileDetailState) {
                  ReadState.loading => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ReadState.error => Text(
                      controller.fileDetailError ?? l10n.detailReadFailed,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ReadState.idle => const SizedBox.shrink(),
                  ReadState.ready => _DetailRows(
                      detail: controller.fileDetail!,
                      relativePath: relativePath,
                    ),
                },
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DetailRows extends StatelessWidget {
  const _DetailRows({required this.detail, required this.relativePath});

  final FileDetail detail;
  final String relativePath;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final g = detail.global;
    final l = detail.local;
    final inSync = g.exists &&
        l.exists &&
        g.size == l.size &&
        g.modified == l.modified;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (relativePath.contains('.sync-conflict-'))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              l10n.detailConflictCopyNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.tertiary,
              ),
            ),
          ),
        _row(l10n.detailGlobalVersionLabel, _versionText(g, l10n), theme),
        _row(l10n.detailLocalVersionLabel, _versionText(l, l10n), theme),
        _row(
          l10n.detailSyncStateRowLabel,
          inSync
              ? l10n.detailSyncStateInSync
              : g.exists
                  ? l10n.detailSyncStateDiffers
                  : l10n.detailSyncStateNotGlobal,
          theme,
        ),
        _row(
          l10n.detailAvailableFromLabel,
          detail.availability.isEmpty
              ? l10n.detailNoAvailability
              : detail.availability.join(', '),
          theme,
        ),
      ],
    );
  }

  // v1.10.0 (WS2): [l10n] threaded in — no context inside these helpers.
  String _versionText(FileVersionInfo v, AppLocalizations l10n) {
    if (v.deleted) return l10n.detailVersionDeleted;
    if (v.ignored) return l10n.detailVersionIgnored;
    if (v.invalid) return l10n.detailVersionInvalid;
    final by = v.modifiedBy.isEmpty
        ? ''
        : l10n.detailVersionModifiedBy(v.modifiedBy);
    return l10n.detailVersionInfo(humanBytes(v.size), _time(v.modified, l10n)) +
        by;
  }

  String _time(String iso, AppLocalizations l10n) {
    final t = DateTime.tryParse(iso);
    if (t == null) return l10n.detailUnknownTime;
    return t.toLocal().toString().substring(0, 16);
  }

  Widget _row(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 128,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(child: Text(value, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
