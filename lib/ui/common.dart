/// Small shared UI pieces for the M3 management screens: destructive-action
/// confirmations (every destructive operation requires an
/// explicit confirmation) and section headers with consistent typography.
library;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Asks for confirmation; returns true only when the user pressed [confirm].
Future<bool> confirmDestructiveAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String? cancel,
  bool isDangerous = true,
}) async {
  final theme = Theme.of(context);
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancel ?? AppLocalizations.of(context).commonCancel),
        ),
        FilledButton(
          style: isDangerous
              ? FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                )
              : null,
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return result == true;
}

/// Modal error surface used after failed operations — shows the engine's
/// verbatim error text; never a generic "something went wrong".
Future<void> showOperationError(
  BuildContext context, {
  required String operation,
  required Object? error,
}) {
  final l10n = AppLocalizations.of(context);
  final detail = switch (error) {
    null => l10n.commonNoDetailReported,
    '' => l10n.commonNoDetailReported,
    _ => '$error',
  };
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.commonOperationFailed(operation)),
      content: SingleChildScrollView(child: Text(detail)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(AppLocalizations.of(context).commonClose),
        ),
      ],
    ),
  );
}

/// v1.11.2: bounded recheck for permission-like native state that the OS
/// settles asynchronously.
///
/// Runs [probe] immediately, then once after each delay in [delays],
/// stopping early as soon as it returns true. This kills the race a single
/// post-request re-read loses: the system applies a grant/exemption a beat
/// AFTER the app resumes (regression on v1.11.1+20 — the battery card and
/// the folders Add-folder flow needed a tab flip to catch up, because the
/// only re-read ran while the user was still inside the system page, or in
/// the instant before the system had committed the change).
///
/// The probe must be idempotent, cheap, and update whatever UI state it
/// reflects; the boolean answer says "the waited-for state is now known
/// good". Exhausting the schedule without a true answer is NOT an error —
/// the caller's UI simply keeps showing the last observed state.
Future<void> recheckUntil(
  Future<bool> Function() probe, {
  List<Duration> delays = const [
    Duration(seconds: 1),
    Duration(seconds: 3),
    Duration(seconds: 6),
  ],
}) async {
  if (await probe()) return;
  for (final delay in delays) {
    await Future<void>.delayed(delay);
    if (await probe()) return;
  }
}

/// Groups an integer with thousands separators: 1024 → "1,024",
/// 2048576 → "2,048,576". Pure Dart (no intl dependency).
///
/// v1.8.1: the Folders card and the folder-detail sync card render file
/// counts in a locked form — "1,024 / 2,048 files" — which needs
/// stable digit grouping independent of the device locale.
String groupThousands(int n) {
  final negative = n < 0;
  final digits = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    buf.write(digits[i]);
    if (remaining > 1 && remaining % 3 == 1) buf.write(',');
  }
  return negative ? '-$buf' : buf.toString();
}

/// Standard header for grouped sections on the management screens.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
