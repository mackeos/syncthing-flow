/// Devices management screen (M3): device list with connection state,
/// add/edit/remove via the verified config REST API, incoming pairing
/// requests (accept/ignore), and the local device ID card with QR + share.
///
/// QR rendering uses the pure-Dart `qr` package drawn with a CustomPainter —
/// no network, no WebView. Camera-based QR *scanning* is deliberately NOT in
/// M3 (recorded in docs/MILESTONES.md): manual entry and share-sheet handoff
/// are the honest paths until the camera milestone.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr/qr.dart';

import '../engine/dashboard_controller.dart';
import '../engine/device_id.dart';
import '../engine/sync_config_controller.dart';
import '../engine/sync_models.dart';
import '../l10n/app_localizations.dart';
import '../storage/storage_bridge.dart';
import 'brand_mark.dart';
import 'common.dart';
import 'theme.dart';
import 'qr_scanner_screen.dart';
import 'app_icon.dart';

/// Opens the shared add/edit device form (v1.9.0: public so tests and future
/// entry points reuse one path; the two internal call sites route here).
Future<void> showDeviceForm(
BuildContext context, {
required SyncConfigController config,
DeviceConfig? existing,
PendingDevice? offer,
}) async {
await showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  // v1.16.0 (A2): same status-bar fix as the folder form sheet.
  useSafeArea: true,
  builder: (_) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
    child: _DeviceFormSheet(config: config, existing: existing, offer: offer),
  ),
);
}

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({
    super.key,
    required this.config,
    required this.storage,
    this.dashboard,
    this.engineActive = true,
    this.restReady = true,
    this.appearance,
  });

  final SyncConfigController config;

  /// Platform services used by the local device card (share sheet).
  final StorageBridge storage;

  /// Live connection states for the device cards (null in some tests).
  final DashboardController? dashboard;

  final bool engineActive;
  final bool restReady;

  /// v1.9.0: appearance controller so the empty-state watermark follows the
  /// selected palette (same living-mark fix as the hero mark). Null falls
  /// back to the Flow ink for the resolved brightness.
  final AppearanceController? appearance;

  bool get _canManage => engineActive && restReady;

  /// v1.9.0: pause/resume every REMOTE device (self excluded by the build
  /// list). Confirmed first; per-device engine errors are collected and
  /// surfaced verbatim instead of a fabricated blanket success.
  Future<void> _setAllDevicesPaused(BuildContext context, bool paused) async {
    final targets = config.devices
        .where((d) => d.deviceId != config.localDeviceId)
        .toList();
    if (targets.isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: paused ? l10n.devicePauseAllTitle : l10n.deviceResumeAllTitle,
      message: paused
          ? l10n.devicePauseAllMessage
          : l10n.deviceResumeAllMessage,
      confirm: paused ? l10n.devicePauseAllConfirm : l10n.deviceResumeAllConfirm,
      isDangerous: false,
    );
    if (!confirmed || !context.mounted) return;
    final failures = <String>[];
    for (final device in targets) {
      try {
        // v1.19.0 (F1): copyWith carries every configured field through the
        // PATCH — the bare constructor wiped caps/allowedNetworks/untrusted.
        await config.updateDevice(device.copyWith(paused: paused));
      } catch (e) {
        failures.add('${device.name.isEmpty ? device.deviceId.substring(0, 7) : device.name}: $e');
      }
    }
    if (!context.mounted) return;
    if (failures.isNotEmpty) {
      await showOperationError(
        context,
        operation: paused
            ? l10n.devicePausingOperation
            : l10n.deviceResumingOperation,
        error: failures.join('\n'),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(paused
            ? l10n.deviceAllPaused
            : l10n.deviceAllResumed),
      ));
    }
  }

  void _showDisabledHint(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).deviceManageDisabledHint,
        ),
      ),
    );
  }

  Future<void> _openAddSheet(BuildContext context, {PendingDevice? offer}) async {
    if (!_canManage) {
      _showDisabledHint(context);
      return;
    }
    await showDeviceForm(context, config: config, offer: offer);
  }

  Future<void> _openEditSheet(BuildContext context, DeviceConfig device) async {
    if (!_canManage) {
      _showDisabledHint(context);
      return;
    }
    await showDeviceForm(context, config: config, existing: device);
  }

  Future<void> _removeDevice(BuildContext context, DeviceConfig device) async {
    if (!_canManage) {
      _showDisabledHint(context);
      return;
    }
    final name = device.name.isEmpty
        ? device.deviceId.substring(0, 7)
        : device.name;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.deviceRemoveTitle(name),
      message: l10n.deviceRemoveMessage,
      confirm: l10n.deviceRemoveAction,
    );
    if (!confirmed) return;
    final result = await config.deleteDevice(device.deviceId);
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.deviceRemovingOperation, error: result.error);
    }
  }

  Future<void> _acceptPairing(BuildContext context, PendingDevice offer) async {
    if (!_canManage) {
      _showDisabledHint(context);
      return;
    }
    await showDeviceForm(context, config: config, offer: offer);
  }

  Future<void> _ignorePairing(BuildContext context, PendingDevice offer) async {
    final name = offer.name.isEmpty
        ? offer.deviceId.substring(0, 7)
        : offer.name;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.deviceIgnorePairingTitle,
      message: l10n.deviceIgnorePairingMessage(name),
      confirm: l10n.deviceIgnoreAction,
    );
    if (!confirmed) return;
    final result = await config.dismissPendingDevice(offer.deviceId);
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.deviceIgnoringOperation, error: result.error);
    }
  }

  Future<void> _togglePause(BuildContext context, DeviceConfig device) async {
    if (!_canManage) {
      _showDisabledHint(context);
      return;
    }
    final l10n = AppLocalizations.of(context);
    // v1.19.0 (F1): copyWith carries every configured field through the
    // PATCH — the bare constructor wiped caps/allowedNetworks/untrusted.
    final result = await config.updateDevice(device.copyWith(paused: !device.paused));
    if (!context.mounted) return;
    if (result.isFailed) {
      await showOperationError(context, operation: l10n.deviceUpdatingOperation, error: result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        title: Text(l10n.deviceScreenTitle, style: theme.textTheme.titleLarge),
        actions: [
          PopupMenuButton<String>(
            tooltip: l10n.deviceActionsTooltip,
            icon: const AppIcon(AppIcons.more),
            onSelected: (value) {
              if (value == 'pause-all') _setAllDevicesPaused(context, true);
              if (value == 'resume-all') _setAllDevicesPaused(context, false);
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'pause-all',
                child: Text(l10n.devicePauseAllMenu),
              ),
              PopupMenuItem(
                value: 'resume-all',
                child: Text(l10n.deviceResumeAllMenu),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _canManage ? () => _openAddSheet(context) : () => _showDisabledHint(context),
        icon: const AppIcon(AppIcons.personAdd),
        label: Text(l10n.deviceAddAction),
      ),
      body: ListenableBuilder(
        listenable: config,
        builder: (context, _) {
          final offers = config.pendingDevices;
          final localId = config.localDeviceId;
          // /rest/config/devices includes THIS device; it already has its own
          // "This device" card above and must never appear as a removable
          // known device (v1.5.x defect: the self entry could
          // not be removed and ghosted as a disconnected node elsewhere).
          final devices =
              config.devices.where((d) => d.deviceId != localId).toList();

          if (config.loadError != null && devices.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppIcon(AppIcons.cloudOff, size: 48, color: theme.colorScheme.outline),
                    const SizedBox(height: 12),
                    Text(l10n.deviceLoadErrorTitle, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(config.loadError!, textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
            children: [
              if (localId != null && localId.isNotEmpty) ...[
                SectionHeader(l10n.deviceThisDeviceSection),
                _LocalDeviceCard(deviceId: localId, storage: storage),
              ],
              if (offers.isNotEmpty) ...[
                SectionHeader(
                  l10n.deviceIncomingRequestsSection,
                  trailing: Badge(
                    label: Text('${offers.length}'),
                    backgroundColor: theme.colorScheme.tertiary,
                  ),
                ),
                for (final offer in offers)
                  _PairingCard(
                    offer: offer,
                    onAccept: () => _acceptPairing(context, offer),
                    onIgnore: () => _ignorePairing(context, offer),
                  ),
              ],
              SectionHeader(
                l10n.deviceKnownDevicesSection,
                trailing: Text('${devices.length}', style: theme.textTheme.labelLarge),
              ),
              if (devices.isEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(l10n.deviceEmptyState),
                ),
                const SizedBox(height: 24),
                Center(
                  child: BrandMark(
                    palette: ringPaletteFor(
                      Theme.of(context).brightness == Brightness.dark
                          ? (appearance?.darkPalette ??
                              paletteById('flow', Brightness.dark))
                          : (appearance?.lightPalette ??
                              paletteById('flow', Brightness.light)),
                    ),
                    size: 140,
                    opacity: 0.08,
                  ),
                ),
              ],
              for (final device in devices)
                _DeviceCard(
                  device: device,
                  connection: dashboard?.snapshot?.deviceConnections[device.deviceId],
                  onEdit: () => _openEditSheet(context, device),
                  onRemove: () => _removeDevice(context, device),
                  onTogglePause: () => _togglePause(context, device),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Local device identity card: full ID, copy button, Android share sheet,
/// and a QR code the peer can scan from their own Syncthing app.
class _LocalDeviceCard extends StatefulWidget {
  const _LocalDeviceCard({required this.deviceId, required this.storage});

  final String deviceId;
  final StorageBridge storage;

  @override
  State<_LocalDeviceCard> createState() => _LocalDeviceCardState();
}

class _LocalDeviceCardState extends State<_LocalDeviceCard> {
  bool _showQr = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(AppIcons.smartphone, size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.deviceLocalCardTitle,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              widget.deviceId,
              style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: widget.deviceId));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.deviceIdCopied)),
                    );
                  },
                  icon: const AppIcon(AppIcons.copy, size: 18),
                  label: Text(l10n.deviceCopyAction),
                ),
                OutlinedButton.icon(
                  // v1.10.0 defect fix: this previously flipped the
                  // field WITHOUT setState, so nothing rebuilt and the QR
                  // only appeared after the sheet was recreated by another
                  // navigation (by then the flag had flipped back). The only
                  // field-flip-without-setState in the UI layer.
                  onPressed: () => setState(() => _showQr = !_showQr),
                  icon: const AppIcon(AppIcons.qrCode, size: 18),
                  label: Text(_showQr ? l10n.deviceHideQr : l10n.deviceShowQr),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await widget.storage
                          .shareText(l10n.deviceShareText(widget.deviceId));
                    } catch (e) {
                      if (!context.mounted) return;
                      await showOperationError(
                        context,
                        operation: l10n.deviceSharingOperation,
                        error: e,
                      );
                    }
                  },
                  icon: const AppIcon(AppIcons.share, size: 18),
                  label: Text(l10n.deviceShareAction),
                ),
              ],
            ),
            if (_showQr) ...[
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.white,
                  child: QrCodeView(data: widget.deviceId, size: 220),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  l10n.deviceQrHint,
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Minimal QR painter over the pure-Dart `qr` package. Throws only on data
/// too large for the QR version — device IDs are 63 chars, far below the
/// limit, and the widget reports generation failures as an error box.
class QrCodeView extends StatelessWidget {
  const QrCodeView({super.key, required this.data, this.size = 200});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) {
    try {
      final qr = QrCode.fromData(
        data: data,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      final qrImage = QrImage(qr);
      return SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _QrPainter(qrImage)),
      );
    } catch (e) {
      return SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            AppLocalizations.of(context).deviceQrFailed('$e'),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
  }
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final moduleCount = image.moduleCount;
    final cell = size.width / moduleCount;
    final dark = Paint()..color = const Color(0xFF000000);
    for (var y = 0; y < moduleCount; y++) {
      for (var x = 0; x < moduleCount; x++) {
        if (image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell),
            dark,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrPainter oldDelegate) => false;
}

class _PairingCard extends StatelessWidget {
  const _PairingCard({required this.offer, required this.onAccept, required this.onIgnore});

  final PendingDevice offer;
  final VoidCallback onAccept;
  final VoidCallback onIgnore;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                AppIcon(AppIcons.link, size: 20, color: theme.colorScheme.tertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    offer.name.isEmpty
                        ? offer.deviceId
                        : '${offer.name} · ${offer.deviceId.substring(0, 7)}…',
                    style: theme.textTheme.titleSmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            if (offer.address.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(l10n.deviceFromAddress(offer.address), style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: onIgnore, child: Text(l10n.deviceIgnoreAction)),
                const SizedBox(width: 4),
                FilledButton(onPressed: onAccept, child: Text(l10n.devicePairAcceptAction)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({
    required this.device,
    required this.connection,
    required this.onEdit,
    required this.onRemove,
    required this.onTogglePause,
  });

  final DeviceConfig device;
  final DeviceConnection? connection;
  final VoidCallback onEdit;
  final VoidCallback onRemove;
  final VoidCallback onTogglePause;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final conn = connection;
    final connected = conn?.connected == true;
    final status = device.paused
        ? l10n.deviceStatusPaused
        : (connected
            ? l10n.deviceStatusConnected
            : l10n.deviceStatusDisconnected);
    final address = connected ? conn?.address : null;
    // v1.16.0: direct-vs-relay tag + peer engine version, straight from
    // /rest/system/connections. Unknown connection types render as
    // nothing rather than a guess.
    final kindTag = connected
        ? switch (conn!.kind) {
            ConnectionKind.relay => l10n.deviceConnRelayTag,
            ConnectionKind.direct => l10n.deviceConnDirectTag,
            ConnectionKind.unknown => null,
          }
        : null;
    final clientVersion =
        connected ? (conn?.clientVersion ?? '').trim() : '';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        onTap: onEdit,
        title: Text(
          device.name.isEmpty ? device.deviceId.substring(0, 7) : device.name,
          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                device.deviceId,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
              ),
              const SizedBox(height: 2),
              Text(
                [
                  status,
                  ?kindTag,
                  if (address != null) l10n.deviceViaAddress(address),
                  if (clientVersion.isNotEmpty) clientVersion,
                  if (device.introducer) l10n.deviceIntroducerTag,
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: device.paused
                      ? theme.colorScheme.outline
                      : (connected
                          ? const Color(0xFF15803D)
                          : theme.colorScheme.outline),
                ),
              ),
            ],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: device.paused
                  ? l10n.deviceResumeTooltip
                  : l10n.devicePauseTooltip,
              onPressed: onTogglePause,
              icon: Icon(device.paused ? Icons.play_arrow : Icons.pause),
            ),
            IconButton(
              tooltip: l10n.deviceRemoveAction,
              onPressed: onRemove,
              icon: const AppIcon(AppIcons.delete),
            ),
          ],
        ),
      ),
    );
  }
}

class _DeviceFormSheet extends StatefulWidget {
  const _DeviceFormSheet({required this.config, this.existing, this.offer});

  final SyncConfigController config;
  final DeviceConfig? existing;
  final PendingDevice? offer;

  @override
  State<_DeviceFormSheet> createState() => _DeviceFormSheetState();
}

class _DeviceFormSheetState extends State<_DeviceFormSheet> {
  late final TextEditingController _id;
  late final TextEditingController _name;
  late final TextEditingController _addresses;
  late String _compression;
  late bool _introducer;
  late bool _autoAcceptFolders;

  // v1.17.0: per-device transfer caps in KiB/s; 0 = unlimited (engine
  // convention, live-verified on v2.1.7 before this UI was written).
  late final TextEditingController _maxRecv;
  late final TextEditingController _maxSend;

  // v1.19.0: engine v2 device fields — CIDR networks restriction + the
  // untrusted flag (FEATURE-GAP-ANALYSIS.md §4 items 1–2).
  late final TextEditingController _allowedNetworks;
  late bool _untrusted;

  String? _idError;
  bool _submitting = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    final offer = widget.offer;
    _id = TextEditingController(text: existing?.deviceId ?? offer?.deviceId ?? '');
    _name = TextEditingController(text: existing?.name ?? offer?.name ?? '');
    _addresses = TextEditingController(
      text: existing == null ? 'dynamic' : existing.addresses.join(', '),
    );
    _compression = existing?.compression ?? 'metadata';
    _introducer = existing?.introducer ?? false;
    _autoAcceptFolders = existing?.autoAcceptFolders ?? false;
    _maxRecv = TextEditingController(
        text: '${existing?.maxRecvKbps ?? 0}');
    _maxSend = TextEditingController(
        text: '${existing?.maxSendKbps ?? 0}');
    _allowedNetworks = TextEditingController(
        text: existing?.allowedNetworks.join(', ') ?? '');
    _untrusted = existing?.untrusted ?? false;
  }

  @override
  void dispose() {
    _id.dispose();
    _name.dispose();
    _addresses.dispose();
    _maxRecv.dispose();
    _maxSend.dispose();
    _allowedNetworks.dispose();
    super.dispose();
  }

  void _validateId(String value) {
    setState(() {
      if (value.trim().isEmpty) {
        _idError = AppLocalizations.of(context).deviceIdRequired;
        return;
      }
      final result = validateDeviceId(value);
      _idError = result.error;
    });
  }

  /// Opens the QR scanner (camera) and fills the ID field with the
  /// validated result. The engine's own validation still runs on submit —
  /// a scanned ID is treated exactly like a typed one.
  Future<void> _scanQr() async {
    final scanned = await showQrScannerScreen(context);
    if (scanned == null || !mounted) return;
    _id.text = scanned;
    _validateId(scanned);
  }

  /// v1.17.0: form-level validation for a bandwidth cap (empty = 0 =
  /// unlimited; otherwise a whole number >= 0 — the engine stores flat ints).
  String? _bandwidthIssue(String raw, AppLocalizations l10n) {
    final text = raw.trim();
    if (text.isEmpty) return null; // empty = 0 = unlimited (honest)
    final n = int.tryParse(text);
    if (n == null || n < 0) return l10n.deviceBandwidthInvalid;
    return null;
  }

  /// v1.17.0: the form's value for a bandwidth cap (empty field = 0).
  int _bandwidthFromForm(TextEditingController c) =>
      int.tryParse(c.text.trim()) ?? 0;

  List<String> _parseAddresses() {
    final raw = _addresses.text.trim();
    if (raw.isEmpty) return const ['dynamic'];
    return raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  /// v1.19.0: comma-separated CIDR list → engine string list. An empty
  /// field means no network restriction (honest default, matches the
  /// engine's empty-list semantics).
  List<String> _parseAllowedNetworks() {
    final raw = _allowedNetworks.text.trim();
    if (raw.isEmpty) return const [];
    return raw
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final id = _id.text.trim();
    _validateId(id);
    if (_idError != null) return;

    // v1.17.0: refuse invalid bandwidth caps (the fields show the issue
    // inline — no dialog round-trip). Typing alone doesn't rebuild this
    // widget, so force one repaint before returning.
    if (_bandwidthIssue(_maxRecv.text, l10n) != null ||
        _bandwidthIssue(_maxSend.text, l10n) != null) {
      setState(() {});
      return;
    }
    setState(() => _submitting = true);
    final device = DeviceConfig(
      deviceId: validateDeviceId(id).canonical,
      name: _name.text.trim(),
      addresses: _parseAddresses(),
      compression: _compression,
      introducer: _introducer,
      autoAcceptFolders: _autoAcceptFolders,
      paused: _isEdit ? widget.existing!.paused : false,
      maxRecvKbps: _bandwidthFromForm(_maxRecv),
      maxSendKbps: _bandwidthFromForm(_maxSend),
      allowedNetworks: _parseAllowedNetworks(),
      untrusted: _untrusted,
    );
    final MutationResult result;
    if (_isEdit) {
      result = await widget.config.updateDevice(device);
    } else {
      result = await widget.config.createDevice(device);
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: _isEdit ? l10n.deviceSavingOperation : l10n.deviceAddingOperation,
        error: result.error,
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final offer = widget.offer;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEdit ? l10n.deviceFormEditTitle : l10n.deviceAddAction,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (offer != null) ...[
              const SizedBox(height: 4),
              Text(
                l10n.deviceFormAcceptingPairing(
                  offer.name.isEmpty
                      ? offer.deviceId.substring(0, 7)
                      : offer.name,
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
              controller: _id,
              enabled: !_isEdit,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: _validateId,
              decoration: InputDecoration(
                labelText: l10n.deviceFormFieldId,
                helperText: l10n.deviceFormFieldIdHelper,
                errorText: _idError,
                border: const OutlineInputBorder(),
                suffixIcon: _isEdit
                    ? null
                    : IconButton(
                        tooltip: l10n.deviceScanQrTooltip,
                        icon: const AppIcon(AppIcons.scan),
                        onPressed: _scanQr,
                      ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
              controller: _name,
              decoration: InputDecoration(
                labelText: l10n.deviceFormFieldName,
                hintText: l10n.deviceFormFieldNameHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
              controller: _addresses,
              decoration: InputDecoration(
                labelText: l10n.deviceFormFieldAddresses,
                helperText: l10n.deviceFormFieldAddressesHelper,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _compression,
              decoration: InputDecoration(
                labelText: l10n.deviceFormFieldCompression,
                border: const OutlineInputBorder(),
              ),
              items: [
                DropdownMenuItem(value: 'metadata', child: Text(l10n.deviceCompressionMetadataOnly)),
                DropdownMenuItem(value: 'all', child: Text(l10n.deviceCompressionAll)),
                DropdownMenuItem(value: 'off', child: Text(l10n.deviceCompressionOff)),
              ],
              onChanged: (v) => setState(() => _compression = v ?? 'metadata'),
            ),
            // ---- v1.17.0: per-device transfer caps (KiB/s, 0 = unlimited)
            TextField(
              // v1.10.0 (WS3 rule): inputs stay LTR.
              textDirection: TextDirection.ltr,
              controller: _maxRecv,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.deviceMaxRecvLabel,
                helperText: l10n.deviceBandwidthUnlimitedHelper,
                border: const OutlineInputBorder(),
                errorText: _bandwidthIssue(_maxRecv.text, l10n),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              // v1.10.0 (WS3 rule): inputs stay LTR.
              textDirection: TextDirection.ltr,
              controller: _maxSend,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: l10n.deviceMaxSendLabel,
                helperText: l10n.deviceBandwidthUnlimitedHelper,
                border: const OutlineInputBorder(),
                errorText: _bandwidthIssue(_maxSend.text, l10n),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.deviceIntroducerTitle),
              subtitle: Text(
                l10n.deviceIntroducerSubtitle,
              ),
              value: _introducer,
              onChanged: (v) => setState(() => _introducer = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.deviceAutoAcceptTitle),
              subtitle: Text(
                l10n.deviceAutoAcceptSubtitle,
              ),
              value: _autoAcceptFolders,
              onChanged: (v) => setState(() => _autoAcceptFolders = v),
            ),
            // ---- v1.19.0: allowed networks + untrusted (engine v2 fields)
            TextField(
              // v1.10.0 (WS3 rule): inputs stay LTR.
              textDirection: TextDirection.ltr,
              controller: _allowedNetworks,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.deviceAllowedNetworksLabel,
                helperText: l10n.deviceAllowedNetworksHelper,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.deviceUntrustedTitle),
              subtitle: Text(
                l10n.deviceUntrustedSubtitle,
              ),
              value: _untrusted,
              onChanged: (v) => setState(() => _untrusted = v),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(_isEdit ? l10n.deviceFormSaveChanges : l10n.deviceAddAction),
            ),
          ],
        ),
      ),
    );
  }
}
