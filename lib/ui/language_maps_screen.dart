/// Language maps manager (v1.10.0 WS4).
///
/// The customization flow: export the example map (the full string
/// catalog with English text), edit values offline, re-import. Maps ride
/// the SAF bridge (no file_picker; share_plus policy unchanged). Validation
/// happens at import: unknown keys, plural keys and placeholder mismatches
/// are reported per-key and never crash the app — the map simply installs
/// with its usable subset.
library;

import 'package:flutter/material.dart';

import '../app_version.dart';
import '../i18n/language_map.dart';
import '../l10n/app_localizations.dart';
import '../storage/storage_bridge.dart';
import 'app_icon.dart';
import 'common.dart';

class LanguageMapsScreen extends StatefulWidget {
  const LanguageMapsScreen({super.key, required this.maps});

  final LanguageMapStore maps;

  @override
  State<LanguageMapsScreen> createState() => _LanguageMapsScreenState();
}

class _LanguageMapsScreenState extends State<LanguageMapsScreen> {
  final StorageBridge _storage = StorageBridge();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.maps,
      builder: (context, _) {
        final installed = widget.maps.maps.values.toList()
          ..sort((a, b) => a.languageCode.compareTo(b.languageCode));
        return Scaffold(
          appBar: AppBar(title: Text(l10n.lmapTitle)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.lmapIntro(kAppVersion),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('lmap-export-template'),
                      onPressed: _busy ? null : _exportTemplate,
                      icon: const AppIcon(AppIcons.download, size: 18),
                      label: Text(l10n.lmapExportTemplateAction),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('lmap-import'),
                      onPressed: _busy ? null : _importMap,
                      icon: const AppIcon(AppIcons.import, size: 18),
                      label: Text(l10n.lmapImportAction),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (installed.isEmpty)
                Text(
                  l10n.lmapEmpty,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                for (final map in installed)
                  _MapCard(
                    map: map,
                    onRemove: _busy ? null : () => _remove(map),
                  ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _exportTemplate() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final uri = await _storage.createBackupFile(
          suggestedName:
              'syncthing-flow-language-map-template-$kAppVersion.json',
          mime: 'application/json');
      if (!mounted) return;
      if (uri == null) {
        setState(() => _busy = false);
        return;
      }
      await _storage
          .writeTextFile(uri, widget.maps.exportTemplate(targetLanguage: 'en'));
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.lmapExportSuccess)),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      await showOperationError(context,
          operation: l10n.lmapOperationExport, error: e);
    }
  }

  Future<void> _importMap() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final uri = await _storage.openBackupFile(mime: '*/*');
      if (!mounted) return;
      if (uri == null) {
        setState(() => _busy = false);
        return;
      }
      final raw = await _storage.readTextFile(uri);
      if (!mounted) return;
      final result = widget.maps.installFromJson(raw);
      if (!mounted) return;
      setState(() => _busy = false);
      if (!result.ok) {
        await showOperationError(context,
            operation: l10n.lmapOperationImport, error: result.fatalError);
        return;
      }
      final map = result.map!;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.lmapImportSuccessTitle),
          content: Text(l10n.lmapImportSuccessBody(
            map.name,
            map.languageCode,
            (map.coverage * 100).toStringAsFixed(0),
            map.warnings.length,
          )),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AppLocalizations.of(context).commonClose),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      await showOperationError(context,
          operation: l10n.lmapOperationImport, error: e);
    }
  }

  Future<void> _remove(LanguageMapData map) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.lmapRemoveConfirmTitle,
      message: l10n.lmapRemoveConfirmMessage(map.name, map.languageCode),
      confirm: l10n.lmapRemoveConfirmAction,
    );
    if (!confirmed || !mounted) return;
    widget.maps.remove(map.languageCode);
  }
}

class _MapCard extends StatelessWidget {
  const _MapCard({required this.map, this.onRemove});

  final LanguageMapData map;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: const AppIcon(AppIcons.global),
        title: Text('${map.name} (${map.languageCode})'),
        subtitle: Text(
          '${l10n.lmapCoveragePercent((map.coverage * 100).toStringAsFixed(0))} · '
          '${l10n.lmapEntryCount(map.entries.length)}'
          '${map.warnings.isEmpty ? '' : ' · ${l10n.lmapWarningsCount(map.warnings.length)}'}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: IconButton(
          tooltip: l10n.lmapRemoveTooltip,
          icon: const AppIcon(AppIcons.delete),
          onPressed: onRemove,
        ),
      ),
    );
  }
}
