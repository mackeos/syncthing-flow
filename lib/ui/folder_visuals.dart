/// Shared folder-status visuals (v1.6.0).
///
/// The live folder state presentation moved from the old Home dashboard
/// panel to the Folders screen; the state→(label, color) mapping and the
/// badge widget are shared so Folders and FolderDetail read identically.
/// Fixed palette stays theme-independent: green = healthy, amber = busy,
/// red = error, grey = idle/paused.
library;

import 'package:flutter/material.dart';

import '../engine/sync_models.dart';
import '../l10n/app_localizations.dart';

/// Maps live folder state to a (label, color) pair. Never invents states:
/// unknown engine states surface verbatim, upper-cased.
///
/// v1.10.0 (WS2): the human status labels are localized via [l10n]; raw
/// engine states (the default case) stay verbatim English (design rule:
/// engine output is never translated).
(String, Color) folderStateVisual({
  required FolderStatus? status,
  required bool paused,
  required String? error,
  required AppLocalizations l10n,
}) {
  if (error != null) return (l10n.fvisReadError, const Color(0xFFB3261E));
  if (paused) return (l10n.fvisPaused, const Color(0xFF6B7280));
  final s = status;
  if (s == null) return (l10n.fvisNoData, const Color(0xFF6B7280));
  if (s.invalid != null && s.invalid!.isNotEmpty) {
    return (l10n.fvisInvalid, const Color(0xFFB3261E));
  }
  if (s.error != null && s.error!.isNotEmpty) {
    return (l10n.fvisError, const Color(0xFFB3261E));
  }
  switch (s.state) {
    case 'idle':
      return (l10n.fvisUpToDate, const Color(0xFF15803D));
    case 'syncing' || 'sync-preparing' || 'sync-waiting':
      return (l10n.fvisSyncing, const Color(0xFFB45309));
    case 'scanning' || 'scan-waiting':
      return (l10n.fvisScanning, const Color(0xFFB45309));
    case 'error':
      return (l10n.fvisError, const Color(0xFFB3261E));
    default:
      return (s.state.toUpperCase(), const Color(0xFF6B7280));
  }
}

/// True when the folder state should render a progress bar (syncing family
/// or any outstanding bytes).
bool folderShowsProgress(FolderStatus? status) {
  if (status == null) return false;
  if (status.needBytes > 0) return true;
  return switch (status.state) {
    'syncing' || 'sync-preparing' || 'sync-waiting' => true,
    _ => false,
  };
}

/// Completion fraction (0..1) of the folder's global byte set; null when
/// unknowable (no status or empty folder).
double? folderProgress(FolderStatus? status) {
  final s = status;
  if (s == null || s.globalBytes <= 0) return null;
  return ((s.globalBytes - s.needBytes) / s.globalBytes).clamp(0.0, 1.0);
}

/// Small rounded status chip used on folder and device cards.
class MiniBadge extends StatelessWidget {
  const MiniBadge({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
