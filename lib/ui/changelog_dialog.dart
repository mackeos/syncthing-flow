/// Changelog dialog (v1.9.0).
///
/// Opens ONLY from a tap on the Changelog button in the About section —
/// there is deliberately no auto-popup on update. Renders the bundled
/// assets/CHANGELOG.md with a small dependency-free renderer: `#`/`##`/`###`
/// headings, `- ` bullets, and plain paragraphs. Content is the complete
/// release history from the first delivery, so long-time users can see how
/// far the app has come in one place.
library;

import 'package:flutter/material.dart';

import '../app_version.dart';

/// Loads and shows the full changelog. [assetPath] is injectable for tests.
Future<void> showChangelogDialog(
  BuildContext context, {
  String assetPath = 'assets/CHANGELOG.md',
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _ChangelogDialog(assetPath: assetPath),
  );
}

class _ChangelogDialog extends StatefulWidget {
  const _ChangelogDialog({required this.assetPath});

  final String assetPath;

  @override
  State<_ChangelogDialog> createState() => _ChangelogDialogState();
}

class _ChangelogDialogState extends State<_ChangelogDialog> {
  String? _error;
  List<Widget> _blocks = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await DefaultAssetBundle.of(context)
          .loadString(widget.assetPath);
      if (!mounted) return;
      setState(() => _blocks = parseChangelogMarkdown(raw, context));
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // v1.10.0 ruling: the changelog is English-only release history —
    // pin the whole subtree to LTR so an RTL app language can never mirror
    // or bidi-scramble it.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Dialog(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 560,
            maxHeight: MediaQuery.of(context).size.height * 0.85,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Changelog',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    Text(
                      kAppVersionLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                const Divider(height: 16),
                Expanded(
                  child: _error != null
                      ? ListView(
                          children: [
                            Text(
                              'Could not load the changelog: $_error',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.error,
                              ),
                            ),
                          ],
                        )
                      : ListView(shrinkWrap: false, children: _blocks),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dependency-free renderer for the small markdown subset the changelog uses.
/// Exported for tests.
List<Widget> parseChangelogMarkdown(String raw, BuildContext context) {
  final theme = Theme.of(context);
  final blocks = <Widget>[];
  for (final line0 in raw.split('\n')) {
    final line = line0.trimRight();
    if (line.trim().isEmpty) continue;
    if (line.startsWith('## ')) {
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 4),
          child: Text(
            line.substring(3).trim(),
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      );
    } else if (line.startsWith('### ')) {
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 2),
          child: Text(
            line.substring(4).trim(),
            style: theme.textTheme.titleSmall,
          ),
        ),
      );
    } else if (line.startsWith('# ')) {
      continue; // Document title — the dialog header already says it.
    } else if (line.trim().startsWith('- ')) {
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(left: 12, bottom: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('•  ', style: theme.textTheme.bodyMedium),
              Expanded(
                child: Text(
                  _stripInlineBold(line.trim().substring(2)),
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 4),
          child: Text(
            _stripInlineBold(line.trim()),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
  }
  return blocks;
}

/// `**bold**` markers are rendered as plain text without the asterisks —
/// emphasis inside bullets is rare in this document and a full inline
/// renderer would add weight without value.
String _stripInlineBold(String text) => text.replaceAll('**', '');
