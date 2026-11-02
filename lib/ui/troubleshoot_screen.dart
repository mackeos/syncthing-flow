/// Syncthing Flow — Troubleshoot (M6, LocalSend's symptom→fix pattern).
///
/// Plain-language symptom cards with concrete resolutions. No raw logs here —
/// that is Diagnostics' job. Human-first language by design.
library;

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'app_icon.dart';

class TroubleshootScreen extends StatelessWidget {
  const TroubleshootScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.troubleTitle)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        children: [
          Text(
            l10n.troubleTagline,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          // v1.10.0 (WS2): copy extracted to the ARB catalog (trouble*).
          _SymptomCard(
            glyph: AppIcons.devices,
            symptom: l10n.troubleDeviceMissingSymptom,
            solution: l10n.troubleDeviceMissingSolution,
          ),
          _SymptomCard(
            glyph: AppIcons.link,
            symptom: l10n.troubleWaitingToConnectSymptom,
            solution: l10n.troubleWaitingToConnectSolution,
          ),
          _SymptomCard(
            glyph: AppIcons.pause,
            symptom: l10n.troubleBackgroundSyncSymptom,
            solution: l10n.troubleBackgroundSyncSolution,
          ),
          _SymptomCard(
            glyph: AppIcons.folderOff,
            symptom: l10n.troublePermissionSymptom,
            solution: l10n.troublePermissionSolution,
          ),
          _SymptomCard(
            glyph: AppIcons.warning,
            symptom: l10n.troubleConflictSymptom,
            solution: l10n.troubleConflictSolution,
          ),
          _SymptomCard(
            glyph: AppIcons.key,
            symptom: l10n.troubleCertSymptom,
            solution: l10n.troubleCertSolution,
          ),
        ],
      ),
    );
  }
}

class _SymptomCard extends StatelessWidget {
  const _SymptomCard({
    required this.glyph,
    required this.symptom,
    required this.solution,
  });

  final List<List<dynamic>> glyph;
  final String symptom;
  final String solution;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(glyph, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(symptom, style: theme.textTheme.titleSmall),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(solution, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
