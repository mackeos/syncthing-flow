/// Syncthing Flow — Home (v1.8.0).
///
/// One page, no scroll, flush single-color surface:
///   * app bar — the app name (no icon, the ONLY place the name appears),
///     on the right: QR, recent activity, connection details (ALL as bottom
///     sheets) and a rescan-all-folders button; NO version/build line;
///   * the living mark — 90% of screen width, geometry scaled 1.18x inside
///     the box (~+29% visible vs v1.7.0, cannot overflow); TAPPING it opens
///     the connection-details sheet (v1.8.0);
///   * transfer panel — 100% safe width, ONE row: Download / Upload /
///     Uptime, wall-aligned per-second ticks, layered uptime format;
///     long-press Uptime shows full precision + engine start time (v1.8.0);
///   * fixed-height slots: headline (above the mark), state chip + state
///     text (below the mark, always reserved), engine error line (above the
///     transfer panel) — nothing on the page ever moves when state UI
///     appears or disappears (rule, v1.7.0 + v1.8.0);
///   * Start / Stop / Restart pinned directly above the (transparent)
///     bottom navigation bar.
///
/// All data shown is real (bridge events + REST reads); loading / empty /
/// error states are explicit. Folders live on the Folders tab, devices on
/// the Devices tab (bottom navigation bar); every app-bar panel opens as a
/// bottom sheet so nothing on the page ever gets pushed down.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app_version.dart';
import '../engine/dashboard_controller.dart';
import '../engine/engine_controller.dart';
import '../engine/engine_state.dart';
import '../engine/sync_models.dart';
import '../l10n/app_localizations.dart';
import '../storage/storage_bridge.dart';
import 'app_icon.dart';
import 'common.dart' show showOperationError;
import 'diagnostics_screen.dart';
import 'devices_screen.dart' show QrCodeView;
import 'ring_binding.dart';
import 'ring_mark.dart';
import 'ring_model.dart';
import 'theme.dart';
import 'web_gui_screen.dart';

class StatusScreen extends StatefulWidget {
  const StatusScreen({
    super.key,
    required this.controller,
    this.dashboard,
    this.palette,
    this.animateRing = true,
    this.clock,
  });

  final EngineController controller;

  /// Live dashboard (rates, uptime base, events). Null in some tests that
  /// exercise only the engine panels; production always wires it.
  final DashboardController? dashboard;

  /// Active palette for the Node Ring ink; falls back to Flow tokens by
  /// surface brightness when not provided (tests).
  final AppPalette? palette;

  /// Master switch for the living mark's ticker. Widget tests that use
  /// pumpAndSettle must pass false — the mark breathes forever by design.
  final bool animateRing;

  /// Wall-clock seam for uptime-interpolation tests; production uses
  /// DateTime.now.
  final DateTime Function()? clock;

  @override
  State<StatusScreen> createState() => _StatusScreenState();
}

class _StatusScreenState extends State<StatusScreen> {
  late final RingModel _ringModel = RingModel();
  RingBinding? _binding;
  late final StorageBridge _storage = StorageBridge();

  @override
  void initState() {
    super.initState();
    _rebind();
  }

  @override
  void didUpdateWidget(covariant StatusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dashboard != widget.dashboard ||
        oldWidget.controller != widget.controller) {
      _rebind();
    }
  }

  void _rebind() {
    _binding?.dispose();
    _binding = RingBinding(
      engine: widget.controller,
      dashboard: widget.dashboard,
      model: _ringModel,
    );
  }

  @override
  void dispose() {
    _binding?.dispose();
    super.dispose();
  }

  void _openActivitySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
        ),
        child: RecentActivityView(snapshot: widget.dashboard?.snapshot),
      ),
    );
  }

  /// Connection details open as a bottom sheet like QR and recent activity —
  /// the one-pager content is NEVER pushed down (v1.7.0).
  /// v1.13.0: the sheet gains ONE full-width centered button
  /// for the in-app Web GUI — it reuses the Settings entry (pinned-cert
  /// WebView) and the sheet grows only by the button's height.
  void _openConnectionDetailsSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.75,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RestInfoView(controller: widget.controller),
                const SizedBox(height: 12),
                _ConnectionWebGuiButton(controller: widget.controller),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openQrSheet(BuildContext context) {
    final id = widget.controller.localDeviceId;
    if (id == null || id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            Text(AppLocalizations.of(context).homeStartEngineToReadDeviceId),
      ));
      return;
    }
    // isScrollControlled: true lets the sheet size to its CONTENT instead
    // of the default 9/16-screen cap — that cap is what pushed the
    // copy/share buttons below the fold on a narrow phone (v1.7.0).
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => _QrSheet(deviceId: id, storage: _storage),
    );
  }

  /// Rescan every configured folder (POST /rest/db/scan per folder, engine
  /// accepts asynchronously). Failures are collected — the snackbar reports
  /// the truth, never a fake success.
  Future<void> _rescanAllFolders(BuildContext context) async {
    final client = widget.controller.restClient;
    final folders = widget.dashboard?.snapshot?.folderConfigs ?? const [];
    if (client == null || folders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          AppLocalizations.of(context).homeStartEngineToRescan,
        ),
      ));
      return;
    }
    final failures = <String>[];
    for (final folder in folders) {
      try {
        await client.rescan(folder.id);
      } catch (e) {
        failures.add('${folder.label.isNotEmpty ? folder.label : folder.id}: $e');
      }
    }
    if (!context.mounted) return;
    // v1.10.0 (WS2): the success line is localized; the failure detail is the
    // engine's verbatim error text — engine-log copy stays English (spec
    // DO-NOT-EXTRACT rule 1).
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        failures.isEmpty
            ? AppLocalizations.of(context).homeRescanRequested(folders.length)
            : 'Rescan failed: ${failures.first}',
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        // Layout (v1.7.0): the app name on the LEFT, no icon; on the
        // right — QR, recent activity, connection details (sheets, like QR)
        // and rescan-all-folders. Folders / Devices / Settings moved to the
        // bottom navigation bar in the shell.
        automaticallyImplyLeading: false,
        // Brand title: the app name, medium-bold (weight 600), no
        // icon — the ONLY place the name appears on Home (the old brand
        // header duplicated it, v1.7.0).
        title: Text(
          kAppName,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: l10n.homeTooltipMyDeviceId,
            onPressed: () => _openQrSheet(context),
            icon: const AppIcon(AppIcons.qrCode),
          ),
          IconButton(
            tooltip: l10n.homeRecentActivity,
            onPressed: () => _openActivitySheet(context),
            icon: const AppIcon(AppIcons.clock),
          ),
          IconButton(
            tooltip: l10n.homeTooltipConnectionDetails,
            onPressed: () => _openConnectionDetailsSheet(context),
            icon: const AppIcon(AppIcons.info),
          ),
          IconButton(
            tooltip: l10n.homeTooltipRescanAll,
            onPressed: () => _rescanAllFolders(context),
            icon: const AppIcon(AppIcons.folderSync),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: Listenable.merge([
          controller,
          if (widget.dashboard != null) widget.dashboard,
        ]),
        builder: (context, _) {
          if (controller.bootstrapError != null) {
            return _ErrorPanel(
              title: l10n.homeStartupFailed,
              detail: controller.bootstrapError!,
              onRetry: controller.bootstrap,
            );
          }
          if (controller.bootstrapInfo == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (controller.onboardingRequired) {
            return SafeArea(child: _OnboardingPanel(controller: controller));
          }
          final palette = widget.palette ??
              (Theme.of(context).brightness == Brightness.dark
                  ? paletteById('flow', Brightness.dark)
                  : paletteById('flow', Brightness.light));
          return SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: _RingHero(
                    binding: _binding!,
                    model: _ringModel,
                    palette: ringPaletteFor(palette),
                    status: controller.engineState.status,
                    animate: widget.animateRing,
                    stateDetail: _stateDetailLine(controller, l10n),
                    onOpenConnections: () => _openConnectionDetailsSheet(context),
                  ),
                ),
                // Engine read failures sit ABOVE the transfer panel, in a
                // fixed-height slot: showing/hiding the line never moves the
                // panel, the buttons or the mark (rule, v1.7.0).
                _ErrorSlot(
                  message: widget.dashboard?.snapshot?.connectionsError,
                ),
                _TransferPanel(
                  snapshot: widget.dashboard?.snapshot,
                  dashboard: widget.dashboard,
                  engineActive:
                      controller.engineState.status == EngineStatus.active,
                  clock: widget.clock,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                  child: _ActionRow(controller: controller),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// The hero: the living mark, the human one-line status above it, and —
/// in FIXED-HEIGHT SLOTS below the mark, always reserved — the state badge
/// (chip) and the honest detail line (v1.8.0 rule: no elements moving
/// when something shows up). The mark's box NEVER changes size between
/// healthy and unhealthy states: the reserve below it is constant, so
/// appearing/disappearing state UI can neither resize the mark nor push
/// anything. Slot order, top to bottom: chip → state text → (in the shell)
/// the connection-read-failed line.
class _RingHero extends StatelessWidget {
  const _RingHero({
    required this.binding,
    required this.model,
    required this.palette,
    required this.status,
    required this.animate,
    required this.onOpenConnections,
    this.stateDetail,
  });

  final RingBinding binding;
  final RingModel model;
  final RingPalette palette;
  final EngineStatus status;
  final bool animate;
  final String? stateDetail;

  /// Tap on the living mark opens the connection-details sheet (v1.8.0).
  final VoidCallback onOpenConnections;

  /// Constant vertical space claimed by the headline slot, the gap, the
  /// chip slot, the spacing and the state-text slot. CONSTANT is the point:
  /// the ring box formula depends on it identically in every engine state.
  static const double _headlineSlot = 26;
  static const double _headlineGap = 12;
  static const double _chipSlot = 28;
  static const double _textSlot = 34;
  static const double _reserve =
      _headlineSlot + _headlineGap + _chipSlot + 4 + _textSlot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showState = status != EngineStatus.active;
    return LayoutBuilder(
      builder: (context, constraints) {
        // 90% of the width (v1.8.0: the mark reads larger), capped by
        // the available height minus the CONSTANT reserve so the one-pager
        // never scrolls. The painter scales the geometry 1.18x inside the
        // box, so the visible ring grows ~29% with zero overflow risk.
        final ringSize = math.min(
          constraints.maxWidth * 0.90,
          math.max(120.0, constraints.maxHeight - _reserve),
        );
        return Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Fixed one-line headline slot: status text can never
                    // reflow the mark (FittedBox shrinks, never wraps).
                    SizedBox(
                      height: _headlineSlot,
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            binding.humanHeadline(AppLocalizations.of(context)),
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // v1.10.0 (WS2): semantics wrapper extracted; the
                            // humanHeadline call sites are untouched (lead).
                            semanticsLabel: AppLocalizations.of(context)
                                .homeEngineStatusSemantics(
                              binding.humanHeadline(AppLocalizations.of(context)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: _headlineGap),
                    Semantics(
                      button: true,
                      label: AppLocalizations.of(context)
                          .homeSemanticsOpenConnections,
                      child: GestureDetector(
                        onTap: onOpenConnections,
                        child: RingMark(
                          model: model,
                          palette: palette,
                          size: ringSize,
                          animate: animate,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Fixed chip slot — appears/disappears INSIDE a reserved lane.
            SizedBox(
              height: _chipSlot,
              child: showState
                  ? Center(child: _StateBadge(status: status))
                  : null,
            ),
            const SizedBox(height: 4),
            // Fixed state-text slot (2 lines max, then ellipsis; the full
            // detail stays in Diagnostics).
            SizedBox(
              height: _textSlot,
              child: (showState && stateDetail != null)
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Center(
                        child: Text(
                          stateDetail!,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        );
      },
    );
  }
}

/// Fixed-height slot for engine read errors, sitting ABOVE the transfer
/// panel. The slot exists even when there is no error — so when e.g.
/// "connection read failed: cannot reach engine: Broken pipe" flashes up
/// while the engine restarts, NOTHING on the page moves (no-layout-shift rule).
/// One line, ellipsized; the full detail stays in the connection-details
/// sheet and Diagnostics.
class _ErrorSlot extends StatelessWidget {
  const _ErrorSlot({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 20,
      child: message == null
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Connection read failed: $message',
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: theme.colorScheme.error),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
    );
  }
}

/// Transfer panel: 100% safe width, exactly one row — Download / Upload /
/// Uptime, rate over total. Uptime ticks smoothly (interpolated locally
/// every second, tabular figures so digits never shift horizontally).
/// v1.7.0: NO background — the screen is one flush color (design rule), and
/// read errors render in the fixed slot above instead of inside the panel.
class _TransferPanel extends StatelessWidget {
  const _TransferPanel({
    required this.snapshot,
    required this.dashboard,
    required this.engineActive,
    this.clock,
  });

  final DashboardSnapshot? snapshot;
  final DashboardController? dashboard;
  final bool engineActive;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: _RateColumn(
                  label: l10n.homeDownloadLabel,
                  rate: s?.inRate,
                  total: s?.totalInBytes,
                ),
              ),
              Expanded(
                child: _RateColumn(
                  label: l10n.homeUploadLabel,
                  rate: s?.outRate,
                  total: s?.totalOutBytes,
                ),
              ),
              Expanded(
                child: _UptimeColumn(
                  dashboard: dashboard,
                  engineActive: engineActive,
                  clock: clock,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RateColumn extends StatelessWidget {
  const _RateColumn({required this.label, required this.rate, this.total});

  final String label;
  final double? rate;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final valueStyle = (theme.textTheme.titleLarge ?? const TextStyle())
        .copyWith(
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        );
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1.1,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          semanticsLabel: l10n.homeRateSemantics(
            label,
            humanRate(rate),
            total == null ? l10n.homeUnknown : humanBytes(total!),
          ),
        ),
        const SizedBox(height: 4),
        Text(humanRate(rate), style: valueStyle),
        const SizedBox(height: 2),
        Text(
          total == null
              ? l10n.homeTotalMissing
              : l10n.homeTotalBytes(humanBytes(total!)),
          style: theme.textTheme.labelSmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _UptimeColumn extends StatelessWidget {
  const _UptimeColumn({
    required this.dashboard,
    required this.engineActive,
    this.clock,
  });

  final DashboardController? dashboard;
  final bool engineActive;
  final DateTime Function()? clock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          AppLocalizations.of(context).homeUptimeLabel,
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1.1,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        SmoothUptime(
          dashboard: dashboard,
          engineActive: engineActive,
          clock: clock,
          style: (theme.textTheme.titleLarge ?? const TextStyle())
              .copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          AppLocalizations.of(context).homeSinceEngineStart,
          style: theme.textTheme.labelSmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

/// Engine uptime that ticks every second instead of jumping by the polling
/// interval. The engine reports whole-second uptime in /rest/system/status;
/// polling sees it move in ~3 s leaps (v1.5.x defect). This
/// widget rebases on every snapshot (base seconds at the snapshot's
/// system-status READ time — v1.8.0 anchor) and interpolates locally.
///
/// v1.8.0 stutter fixes (seconds-long pause/skip):
///   * the tick timer is WALL-ALIGNED — a one-shot timer scheduled to fire
///     just past each whole wall second (Timer.periodic drifts against the
///     wall clock, so the displayed second occasionally doubled or stalled);
///   * rebases anchor to [DashboardSnapshot.systemStatusAt] (the moment the
///     status response arrived) instead of the poll-cycle start — the old
///     anchor carried the whole pre-status read latency;
///   * a rebase is applied only when the candidate display differs from the
///     running display by MORE than 1 s — sub-second engine-rounding jitter
///     no longer resets the staircase phase every poll, while a real
///     discontinuity (engine restart, sleep) re-syncs immediately.
/// Only this Text rebuilds — the one-pager never rebuilds for a clock tick,
/// which also keeps the living mark's frames untouched.
class SmoothUptime extends StatefulWidget {
  const SmoothUptime({
    super.key,
    required this.dashboard,
    required this.engineActive,
    this.style,
    this.clock,
  });

  final DashboardController? dashboard;
  final bool engineActive;
  final TextStyle? style;

  /// Wall-clock seam for tests (fake time must advance with pump).
  final DateTime Function()? clock;

  @override
  State<SmoothUptime> createState() => _SmoothUptimeState();
}

class _SmoothUptimeState extends State<SmoothUptime> {
  final ValueNotifier<int?> _seconds = ValueNotifier<int?>(null);
  int? _base;
  DateTime? _baseAt;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    widget.dashboard?.addListener(_rebase);
    _rebase();
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant SmoothUptime oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dashboard != widget.dashboard) {
      oldWidget.dashboard?.removeListener(_rebase);
      widget.dashboard?.addListener(_rebase);
      _rebase();
    }
    _syncTimer();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    widget.dashboard?.removeListener(_rebase);
    _seconds.dispose();
    super.dispose();
  }

  /// One-shot wall-aligned ticking: fire just past the current wall second,
  /// emit, then schedule the next second. Aligning to the wall clock keeps
  /// the displayed second transitions perfectly regular.
  void _scheduleTick() {
    _ticker?.cancel();
    final now = _now();
    final intoSecond = now.millisecond + now.microsecond / 1000.0;
    _ticker = Timer(
      Duration(milliseconds: (1000 - intoSecond).round() + 5),
      () {
        _emit();
        _scheduleTick();
      },
    );
  }

  void _syncTimer() {
    if (widget.engineActive && _ticker == null) {
      _scheduleTick();
    } else if (!widget.engineActive) {
      _ticker?.cancel();
      _ticker = null;
      _base = null;
      _baseAt = null;
      _seconds.value = null;
    }
  }

  void _rebase() {
    final s = widget.dashboard?.snapshot;
    final up = s?.systemStatus?.uptimeSeconds;
    if (s != null && up != null && widget.engineActive) {
      // Anchor at the status READ time when the snapshot carries it.
      final anchor = s.systemStatusAt ?? s.updatedAt;
      final candidate = up + _now().difference(anchor).inSeconds;
      final running = _seconds.value;
      // Tolerance gate: keep the local staircase running through sub-second
      // jitter; only a real discontinuity (> 1 s) re-phases the display.
      if (running == null || (candidate - running).abs() > 1) {
        _base = up;
        _baseAt = anchor;
        _emit();
      }
    } else {
      _base = null;
      _baseAt = null;
      _emit();
    }
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  void _emit() {
    _seconds.value = (_base == null || _baseAt == null)
        ? null
        : _base! + _now().difference(_baseAt!).inSeconds;
  }

  /// Layered display format (v1.8.0):
  /// < 1 min "45s" · < 1 h "12m 34s" · < 1 d "3h 12m" · >= 1 d "2d 5h".
  /// Seconds only tick below the hour — no visual churn for long sessions.
  static String _format(int? seconds) {
    if (seconds == null || seconds < 0) return '—';
    final d = Duration(seconds: seconds);
    if (d.inDays >= 1) return '${d.inDays}d ${d.inHours % 24}h';
    if (d.inHours >= 1) return '${d.inHours}h ${d.inMinutes % 60}m';
    if (d.inMinutes >= 1) return '${d.inMinutes}m ${d.inSeconds % 60}s';
    return '${d.inSeconds}s';
  }

  /// Full-precision form for the long-press tooltip: "2d 5h 3m 12s".
  static String _formatFull(int seconds) {
    if (seconds < 0) return '—';
    final d = Duration(seconds: seconds);
    final parts = <String>[
      if (d.inDays >= 1) '${d.inDays}d',
      if (d.inHours % 24 >= 1 || d.inDays >= 1) '${d.inHours % 24}h',
      if (d.inMinutes % 60 >= 1 || d.inHours >= 1) '${d.inMinutes % 60}m',
      '${d.inSeconds % 60}s',
    ];
    return parts.join(' ');
  }

  /// Tooltip (long-press uptime): full precision + the engine start
  /// wall time. Today's starts render as HH:mm, older ones with the date.
  /// v1.10.0 (WS2): [l10n] threaded in — this scope has no context.
  String _tooltipMessage(int? seconds, AppLocalizations l10n) {
    if (seconds == null || seconds < 0) {
      return l10n.homeUptimeUnknownTooltip;
    }
    final started = _now().subtract(Duration(seconds: seconds));
    final local = started;
    final now = _now();
    final sameDay = local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    String two(int v) => v.toString().padLeft(2, '0');
    final startedLabel = sameDay
        ? '${two(local.hour)}:${two(local.minute)}'
        : '${local.year}-${two(local.month)}-${two(local.day)} '
            '${two(local.hour)}:${two(local.minute)}';
    return l10n.homeUptimeStartedTooltip(startedLabel, _formatFull(seconds));
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int?>(
      valueListenable: _seconds,
      builder: (context, value, _) {
        final base = widget.style ??
            Theme.of(context).textTheme.titleLarge ??
            const TextStyle(fontSize: 20);
        final l10n = AppLocalizations.of(context);
        final text = Text(
          _format(value),
          style: base.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          maxLines: 1,
          semanticsLabel: l10n.homeUptimeSemantics(
            value == null ? l10n.homeUnknown : _format(value),
          ),
        );
        return Tooltip(
          message: _tooltipMessage(value, l10n),
          triggerMode: TooltipTriggerMode.longPress,
          showDuration: const Duration(seconds: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: text,
          ),
        );
      },
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.controller});

  final EngineController controller;

  @override
  Widget build(BuildContext context) {
    final status = controller.engineState.status;
    final running = status == EngineStatus.active || status == EngineStatus.starting;
    final neverStarted = status == EngineStatus.unknown;
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: Semantics(
            label: l10n.homeSemanticsStartEngine,
            button: true,
            child: FilledButton.icon(
              onPressed: running ? null : controller.start,
              icon: const AppIcon(AppIcons.play),
              label: Text(l10n.homeStart),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            label: l10n.homeSemanticsStopEngine,
            button: true,
            child: OutlinedButton.icon(
              onPressed: running ? controller.stop : null,
              icon: const AppIcon(AppIcons.stop),
              label: Text(l10n.homeStop),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Semantics(
            label: l10n.homeSemanticsRestartEngine,
            button: true,
            child: OutlinedButton.icon(
              onPressed: neverStarted ? null : controller.restart,
              icon: const AppIcon(AppIcons.restart),
              label: Text(l10n.homeRestart),
            ),
          ),
        ),
      ],
    );
  }
}

class _StateBadge extends StatelessWidget {
  const _StateBadge({required this.status});

  final EngineStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (label, color) = switch (status) {
      EngineStatus.active => ('ACTIVE', Colors.green.shade700),
      EngineStatus.starting => ('STARTING', Colors.orange.shade800),
      EngineStatus.disabled => ('STOPPED', theme.colorScheme.outline),
      EngineStatus.error => ('ERROR', theme.colorScheme.error),
      EngineStatus.init => ('INIT', theme.colorScheme.outline),
      EngineStatus.unknown => ('UNKNOWN', theme.colorScheme.outline),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        // v1.10.0 (WS2): the badge label itself is a raw engine state token
        // (English by design); the semantics wrapper is localized.
        semanticsLabel:
            AppLocalizations.of(context).homeEngineStatusSemantics(label),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Recent activity — opened from the app bar (same pattern as the
/// connection-details panel). Shows real engine events, newest first,
/// consecutive identical summaries collapsed into ×N runs.
class RecentActivityView extends StatelessWidget {
  const RecentActivityView({super.key, required this.snapshot});

  final DashboardSnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final events = snapshot?.recentEvents ?? const [];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.homeRecentActivity, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          if (snapshot == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  l10n.homeStartEngineForActivity,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            )
          else if (events.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: Text(
                  l10n.homeWaitingForEvents,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            )
          else
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final group in collapsedEvents(events))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        children: [
                          Text(
                            eventTime(group.last),
                            style: theme.textTheme.labelSmall
                                ?.copyWith(fontFamily: 'monospace'),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              group.count > 1
                                  ? '${group.summary}  (×${group.count})'
                                  : group.summary,
                              style: theme.textTheme.bodySmall,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (snapshot?.eventsError != null)
            Text(
              'Events read failed: ${snapshot!.eventsError}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error),
            ),
        ],
      ),
    );
  }
}

/// QR sheet for THIS device's ID — reachable from the Home app bar.
///
/// v1.8.0 rework (sheet too short, QR too small, buttons
/// under the system navigation bar): the QR is capped at 68% of width /
/// 42% of height (~+30% taller sheet than v1.7.0), the content is a plain
/// sized column — NO scroll view — and the whole sheet is SafeArea-padded
/// at the bottom so Copy/Share always sit clear of the system navigation
/// bar. Content is height-budgeted (~470 dp worst case on a 360x640
/// screen), so it fits without scrolling by construction.
class _QrSheet extends StatelessWidget {
  const _QrSheet({required this.deviceId, required this.storage});

  final String deviceId;
  final StorageBridge storage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final media = MediaQuery.of(context);
    // Cap by BOTH dimensions; small phones get a smaller QR, never a cut
    // button row.
    final size = math.min(
      media.size.width * 0.68,
      media.size.height * 0.42,
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.homeDeviceIdTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              color: Colors.white,
              child: QrCodeView(data: deviceId, size: size),
            ),
            const SizedBox(height: 12),
            SelectableText(
              deviceId,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.homeQrHint,
              style: theme.textTheme.labelSmall,
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: deviceId));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.homeDeviceIdCopied)),
                    );
                  },
                  icon: const AppIcon(AppIcons.copy, size: 18),
                  label: Text(l10n.homeCopy),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await storage
                          .shareText(l10n.homeShareMyDeviceId(deviceId));
                    } catch (e) {
                      if (!context.mounted) return;
                      await showOperationError(
                        context,
                        operation: l10n.homeOpSharingDeviceId,
                        error: e,
                      );
                    }
                  },
                  icon: const AppIcon(AppIcons.share, size: 18),
                  label: Text(l10n.homeShare),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatefulWidget {
  const _ErrorPanel({
    required this.title,
    required this.detail,
    required this.onRetry,
  });

  final String title;
  final String detail;
  final Future<void> Function() onRetry;

  @override
  State<_ErrorPanel> createState() => _ErrorPanelState();
}

class _ErrorPanelState extends State<_ErrorPanel> {
  bool _showDetails = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    // First line only: the human summary. The full detail stays one tap away
    // for the technical reader (M6 "for everyone" principle).
    final lines = widget.detail.split('\n');
    final summary = lines.isEmpty ? widget.detail : lines.first;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(AppIcons.error, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: 12),
            Text(widget.title, style: theme.textTheme.titleMedium),
            // Identifies the build even when the platform bridge is dead and
            // the bridge-provided version is unavailable.
            const SizedBox(height: 4),
            Text(
              l10n.homeRunningVersion(kAppVersionLabel),
              style: theme.textTheme.labelSmall,
              semanticsLabel: l10n.homeErrorOccurredOn(kAppVersionLabel),
            ),
            const SizedBox(height: 8),
            Text(
              summary,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
            if (widget.detail.trim() != summary.trim())
              TextButton.icon(
                onPressed: () => setState(() => _showDetails = !_showDetails),
                icon: AppIcon(
                    _showDetails ? AppIcons.eyeOff : AppIcons.eye, size: 16),
                label: Text(
                    _showDetails ? l10n.homeHideDetails : l10n.homeViewDetails),
              ),
            if (_showDetails)
              Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxHeight: 180),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    widget.detail,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontFamily: 'monospace'),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: widget.onRetry,
              icon: const AppIcon(AppIcons.refresh),
              label: Text(l10n.homeRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPanel extends StatefulWidget {
  const _OnboardingPanel({required this.controller});

  final EngineController controller;

  @override
  State<_OnboardingPanel> createState() => _OnboardingPanelState();
}

class _OnboardingPanelState extends State<_OnboardingPanel> {
  bool _creating = false;

  Future<void> _create() async {
    setState(() => _creating = true);
    try {
      await widget.controller.completeOnboarding();
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(AppIcons.refresh, size: 40, color: theme.colorScheme.primary),
                const SizedBox(height: 12),
                Text(l10n.homeOnboardingWelcome,
                    style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                Text(
                  l10n.homeOnboardingIntro,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.homeOnboardingNotifications,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.homeOnboardingIdentityNote,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: _creating ? null : _create,
                  icon: _creating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const AppIcon(AppIcons.key),
                  label: Text(_creating
                      ? l10n.homeOnboardingCreating
                      : l10n.homeOnboardingCreate),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Public: HH:mm:ss in local time for an engine event.
String eventTime(EngineEvent event) {
  final parsed = DateTime.tryParse(event.time);
  if (parsed == null) return '--:--:--';
  final local = parsed.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}'
      ':${local.minute.toString().padLeft(2, '0')}'
      ':${local.second.toString().padLeft(2, '0')}';
}

/// One run of consecutive engine events that render the same summary.
class EventGroup {
  const EventGroup(this.summary, this.count, this.last);

  final String summary;

  /// How many consecutive events collapsed into this row (≥1). Collapsing
  /// only compresses the DISPLAY — the underlying event list and counts
  /// stay truthful.
  final int count;
  final EngineEvent last;
}

/// Collapses the newest-first event list into runs of identical summaries
/// (max 8 rows). Some engine events legitimately repeat in bursts — e.g. the
/// relay-pool listener re-checks its joined relay every 10 s
/// (upstream lib/connections/relay_listen.go) — and a ×N run reads far
/// better than a wall of identical lines.
List<EventGroup> collapsedEvents(List<EngineEvent> events) {
  final newestFirst = events.reversed.toList();
  final runs = <EventGroup>[];
  for (final event in newestFirst) {
    final summary = eventSummary(event);
    if (runs.isNotEmpty && runs.last.summary == summary) {
      final last = runs.last;
      runs[runs.length - 1] = EventGroup(summary, last.count + 1, event);
      continue;
    }
    if (runs.length >= 8) break;
    runs.add(EventGroup(summary, 1, event));
  }
  return runs;
}

/// Short human summary for the engine event kinds observed during the M2/M3
/// live verifications (two-engine pairing run + relay listen-address runs);
/// unknown types degrade to the type name — never invented details.
String eventSummary(EngineEvent event) {
  final data = event.data;
  return switch (event.type) {
    'StateChanged' when data is Map =>
      'Folder "${data['folder']}": ${data['from']} → ${data['to']}',
    'DeviceConnected' when data is Map => 'Device ${data['id']} connected',
    'DeviceDisconnected' when data is Map =>
      'Device ${data['id']} disconnected',
    'FolderSummary' when data is Map =>
      'Folder "${data['folder']}" is '
          '${(data['summary'] as Map?)?['state'] ?? 'updating'}',
    'FolderCompletion' when data is Map =>
      'Folder "${data['folder']}" sync level ${data['completion']}%',
    'FolderScanProgress' => 'Folder scan in progress',
    'LocalIndexUpdated' when data is Map =>
      'Local index updated (${data['items']} items)',
    'RemoteIndexUpdated' when data is Map =>
      'Remote index updated from ${data['device']}',
    'ConfigSaved' => 'Configuration saved',
    'StartupComplete' => 'Engine startup complete',
    'Starting' => 'Engine starting',
    // Upstream engine semantics: a listener resolved a new set of addresses
    // (data: {address: listener URI, lan: [...], wan: [...]}). The relay
    // pool listener is the usual churn source — this is normal engine
    // behavior, not an error.
    'ListenAddressesChanged' when data is Map =>
      'Listen address resolved: ${_listenerUri(data['address'])}',
    'DeviceDiscovered' => 'Device discovered on the network',
    'ClusterConfigReceived' => 'Cluster config received',
    _ => event.type,
  };
}

/// Renders the engine's serialized Go url.URL object (or a plain string)
/// as `scheme://host`. Returns 'unknown listener' for unparseable shapes —
/// never a fabricated address.
String _listenerUri(Object? raw) {
  if (raw is String && raw.isNotEmpty) return raw;
  if (raw is Map) {
    final scheme = raw['Scheme'];
    final host = raw['Host'];
    if (scheme is String && scheme.isNotEmpty) {
      final hostPart = host is String && host.isNotEmpty ? host : '?';
      return '$scheme://$hostPart';
    }
  }
  return 'unknown listener';
}

/// Human-readable byte size (binary units, matching engine conventions).
String humanBytes(num bytes) {
  if (bytes < 1024) return '${bytes.round()} B';
  const units = ['KiB', 'MiB', 'GiB', 'TiB'];
  var value = bytes.toDouble();
  for (var i = 0; i < units.length; i++) {
    value /= 1024;
    if (value < 1024 || i == units.length - 1) {
      return '${value.toStringAsFixed(value < 10 ? 2 : 1)} ${units[i]}';
    }
  }
  return '$bytes B';
}

/// Human-readable transfer rate; null (no second sample yet) renders as —.
String humanRate(double? bytesPerSecond) {
  if (bytesPerSecond == null) return '—';
  if (bytesPerSecond < 1) return '0 B/s';
  return '${humanBytes(bytesPerSecond)}/s';
}

/// The human state line shown when the engine is not active — carries the
/// M5 honesty contract (exit codes, preserved-config note) into the hero.
/// v1.10.0 (WS2): [l10n] threaded in — this top-level scope has no context;
/// the engine-produced [EngineState.detail] stays verbatim (engine copy).
String? _stateDetailLine(EngineController controller, AppLocalizations l10n) {
  final state = controller.engineState;
  switch (state.status) {
    case EngineStatus.starting:
      return l10n.homeStateWaitingRest;
    case EngineStatus.disabled:
      return state.exitCode != null
          ? l10n.homeStateStoppedExitCode(state.exitCode!)
          : l10n.homeStateStopped;
    case EngineStatus.error:
      return state.detail ?? l10n.homeStateUnknownError;
    case EngineStatus.init:
    case EngineStatus.unknown:
      return l10n.homeStateInitializing;
    case EngineStatus.active:
      return null;
  }
}

/// v1.13.0: the connection-details sheet's in-app Web GUI entry. Reads the
/// GUI URL once on mount (the same native derivation the Settings tile
/// uses); disabled with the honest "start the engine first" label while the
/// engine is off, and stays disabled when the read fails — no fake entry
/// point. Opens the same pinned-cert WebView as Settings.
class _ConnectionWebGuiButton extends StatefulWidget {
  const _ConnectionWebGuiButton({required this.controller});

  final EngineController controller;

  @override
  State<_ConnectionWebGuiButton> createState() =>
      _ConnectionWebGuiButtonState();
}

class _ConnectionWebGuiButtonState extends State<_ConnectionWebGuiButton> {
  String? _url;

  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    try {
      final url = await widget.controller.bridge.getWebGuiUrl();
      if (!mounted) return;
      setState(() => _url = url);
    } catch (_) {
      // Stays disabled — an honest state, no fake entry point.
    }
  }

  Future<void> _open() async {
    final url = _url;
    if (url == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WebGuiScreen(
          bridge: widget.controller.bridge,
          guiUrl: url,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final engineActive =
        widget.controller.engineState.status == EngineStatus.active;
    final canOpen = engineActive && _url != null;
    return FilledButton.tonalIcon(
      onPressed: canOpen ? _open : null,
      icon: const AppIcon(AppIcons.global),
      label: Text(
        engineActive
            ? l10n.settingsOpenWebGuiButton
            : l10n.settingsStartEngineFirst,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
