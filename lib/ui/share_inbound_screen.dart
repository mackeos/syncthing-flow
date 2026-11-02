/// Share-target import screen (v1.12.0; v1.14.0 cold-start rework).
///
/// Opens automatically when another app handed files (or text) to
/// Syncthing Flow: the user picks one of the configured sync folders and
/// the staged copies land in that folder's real path — the engine picks
/// them up on its next scan. Works with the engine OFF too: the import is
/// a plain file copy into the folder path; syncing is the engine's job
/// afterwards.
///
/// v1.14.0: the folder picker no longer lies on a
/// cold start. The destination list resolves REST-first, then the DURABLE
/// last-known list (SyncPrefsController, written only after the engine
/// confirmed it), then the in-memory controller state. While the engine is
/// down an honest banner offers Start; the list refreshes itself when the
/// engine becomes ready. The "no sync folders yet" empty state is shown
/// only when the engine actually answered with an empty list.
library;

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../engine/engine_controller.dart';
import '../engine/engine_state.dart';
import '../engine/sync_config_controller.dart';
import '../engine/sync_models.dart';
import '../l10n/app_localizations.dart';
import '../storage/share_inbound.dart';
import '../storage/sync_prefs.dart';
import 'app_icon.dart';
import 'common.dart';

class ShareInboundScreen extends StatefulWidget {
  const ShareInboundScreen({
    super.key,
    required this.engine,
    required this.config,
    required this.syncPrefs,
    required this.inbound,
  });

  final EngineController engine;
  final SyncConfigController config;

  /// v1.14.0: durable last-known folder list (engine-confirmed only).
  final SyncPrefsController syncPrefs;
  final ShareInbound inbound;

  @override
  State<ShareInboundScreen> createState() => _ShareInboundScreenState();
}

class _ShareInboundScreenState extends State<ShareInboundScreen> {
  ShareInboundSnapshot _snapshot =
      const ShareInboundSnapshot(files: [], text: null);
  List<FolderConfig> _folders = const [];

  /// v1.14.0: true when the shown list came from the durable cache because
  /// the engine could not answer — the banner makes that provenance honest.
  bool _fromCache = false;
  String? _loadError;
  FolderConfig? _selected;
  bool _importing = false;
  bool _starting = false;
  List<ShareImportResult>? _results;

  @override
  void initState() {
    super.initState();
    widget.engine.addListener(_onEngineChanged);
    _load();
  }

  @override
  void dispose() {
    widget.engine.removeListener(_onEngineChanged);
    super.dispose();
  }

  /// v1.14.0: when the engine becomes ready while the screen is open (the
  /// user pressed Start, or it was still booting), load the REAL list.
  void _onEngineChanged() {
    if (!mounted) return;
    if (_engineReady) {
      if (_fromCache || _folders.isEmpty) _load();
    } else if (mounted) {
      setState(() {}); // banner on/off
    }
  }

  bool get _engineReady =>
      widget.engine.engineState.status == EngineStatus.active &&
      widget.engine.restAuthState == RestAuthState.authenticated;

  Future<void> _load() async {
    try {
      final snapshot = await widget.inbound.pull();
      if (!mounted) return;
      setState(() => _snapshot = snapshot);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = e.toString());
    }
    // 1) The engine's own answer (authoritative when reachable).
    try {
      final fresh = await widget.engine.restClient?.configFolders();
      if (!mounted) return;
      if (fresh != null) {
        setState(() {
          _folders = fresh;
          _fromCache = false;
          _selected = fresh.length == 1 ? fresh.first : null;
        });
        return;
      }
    } catch (_) {
      // Fall through to the durable cache.
    }
    // 2) v1.14.0: the durable last-known list (written only after the
    //    engine itself confirmed it — see SyncConfigController.onFoldersSynced).
    final cachedJson = widget.syncPrefs.lastKnownFoldersJson;
    if (cachedJson != null) {
      try {
        final decoded = (jsonDecode(cachedJson) as List)
            .whereType<Map<Object?, Object?>>()
            .map((m) => FolderConfig.fromJson(m.cast<String, Object?>()))
            .toList();
        if (!mounted) return;
        setState(() {
          _folders = decoded;
          _fromCache = true;
          _selected = decoded.length == 1 ? decoded.first : null;
        });
        return;
      } catch (_) {
        // Corrupt cache — fall through and treat as absent.
      }
    }
    // 3) The in-memory controller state (warm isolate only).
    if (!mounted) return;
    setState(() {
      _folders = widget.config.folders;
      _fromCache = false;
      _selected = _folders.length == 1 ? _folders.first : null;
    });
  }

  /// v1.14.0: honest cold path — start the engine from the banner.
  Future<void> _startEngine() async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      await widget.engine.start();
    } catch (_) {
      // The banner state itself stays honest; the engine controller
      // surfaces start failures on the home screen where they belong.
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _import() async {
    final folder = _selected;
    if (folder == null || _importing) return;
    setState(() => _importing = true);
    try {
      final results = await widget.inbound.importTo(folder.path);
      if (!mounted) return;
      setState(() {
        _importing = false;
        _results = results;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _importing = false);
      final l10n = AppLocalizations.of(context);
      await showOperationError(
        context,
        operation: l10n.shareInboundImport,
        error: e.toString(),
      );
    }
  }

  Future<void> _discardAndClose() async {
    await widget.inbound.discard();
    if (mounted) Navigator.of(context).pop();
  }

  String _sizeLabel(int bytes) {
    if (bytes <= 0) return '';
    const units = ['B', 'KB', 'MB', 'GB', 'TB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    final text = value >= 100 || unit == 0
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(1);
    return ' · $text ${units[unit]}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final hasInbound =
        _snapshot.files.isNotEmpty || _snapshot.text != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.shareInboundTitle),
        actions: [
          IconButton(
            onPressed: _importing ? null : _discardAndClose,
            icon: const AppIcon(AppIcons.delete, size: 18),
            tooltip: l10n.shareInboundDiscard,
          ),
        ],
      ),
      body: _results != null
          ? _buildResults(theme, l10n)
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l10n.shareInboundExplainer,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
                if (_loadError != null) ...[
                  Text(
                    _loadError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                // v1.14.0: honest engine-down banner (the
                // old screen just showed "no sync folders yet" while
                // the engine was off). Imports still work from the cached
                // list; syncing begins when the engine runs.
                if (!_engineReady) ...[
                  Card(
                    elevation: 0,
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const AppIcon(AppIcons.power, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.shareInboundEngineOffTitle,
                                  style: theme.textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.shareInboundEngineOffBody,
                            style: theme.textTheme.bodySmall,
                          ),
                          if (_fromCache) ...[
                            const SizedBox(height: 4),
                            Text(
                              l10n.shareInboundCachedListNote,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _starting ? null : _startEngine,
                              icon: _starting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2),
                                    )
                                  : const AppIcon(AppIcons.play, size: 16),
                              label: Text(l10n.shareInboundStartEngine),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (!hasInbound && _loadError == null) ...[
                  Text(
                    l10n.shareInboundEmpty,
                    style: theme.textTheme.bodyMedium,
                  ),
                ] else ...[
                  for (final file in _snapshot.files)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const AppIcon(AppIcons.file, size: 20),
                      title: Text(
                        file.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${file.mime}${_sizeLabel(file.size)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  if (_snapshot.text != null)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const AppIcon(AppIcons.terminal, size: 20),
                      title: Text(l10n.shareInboundSharedText),
                      subtitle: Text(
                        _snapshot.text!,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<FolderConfig>(
                    initialValue: _selected,
                    decoration: InputDecoration(
                      labelText: l10n.shareInboundChooseFolder,
                      border: const OutlineInputBorder(),
                    ),
                    items: _folders
                        .map(
                          (folder) => DropdownMenuItem<FolderConfig>(
                            value: folder,
                            child: Text(
                              folder.label.isNotEmpty
                                  ? '${folder.label} (${folder.path})'
                                  : folder.path,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _selected = value),
                  ),
                  if (_folders.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      // v1.14.0: "no sync folders yet" is only honest when
                      // the engine actually answered; while it is down the
                      // neutral wait-note is shown instead.
                      _engineReady
                          ? l10n.shareInboundNoFolders
                          : l10n.shareInboundEngineOffNoList,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: _engineReady
                            ? theme.colorScheme.error
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          _selected == null || _importing ? null : _import,
                      icon: _importing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const AppIcon(AppIcons.download, size: 16),
                      label: Text(
                        _importing
                            ? l10n.shareInboundImporting
                            : l10n.shareInboundImport,
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _buildResults(ThemeData theme, AppLocalizations l10n) {
    final results = _results!;
    final copiedCount = results.where((r) => r.ok).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          l10n.shareInboundImportSummary(copiedCount),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        for (final result in results)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(
              result.ok ? Icons.check_circle : Icons.error_outline,
              size: 20,
              color: result.ok
                  ? theme.colorScheme.primary
                  : theme.colorScheme.error,
            ),
            title: Text(
              result.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: result.ok
                ? null
                : Text(
                    result.error ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.commonClose),
          ),
        ),
      ],
    );
  }
}
