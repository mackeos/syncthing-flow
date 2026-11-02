/// Update dialog (v1.12.0).
///
/// Opens from the About "Check for update" button and mirrors the changelog
/// dialog's structure (header row + divider + scrollable body). The check
/// runs on open — pressing the button means "check" — and the body renders
/// exactly what the last attempt observed: checking / failed (with the
/// technical detail) / up to date / the found release (name, date, expected
/// SHA-256, notes rendered with the changelog renderer, browser deep-link
/// download). The weekly auto-check toggle and its info line live here too,
/// replacing the retired big Updates card.
///
/// State contract: the DIALOG owns the check attempt; the host owns the
/// persisted state. Results flow back through [onChecked] (both success and
/// failure — the host keeps its last successful outcome and persists it),
/// the toggle through [onAutoCheckChanged].
library;

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_version.dart';
import '../engine/update_check.dart';
import '../l10n/app_localizations.dart';
import 'changelog_dialog.dart';
import 'common.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.checker,
    required this.initialResult,
    required this.initialError,
    required this.lastChecked,
    required this.autoCheckWeekly,
    required this.onChecked,
    required this.onAutoCheckChanged,
  });

  final UpdateChecker checker;

  /// Last successful check outcome (restored state), may be null.
  final UpdateCheckResult? initialResult;

  /// Error of the most recent failed attempt, may be null.
  final String? initialError;

  final DateTime? lastChecked;
  final bool autoCheckWeekly;

  /// Called after every completed attempt. The host persists successful
  /// outcomes and keeps its found-state; failures only record the error.
  final void Function(UpdateCheckResult result) onChecked;

  final void Function(bool value) onAutoCheckChanged;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _checking = false;
  UpdateCheckResult? _result;
  String? _error;
  DateTime? _lastChecked;
  late bool _auto = widget.autoCheckWeekly;

  @override
  void initState() {
    super.initState();
    _result = widget.initialResult;
    _error = widget.initialError;
    _lastChecked = widget.lastChecked;
    // Pressing "Check for update" means check: always run a fresh one.
    _runCheck();
  }

  Future<void> _runCheck() async {
    if (_checking) return;
    setState(() => _checking = true);
    final result = await widget.checker.check();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _lastChecked = DateTime.now();
      if (result.succeeded) {
        _result = result;
        _error = null;
      } else {
        _error = result.error ?? 'unknown error';
      }
    });
    widget.onChecked(result);
  }

  Future<void> _downloadApk(String url) async {
    final l10n = AppLocalizations.of(context);
    try {
      final ok = await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
      if (!ok && mounted) {
        await showOperationError(
          context,
          operation: l10n.settingsOperationOpenLink,
          error: l10n.settingsOpenLinkError(url),
        );
      }
    } catch (e) {
      if (mounted) {
        await showOperationError(
          context,
          operation: l10n.settingsOperationOpenLink,
          error: e.toString(),
        );
      }
    }
  }

  String _formatDay(DateTime time) {
    final m = time.month.toString().padLeft(2, '0');
    final d = time.day.toString().padLeft(2, '0');
    return '${time.year}-$m-$d';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final result = _result;
    final found = result != null && result.isNewer && result.feed != null;
    return Dialog(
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
                      l10n.settingsUpdatesTitle,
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
                    tooltip: l10n.commonClose,
                  ),
                ],
              ),
              const Divider(height: 16),
              Expanded(
                child: ListView(
                  shrinkWrap: false,
                  children: [
                    if (_checking)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 12),
                            Text(l10n.settingsUpdatesChecking),
                          ],
                        ),
                      )
                    else if (_error != null) ...[
                      Text(
                        l10n.settingsUpdatesCheckFailedShort,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: SelectableText(
                          _error!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'monospace',
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ] else if (found) ...[
                      _FoundUpdateBlock(
                        feed: result.feed!,
                        onDownload: _downloadApk,
                      ),
                    ] else if (result != null)
                      Text(
                        l10n.settingsUpdatesUpToDate(kAppVersion),
                        style: theme.textTheme.bodyMedium,
                      )
                    else
                      Text(
                        l10n.settingsUpdatesNeverChecked,
                        style: theme.textTheme.bodyMedium,
                      ),
                    if (_lastChecked != null && !_checking)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          l10n.settingsUpdatesLastChecked(
                            _formatDay(_lastChecked!),
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    const Divider(height: 24),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: _auto,
                      onChanged: (value) {
                        setState(() => _auto = value);
                        widget.onAutoCheckChanged(value);
                      },
                      title: Text(
                        l10n.settingsUpdatesAutoLabel,
                        style: theme.textTheme.bodyMedium,
                      ),
                      subtitle: Text(
                        l10n.settingsUpdatesAutoHint,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _checking ? null : _runCheck,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: Text(
                          _checking
                              ? l10n.settingsUpdatesChecking
                              : l10n.settingsUpdatesCheckNow,
                        ),
                      ),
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

/// The found-release block: version headline, release name/date, expected
/// SHA-256 (LTR + monospace), notes rendered with the changelog renderer
/// (English release history is LTR-pinned per standing rule), and the
/// browser deep-link download button.
class _FoundUpdateBlock extends StatelessWidget {
  const _FoundUpdateBlock({required this.feed, required this.onDownload});

  final UpdateFeedInfo feed;
  final void Function(String url) onDownload;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsUpdatesAvailableTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'v${feed.version}',
          style: theme.textTheme.titleSmall,
        ),
        if (feed.releaseName?.isNotEmpty == true &&
            feed.releaseName != 'v${feed.version}')
          Text(
            feed.releaseName!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (feed.publishedAt != null && feed.publishedAt!.length >= 10)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              l10n.settingsUpdatesReleased(feed.publishedAt!.substring(0, 10)),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        if (feed.expectedSha256 != null) ...[
          const SizedBox(height: 8),
          Text(
            l10n.settingsUpdatesExpectedSha,
            style: theme.textTheme.labelSmall,
          ),
          // Technical digest: LTR + monospace in every app language.
          Directionality(
            textDirection: TextDirection.ltr,
            child: SelectableText(
              feed.expectedSha256!,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
        if (feed.notesBody != null && feed.notesBody!.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          // Release notes are English-only release history (standing rule) —
          // pin LTR like the changelog dialog and reuse its renderer.
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: parseChangelogMarkdown(feed.notesBody!, context),
            ),
          ),
        ],
        if (feed.apkUrl != null) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => onDownload(feed.apkUrl!),
              icon: const Icon(Icons.download, size: 16),
              label: Text(l10n.settingsUpdatesDownload),
            ),
          ),
        ],
      ],
    );
  }
}
