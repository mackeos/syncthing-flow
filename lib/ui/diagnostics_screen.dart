/// Syncthing Flow — Diagnostics (M6, "for everyone" principle).
///
/// Everything engineering-flavored lives here, one deliberate hop from
/// Settings: the REST transport state, endpoint/paths, device identity and
/// the live engine log. The Home tab stays human; this page stays honest.
///
/// v1.11.4 (D28):
///  * The header no longer hardcodes the engine version — it shows the LIVE
///    engine version when the engine has reported one and falls back to the
///    pinned identity constant otherwise. The old literal froze at v2.1.6
///    when v1.11.2 bumped the engine (a stale-identity regression).
///  * The log console gained Copy and Save actions (deliberately no share
///    button — copy for quick paste, save writes a `.log` via SAF). Both sit
///    full-width inside the log panel, inside the screen safe zone.
///  * Every string on this screen is registered in the l10n catalog as an
///    English-only technical key (technical strings are never
///    translated — app_fa.arb omits them, so Persian users keep English) —
///    which ALSO makes them overridable through the custom language map
///    (Settings ▸ Language maps) for anyone who wants translations there.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_version.dart';
import '../engine/engine_controller.dart';
import '../engine/engine_state.dart';
import '../l10n/app_localizations.dart';
import '../storage/storage_bridge.dart';
import 'app_icon.dart';

class DiagnosticsScreen extends StatelessWidget {
  const DiagnosticsScreen({super.key, required this.controller, this.storage});

  final EngineController controller;

  /// Injectable for widget tests; production uses the default channel.
  final StorageBridge? storage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.diagTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _IdentityCard(controller: controller),
          const SizedBox(height: 12),
          RestInfoView(controller: controller),
          const SizedBox(height: 12),
          LogConsoleView(controller: controller, storage: storage),
        ],
      ),
    );
  }
}

/// The engine version the header should display: the LIVE reported version
/// when present, the pinned identity constant otherwise. Normalized without
/// the leading "v" so both sources render identically.
String diagnosticsEngineVersionLabel(EngineController controller) {
  final live = controller.version?.version;
  if (live != null && live.isNotEmpty) {
    return live.startsWith('v') ? live.substring(1) : live;
  }
  return kPinnedEngineVersion;
}

class _IdentityCard extends StatelessWidget {
  const _IdentityCard({required this.controller});

  final EngineController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final deviceId = controller.localDeviceId;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.diagThisDeviceTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            if (deviceId == null)
              Text(
                l10n.diagDeviceIdHint,
                style: theme.textTheme.bodySmall,
              )
            else
              Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      deviceId,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontFamily: 'monospace'),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.diagCopyDeviceIdTooltip,
                    onPressed: () {
                      // Same clipboard path as the devices screen.
                      Clipboard.setData(ClipboardData(text: deviceId));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.diagDeviceIdCopied)),
                      );
                    },
                    icon: const AppIcon(AppIcons.copy, size: 18),
                  ),
                ],
              ),
            const SizedBox(height: 4),
            Text(
              l10n.diagRunningLine(
                kAppVersionLabel,
                diagnosticsEngineVersionLabel(controller),
              ),
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// REST transport state + endpoint + binary provenance. Technical by design;
/// shown here instead of the Home tab (M6 restructure).
class RestInfoView extends StatelessWidget {
  const RestInfoView({super.key, required this.controller});

  final EngineController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final auth = controller.restAuthState;
    final (label, color, glyph) = switch (auth) {
      RestAuthState.notChecked => (
          l10n.diagRestNotChecked,
          theme.colorScheme.outline,
          AppIcons.help,
        ),
      RestAuthState.authenticated => (
          l10n.diagRestAuthenticated,
          Colors.green.shade700,
          AppIcons.verified,
        ),
      RestAuthState.unauthenticated => (
          l10n.diagRestRejected,
          theme.colorScheme.error,
          AppIcons.shield,
        ),
      RestAuthState.failed => (
          l10n.diagRestUnreachable,
          theme.colorScheme.error,
          AppIcons.wifiOff,
        ),
    };
    final gui = controller.guiConfig;
    final binary = controller.bootstrapInfo;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(glyph, size: 20, color: color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(color: color),
                  ),
                ),
                IconButton(
                  tooltip: l10n.diagRestRetryTooltip,
                  onPressed: controller.engineState.status == EngineStatus.active
                      ? controller.refreshRestInfo
                      : null,
                  icon: const AppIcon(AppIcons.refresh),
                ),
              ],
            ),
            if (controller.restFailureDetail != null)
              Text(
                controller.restFailureDetail!,
                style: theme.textTheme.bodySmall,
              ),
            if (gui != null)
              _KeyValue(
                label: l10n.diagEndpointLabel,
                value: l10n.diagEndpointValue(gui.guiAddress),
                mono: true,
              ),
            if (binary != null)
              _KeyValue(
                label: l10n.diagEngineLabel,
                value: '${binary.abi} · ${binary.binaryPath}',
                mono: true,
              ),
            if (binary != null && binary.versionName.isNotEmpty) ...[
              _KeyValue(
                label: l10n.diagAppBuildLabel,
                value:
                    l10n.diagAppBuildValue(binary.versionName, binary.versionCode) +
                    (binary.versionName == kAppVersion
                        ? ''
                        : l10n.diagAppBuildMismatch),
                mono: true,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Live engine log console. Raw, monospaced, selectable — the honest view of
/// what the engine prints, deliberately off the Home tab.
///
/// v1.11.4: Copy + Save row under the log. The shared payload is a small
/// diagnostic bundle (app identity, engine version, device ID, REST state,
/// timestamp) followed by the verbatim engine output — engine text is never
/// translated (standing rule). Save writes a `.log` file the user
/// names via the system SAF dialog; the engine log is a log, so `.log` with
/// `text/plain` keeps it openable everywhere.
class LogConsoleView extends StatelessWidget {
  const LogConsoleView({super.key, required this.controller, this.storage});

  final EngineController controller;

  /// Injectable for widget tests; production uses the default channel.
  final StorageBridge? storage;

  /// Builds the exportable payload. Exposed for tests.
  String buildLogPayload() {
    final buffer = StringBuffer();
    buffer.writeln('Syncthing Flow engine log');
    buffer.writeln('App: $kAppVersionLabel');
    buffer.writeln(
      'Engine: ${controller.version?.version ?? kPinnedEngineLabel} '
      '(pinned $kPinnedEngineLabel)',
    );
    final deviceId = controller.localDeviceId;
    if (deviceId != null) buffer.writeln('Device ID: $deviceId');
    buffer.writeln('REST: ${controller.restAuthState.name}');
    buffer.writeln(
      'Exported: ${DateTime.now().toUtc().toIso8601String()} '
      '(${controller.logs.length} lines)',
    );
    buffer.writeln('---');
    for (final line in controller.logs) {
      buffer.writeln(line);
    }
    return buffer.toString();
  }

  Future<void> _copy(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    try {
      await Clipboard.setData(ClipboardData(text: buildLogPayload()));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.diagLogCopied)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.diagLogCopyFailed(e.toString()))),
        );
      }
    }
  }

  Future<void> _save(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final bridge = storage ?? StorageBridge();
      final now = DateTime.now();
      String two(int n) => n.toString().padLeft(2, '0');
      final suggested = 'syncthing-flow-engine-log'
          '-${now.year}${two(now.month)}${two(now.day)}'
          '-${two(now.hour)}${two(now.minute)}.log';
      final uri = await bridge.createBackupFile(
        suggestedName: suggested,
        mime: 'text/plain',
      );
      if (uri == null) return; // user cancelled the SAF dialog — no result
      await bridge.writeTextFile(uri, buildLogPayload());
      messenger?.showSnackBar(SnackBar(content: Text(l10n.diagLogSaved)));
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(content: Text(l10n.diagLogSaveFailed(e.toString()))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final hasLogs = controller.logs.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(l10n.diagLogTitle, style: theme.textTheme.titleSmall),
                const Spacer(),
                Text(
                  l10n.diagLogLineCount(controller.logs.length),
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(minHeight: 120, maxHeight: 260),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              width: double.infinity,
              child: !hasLogs
                  ? Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        l10n.diagLogEmpty,
                        style: theme.textTheme.bodySmall,
                      ),
                    )
                  : SingleChildScrollView(
                      reverse: true,
                      child: SelectableText(
                        controller.logs.join('\n'),
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontFamily: 'monospace'),
                      ),
                    ),
            ),
            const SizedBox(height: 8),
            // Full-width action row inside the panel (the
            // actions sit under the log, spanning the safe zone).
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: hasLogs ? () => _copy(context) : null,
                    icon: const AppIcon(AppIcons.copy, size: 16),
                    label: Text(l10n.diagLogCopyButton),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: hasLogs ? () => _save(context) : null,
                    icon: const AppIcon(AppIcons.file, size: 16),
                    label: Text(l10n.diagLogSaveButton),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue({required this.label, required this.value, this.mono = false});

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(label, style: theme.textTheme.bodySmall),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: mono
                  ? theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')
                  : theme.textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
