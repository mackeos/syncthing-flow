/// Native Syncthing settings (v1.9.0) — "import all the settings
/// Syncthing has", phase one.
///
/// Covers the engine options that matter day-to-day (device name, discovery,
/// relays, NAT, bandwidth caps, listen addresses) with real mobile controls,
/// plus a raw JSON editor for the full options object (the 100%-coverage
/// escape hatch). The engine config remains the single source of truth:
/// every save diffs against the loaded snapshot, PATCHes only what changed
/// (or PUTs the whole object from the raw editor), re-reads afterwards, and
/// surfaces the engine's verbatim errors. Most option changes apply on
/// restart — the engine's own restart-required flag drives the banner.
library;

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../engine/sync_config_controller.dart';
import '../engine/sync_models.dart';
import '../l10n/app_localizations.dart';
import '../storage/sync_prefs.dart';
import 'app_icon.dart';
import 'common.dart';

class SyncSettingsScreen extends StatefulWidget {
  const SyncSettingsScreen({
    super.key,
    required this.config,
    required this.syncPrefs,
  });

  final SyncConfigController config;
  final SyncPrefsController syncPrefs;

  @override
  State<SyncSettingsScreen> createState() => _SyncSettingsScreenState();
}

class _SyncSettingsScreenState extends State<SyncSettingsScreen> {
  final _nameController = TextEditingController();
  final _listenController = TextEditingController();
  final _sendController = TextEditingController();
  final _recvController = TextEditingController();
  final _rawController = TextEditingController();

  bool _globalAnnounce = true;
  bool _localAnnounce = true;
  bool _relays = true;
  bool _nat = false;
  bool _limitLan = false;
  bool _rawDirty = false;
  String? _rawError;

  @override
  void initState() {
    super.initState();
    _applySnapshot();
    // Load (or reload) the options snapshot; also refreshes the device list
    // so the self-device name is current.
    widget.config.loadOptions();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _listenController.dispose();
    _sendController.dispose();
    _recvController.dispose();
    _rawController.dispose();
    super.dispose();
  }

  /// Pushes the currently-loaded engine state into the editable fields.
  void _applySnapshot() {
    final options = widget.config.options;
    if (options != null && !_rawDirty) {
      _listenController.text = options.listenAddressesRaw;
      _sendController.text = '${options.maxSendKbps}';
      _recvController.text = '${options.maxRecvKbps}';
      _globalAnnounce = options.globalAnnounceEnabled;
      _localAnnounce = options.localAnnounceEnabled;
      _relays = options.relaysEnabled;
      _nat = options.natEnabled;
      _limitLan = options.limitBandwidthInLan;
      _rawController.text =
          const JsonEncoder.withIndent('  ').convert(options.raw);
    }
    final self = widget.config.localDeviceId;
    if (self != null) {
      for (final d in widget.config.devices) {
        if (d.deviceId == self) {
          _nameController.text = d.name;
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncsetTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.config, widget.syncPrefs]),
        builder: (context, _) {
          final config = widget.config;
          final options = config.options;
          final saveState = config.mutations['saveOptions'];
          final rawState = config.mutations['replaceOptionsRaw'];
          final renameState = config.mutations['renameSelfDevice'];
          final busy =
              saveState?.isRunning == true || rawState?.isRunning == true;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (config.restartRequired) _restartBanner(theme, l10n),
              if (config.optionsError != null)
                _errorCard(theme, config.optionsError!, l10n, onRetry: () {
                  widget.config.loadOptions();
                }),
              if (options == null && config.optionsError == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (options != null) ...[
                _Card(
                  title: l10n.syncsetThisDeviceTitle,
                  children: [
                    TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: l10n.syncsetDeviceNameLabel,
                        helperText: l10n.syncsetDeviceNameHelper,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: FilledButton.tonal(
                        onPressed: renameState?.isRunning == true
                            ? null
                            : _saveDeviceName,
                        child: Text(renameState?.isRunning == true
                            ? l10n.syncsetSaving
                            : l10n.syncsetSaveName),
                      ),
                    ),
                    if (renameState?.isFailed == true)
                      _inlineError(theme, renameState!.error),
                  ],
                ),
                _Card(
                  title: l10n.syncsetDiscoveryTitle,
                  children: [
                    _SwitchRow(
                      icon: AppIcons.global,
                      label: l10n.syncsetGlobalDiscoveryLabel,
                      hint: l10n.syncsetGlobalDiscoveryHint,
                      value: _globalAnnounce,
                      onChanged: (v) => setState(() => _globalAnnounce = v),
                    ),
                    _SwitchRow(
                      icon: AppIcons.home,
                      label: l10n.syncsetLocalDiscoveryLabel,
                      hint: l10n.syncsetLocalDiscoveryHint,
                      value: _localAnnounce,
                      onChanged: (v) => setState(() => _localAnnounce = v),
                    ),
                    _SwitchRow(
                      icon: AppIcons.link,
                      label: l10n.syncsetRelaysLabel,
                      hint: l10n.syncsetRelaysHint,
                      value: _relays,
                      onChanged: (v) => setState(() => _relays = v),
                    ),
                    _SwitchRow(
                      icon: AppIcons.global,
                      label: l10n.syncsetNatLabel,
                      hint: l10n.syncsetNatHint,
                      value: _nat,
                      onChanged: (v) => setState(() => _nat = v),
                    ),
                    _SwitchRow(
                      icon: AppIcons.shield,
                      label: l10n.syncsetLimitLanLabel,
                      hint: l10n.syncsetLimitLanHint,
                      value: _limitLan,
                      onChanged: (v) => setState(() => _limitLan = v),
                    ),
                    const SizedBox(height: 4),
                    TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
                      controller: _listenController,
                      decoration: InputDecoration(
                        labelText: l10n.syncsetListenLabel,
                        // v1.10.0 (WS2): stays literal — protocol/URL
                        // examples (spec rule 2).
                        helperText:
                            'Comma-separated. default = tcp://0.0.0.0:22000, '
                            'quic://0.0.0.0:22000, dynamic+https://relays.syncthing.net/endpoint',
                      ),
                    ),
                  ],
                ),
                _Card(
                  title: l10n.syncsetBandwidthTitle,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
                            controller: _sendController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText: l10n.syncsetMaxSendLabel,
                              helperText: l10n.syncsetUnlimitedHelper,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
                            controller: _recvController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText: l10n.syncsetMaxRecvLabel,
                              helperText: l10n.syncsetUnlimitedHelper,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                _Card(
                  title: l10n.syncsetFolderOffersTitle,
                  children: [
                    _SwitchRow(
                      icon: AppIcons.folderSync,
                      label: l10n.syncsetShareBackLabel,
                      hint: l10n.syncsetShareBackHint,
                      value: widget.syncPrefs.autoShareBack,
                      onChanged: (v) =>
                          widget.syncPrefs.setAutoShareBack(v),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 24),
                  child: FilledButton.icon(
                    onPressed: busy ? null : _applyChanges,
                    icon: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const AppIcon(AppIcons.verified, size: 18),
                    label: Text(busy
                        ? l10n.syncsetApplying
                        : l10n.syncsetApplyConnectionSettings),
                  ),
                ),
                _RawOptionsCard(
                  controller: _rawController,
                  error: _rawError,
                  busy: rawState?.isRunning == true,
                  dirty: _rawDirty,
                  onChanged: (v) => setState(() {
                    _rawDirty = v.trim() !=
                        const JsonEncoder.withIndent('  ')
                            .convert(widget.config.options?.raw ?? const {});
                    _rawError = null;
                  }),
                  onSave: _saveRaw,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  // ------------------------------------------------------------ actions

  Future<void> _saveDeviceName() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      await showOperationError(
        context,
        operation: l10n.syncsetOperationSaveDeviceName,
        error: l10n.syncsetNameEmptyError,
      );
      return;
    }
    final result = await widget.config.renameSelfDevice(name);
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: l10n.syncsetOperationSaveDeviceName,
        error: result.error,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.syncsetNameSaved)),
      );
    }
  }

  /// Builds the edited options object from the UI fields and PATCHes only
  /// what changed (the controller diffs against the loaded snapshot).
  Future<void> _applyChanges() async {
    final l10n = AppLocalizations.of(context);
    final base = widget.config.options;
    if (base == null) return;
    final editedRaw = Map.of(base.raw)
      ..['globalAnnounceEnabled'] = _globalAnnounce
      ..['localAnnounceEnabled'] = _localAnnounce
      ..['relaysEnabled'] = _relays
      ..['natEnabled'] = _nat
      ..['limitBandwidthInLan'] = _limitLan
      ..['maxSendKbps'] = int.tryParse(_sendController.text.trim()) ?? 0
      ..['maxRecvKbps'] = int.tryParse(_recvController.text.trim()) ?? 0
      ..['listenAddresses'] = _listenController.text
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
    final result =
        await widget.config.saveOptions(OptionsConfig(editedRaw));
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: l10n.syncsetOperationApplySettings,
        error: result.error,
      );
    } else {
      _applySnapshot();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          widget.config.restartRequired
              ? l10n.syncsetSavedRestartRequired
              : l10n.syncsetSavedApplied,
        ),
      ));
    }
  }

  Future<void> _saveRaw() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _rawError = null);
    final Object? decoded;
    try {
      decoded = json.decode(_rawController.text);
    } on FormatException catch (e) {
      setState(() => _rawError = l10n.syncsetInvalidJson(e.message));
      return;
    }
    if (decoded is! Map) {
      setState(() => _rawError = l10n.syncsetRawMustBeObject);
      return;
    }
    final result =
        await widget.config.replaceOptionsRaw(decoded.cast<String, Object?>());
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: l10n.syncsetOperationSaveRaw,
        error: result.error,
      );
    } else {
      setState(() {
        _rawDirty = false;
        _rawError = null;
      });
      _applySnapshot();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          widget.config.restartRequired
              ? l10n.syncsetRawSavedRestartRequired
              : l10n.syncsetRawSavedApplied,
        ),
      ));
    }
  }

  Future<void> _restartEngine() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructiveAction(
      context,
      title: l10n.syncsetRestartConfirmTitle,
      message: l10n.syncsetRestartConfirmMessage,
      confirm: l10n.syncsetRestart,
      isDangerous: false,
    );
    if (!confirmed || !mounted) return;
    final result = await widget.config.restartEngine();
    if (!mounted) return;
    if (result.isFailed) {
      await showOperationError(
        context,
        operation: l10n.syncsetOperationRestartEngine,
        error: result.error,
      );
    }
  }

  // ------------------------------------------------------------ widgets

  Widget _restartBanner(ThemeData theme, AppLocalizations l10n) {
    return Card(
      color: theme.colorScheme.primaryContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            AppIcon(AppIcons.restart, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.syncsetRestartRequiredBanner,
                style: theme.textTheme.bodyMedium,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              onPressed: _restartEngine,
              child: Text(l10n.syncsetRestart),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard(ThemeData theme, String message, AppLocalizations l10n,
      {required VoidCallback onRetry}) {
    return Card(
      color: theme.colorScheme.errorContainer,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            FilledButton.tonal(
                onPressed: onRetry, child: Text(l10n.syncsetRetry)),
          ],
        ),
      ),
    );
  }

  Widget _inlineError(ThemeData theme, String? error) {
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        error,
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.error),
      ),
    );
  }
}

/// One settings card, consistent with the app's section look.
class _Card extends StatelessWidget {
  const _Card({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.label,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  // HugeIcons glyphs are path data (List<List<dynamic>>), not IconData —
  // the AppIcon widget renders them. Same type as the AppIcons catalog.
  final List<List<dynamic>> icon;
  final String label;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppIcon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 28, bottom: 6),
          child: Text(
            hint,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}

/// Expert path: the full options object as JSON. PUT semantics — removed
/// keys are actually removed (a PATCH merge cannot express removal).
class _RawOptionsCard extends StatelessWidget {
  const _RawOptionsCard({
    required this.controller,
    required this.error,
    required this.busy,
    required this.dirty,
    required this.onChanged,
    required this.onSave,
  });

  final TextEditingController controller;
  final String? error;
  final bool busy;
  final bool dirty;
  final ValueChanged<String> onChanged;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(l10n.syncsetRawTitle,
                        style: theme.textTheme.titleSmall)),
                if (dirty)
                  Text(
                    l10n.syncsetEdited,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.primary),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              l10n.syncsetRawExplainer,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            TextField(
                      // v1.10.0 (WS3 rule): inputs stay LTR.
                      textDirection: TextDirection.ltr,
              controller: controller,
              maxLines: 14,
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                fontSize: 11.5,
              ),
              onChanged: onChanged,
              decoration: InputDecoration(
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  error!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.error),
                ),
              ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.tonal(
                onPressed: busy ? null : onSave,
                child: Text(
                    busy ? l10n.syncsetSaving : l10n.syncsetSaveRaw),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
