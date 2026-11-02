/// Ignore-pattern editor (M4): reads the folder's raw .stignore lines via
/// GET /rest/db/ignores, lets the user edit them one per line, and saves
/// with POST /rest/db/ignores. After a successful save the screen re-reads
/// what the engine actually stored (the engine is the source of truth) and
/// can show the engine-EXPANDED pattern set for verification.
///
/// Honesty contract: patterns are saved verbatim (comments preserved —
/// verified); the engine's verbatim errors surface on failure; the expanded
/// view is what the engine reported, not a local reimplementation.
library;

import 'package:flutter/material.dart';

import '../engine/files_controller.dart';
import '../l10n/app_localizations.dart';
import 'common.dart';
import 'app_icon.dart';

class IgnoreEditorScreen extends StatefulWidget {
  const IgnoreEditorScreen({super.key, required this.controller});

  final FilesController controller;

  @override
  State<IgnoreEditorScreen> createState() => _IgnoreEditorScreenState();
}

class _IgnoreEditorScreenState extends State<IgnoreEditorScreen> {
  final TextEditingController _text = TextEditingController();
  bool _showExpanded = false;
  bool _saving = false;
  bool _dirty = false;
  bool _loadedFromEngine = false;

  FilesController get _files => widget.controller;

  /// v1.15.0: appends [patterns] to the editor with de-duplication (active
  /// lines only — comments and blanks never count as existing) and an Undo
  /// snackbar. De-dup matters because the engine treats a repeated pattern
  /// as harmless but the file becomes noisy; the snackbar reports exactly
  /// how many lines landed so "add" never lies about doing something.
  void _appendPatterns(Iterable<String> patterns) {
    final l10n = AppLocalizations.of(context);
    final existing = _text.text
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty && !l.startsWith('#'))
        .toSet();
    final toAdd = patterns.where((p) => !existing.contains(p)).toList();
    if (toAdd.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.ignorePresetAlready)));
      return;
    }
    final previous = _text.text;
    setState(() {
      final current = _text.text;
      _text.text = current.isEmpty
          ? toAdd.join('\n')
          : "${current.endsWith('\n') ? current : '$current\n'}${toAdd.join('\n')}";
      _dirty = true;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(l10n.ignorePresetAdded(toAdd.length)),
        action: SnackBarAction(
          label: l10n.ignoreUndo,
          onPressed: () => setState(() {
            _text.text = previous;
            // Honest dirty state: back to exactly what the engine holds
            // means nothing to save (manual edits before the append are
            // still preserved — and still dirty — through this restore).
            final enginePatterns = _files.ignores?.patterns;
            _dirty = enginePatterns == null ||
                _text.text != enginePatterns.join('\n');
          }),
        ),
      ));
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await _files.loadIgnores();
    if (!mounted || _dirty) return;
    final ignores = _files.ignores;
    if (ignores != null && _files.ignoresState == ReadState.ready) {
      setState(() {
        // patterns are null (not []) when the folder has no .stignore yet —
        // an empty editor is the honest start state in that case.
        _text.text = ignores.patterns.join('\n');
        _loadedFromEngine = true;
      });
    }
  }

  Future<void> _save() async {
    // v1.10.0 (WS2): captured before the awaits; read again only behind the
    // mounted checks below (the object itself stays valid across gaps).
    final l10n = AppLocalizations.of(context);
    final patterns = _text.text
        .split('\n')
        .map((l) => l.trim())
        .toList();
    setState(() => _saving = true);
    final result = await _files.saveIgnores(patterns);
    if (!mounted) return;
    setState(() => _saving = false);
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: l10n.ignoreOperationSave,
        error: result.error,
      );
      return;
    }
    setState(() {
      _dirty = false;
      // Show exactly what the engine stored after the save (re-read inside
      // saveIgnores).
      final stored = _files.ignores;
      if (stored != null) _text.text = stored.patterns.join('\n');
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _files.ignores != null && _files.ignores!.engineError != null
              ? l10n.ignoreSavedWithEngineError(_files.ignores!.engineError!)
              : l10n.ignoreSaved,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final ignores = _files.ignores;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.ignoreTitle),
        actions: [
          IconButton(
            tooltip: l10n.ignoreSaveTooltip,
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const AppIcon(AppIcons.save),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _files,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                l10n.ignoreIntro,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              // v1.10.0 (WS2): .stignore pattern examples stay literal —
              // technical material (spec rule 2).
              Text(
                '!important.txt     (never ignore this file)\n'
                '*.tmp              (ignore all .tmp files)\n'
                'photos/raw         (ignore a subdirectory)\n'
                '# comment          (lines starting with # are comments)',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              // v1.9.0: one-tap presets for the patterns everyone needs.
              // v1.15.0: all chips append with de-dup + Undo.
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in kIgnorePresets)
                    ActionChip(
                      label: Text(preset, style: theme.textTheme.labelMedium),
                      tooltip: l10n.ignoreAppendTooltip(preset),
                      onPressed: () => _appendPatterns([preset]),
                    ),
                ],
              ),
              // ---- v1.15.0: categorized preset groups -------------------
              for (final group in kIgnorePresetGroups) ...[
                const SizedBox(height: 10),
                Text(
                  group.label(l10n),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final preset in group.patterns)
                      ActionChip(
                        label:
                            Text(preset, style: theme.textTheme.labelMedium),
                        tooltip: l10n.ignoreAppendTooltip(preset),
                        onPressed: () => _appendPatterns([preset]),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              switch (_files.ignoresState) {
                ReadState.loading => const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                ReadState.error => Card(
                    color: theme.colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        children: [
                          Text(
                            _files.ignoresError ?? l10n.ignoreReadFailed,
                            style: TextStyle(
                              color: theme.colorScheme.onErrorContainer,
                            ),
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: _load,
                            child: Text(l10n.ignoreRetry),
                          ),
                        ],
                      ),
                    ),
                  ),
                _ => Column(
                    children: [
                      TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
                        controller: _text,
                        maxLines: 12,
                        minLines: 6,
                        style: const TextStyle(fontFamily: 'monospace'),
                        onChanged: (_) => _dirty = true,
                        decoration: InputDecoration(
                          hintText: _loadedFromEngine
                              ? null
                              : l10n.ignoreEmptyHint,
                          border: const OutlineInputBorder(),
                          alignLabelWithHint: true,
                          labelText: l10n.ignorePatternsLabel,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          FilledButton.icon(
                            onPressed: _saving ? null : _save,
                            icon: const AppIcon(AppIcons.save),
                            label: Text(l10n.ignoreSave),
                          ),
                          const SizedBox(width: 8),
                          if (ignores != null && ignores.expanded.isNotEmpty)
                            TextButton.icon(
                              onPressed: () => setState(
                                () => _showExpanded = !_showExpanded,
                              ),
                              icon: Icon(_showExpanded
                                  ? Icons.expand_less
                                  : Icons.expand_more),
                              label: Text(
                                l10n.ignoreExpandedToggle(
                                    ignores.expanded.length),
                              ),
                            ),
                        ],
                      ),
                      if (ignores?.engineError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            l10n.ignoreEngineError(ignores!.engineError!),
                            style: TextStyle(color: theme.colorScheme.error),
                          ),
                        ),
                      if (_showExpanded && ignores != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.ignoreExpandedExplainer,
                                style: theme.textTheme.bodySmall,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ignores.expanded.join('\n'),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
              },
            ],
          );
        },
      ),
    );
  }
}

/// One-tap ignore presets (v1.9.0): the patterns nearly every user ends up
/// wanting. Appended verbatim to the .stignore editor content; Syncthing
/// semantics apply on the next scan (verified in M4). v1.15.0: appending is
/// de-duplicated with an Undo snackbar (see [_IgnoreEditorScreenState]).
const List<String> kIgnorePresets = [
  'node_modules/',
  '.DS_Store',
  'Thumbs.db',
  'build/',
  '~\$*',
];

/// v1.15.0: categorized preset groups, rendered under the quick-add row.
/// Each group carries its own l10n label resolver so the const list stays
/// declarative. Patterns follow the verified engine syntax (trailing slash
/// = directory only; glob matches anywhere in the tree).
class IgnorePresetGroup {
  final String Function(AppLocalizations l10n) label;
  final List<String> patterns;
  const IgnorePresetGroup(this.label, this.patterns);
}

const List<IgnorePresetGroup> kIgnorePresetGroups = [
  IgnorePresetGroup(_vcsGroupLabel, [
    '.git/',
    '.svn/',
    '.hg/',
  ]),
  IgnorePresetGroup(_tempGroupLabel, [
    '*.tmp',
    '*.swp',
    '.~lock.*#',
    '*.crdownload',
    '*.part',
  ]),
  IgnorePresetGroup(_cachesGroupLabel, [
    '__pycache__/',
    '*.pyc',
    '.cache/',
    '.gradle/',
  ]),
];

String _vcsGroupLabel(AppLocalizations l10n) => l10n.ignorePresetGroupVcs;
String _tempGroupLabel(AppLocalizations l10n) => l10n.ignorePresetGroupTemp;
String _cachesGroupLabel(AppLocalizations l10n) =>
    l10n.ignorePresetGroupCaches;
