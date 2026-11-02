/// Syncthing Flow — icon system (decision D27).
///
/// Every UI icon renders through [AppIcon]: a thin wrapper over the HugeIcons
/// `HugeIcon` widget (free stroke-rounded set, MIT). Semantic glyphs live in
/// [AppIcons] so the pack stays swappable in one file. Material `Icons.*` are
/// permitted only inside Flutter framework components we do not own.
library;

import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

/// Semantic icon catalog. Values are HugeIcons stroke-rounded glyph data.
class AppIcons {
  AppIcons._();

  // Engine / lifecycle
  static const play = HugeIcons.strokeRoundedPlay;
  static const stop = HugeIcons.strokeRoundedStop;
  static const pause = HugeIcons.strokeRoundedPause;
  static const power = HugeIcons.strokeRoundedPower;
  static const refresh = HugeIcons.strokeRoundedRefresh;
  static const restart = HugeIcons.strokeRoundedListRestart;

  // Connectivity / trust
  static const wifiOff = HugeIcons.strokeRoundedWifiOff01;
  static const cloudOff = HugeIcons.strokeRoundedCloudOff;
  static const link = HugeIcons.strokeRoundedLink04;
  // v1.8.0: connection details read as plain information.
  static const info = HugeIcons.strokeRoundedInfo;
  static const shield = HugeIcons.strokeRoundedShield02;
  static const verified = HugeIcons.strokeRoundedBadgeCheck;
  static const key = HugeIcons.strokeRoundedKey01;

  // Navigation / surfaces
  static const home = HugeIcons.strokeRoundedHome01;
  static const folders = HugeIcons.strokeRoundedFolder01;
  static const folderOpen = HugeIcons.strokeRoundedFolder02;
  static const folderPlus = HugeIcons.strokeRoundedFolderPlus;
  static const folderOff = HugeIcons.strokeRoundedFolderOff;
  static const inbox = HugeIcons.strokeRoundedInbox;
  static const devices = HugeIcons.strokeRoundedComputer;
  static const smartphone = HugeIcons.strokeRoundedSmartPhone01;
  static const settings = HugeIcons.strokeRoundedSettings01;
  static const database = HugeIcons.strokeRoundedDatabase;
  static const file = HugeIcons.strokeRoundedFile01;
  static const fileValidation = HugeIcons.strokeRoundedFileValidation;

  // Actions
  static const add = HugeIcons.strokeRoundedAdd01;
  static const edit = HugeIcons.strokeRoundedEdit01;
  static const delete = HugeIcons.strokeRoundedDelete01;
  // v1.8.0: rescan-all reads as folder-sync, not a generic scan.
  static const folderSync = HugeIcons.strokeRoundedFolderSync;
  static const copy = HugeIcons.strokeRoundedCopy;
  static const share = HugeIcons.strokeRoundedShare08;
  static const scan = HugeIcons.strokeRoundedScan;
  static const qrCode = HugeIcons.strokeRoundedQrCode01;
  static const more = HugeIcons.strokeRoundedMoreVertical;
  static const arrowRight = HugeIcons.strokeRoundedArrowRight01;
  static const eye = HugeIcons.strokeRoundedView;
  static const eyeOff = HugeIcons.strokeRoundedViewOff;
  static const download = HugeIcons.strokeRoundedDownload01;
  static const upload = HugeIcons.strokeRoundedUpload01;

  // Status / feedback
  static const error = HugeIcons.strokeRoundedAlertCircle;
  static const warning = HugeIcons.strokeRoundedAlert02;
  static const help = HugeIcons.strokeRoundedCircleQuestionMark;
  static const checkCircle = HugeIcons.strokeRoundedCheckmarkCircle01;
  static const cancel = HugeIcons.strokeRoundedCancelCircle;
  static const close = HugeIcons.strokeRoundedMultiplicationSign;
  static const clock = HugeIcons.strokeRoundedClock01;
  static const terminal = HugeIcons.strokeRoundedComputerTerminal01;
  static const undo = HugeIcons.strokeRoundedUndo;
  static const personAdd = HugeIcons.strokeRoundedUserAdd01;

  // Appearance / system
  static const notifications = HugeIcons.strokeRoundedNotification01;
  static const global = HugeIcons.strokeRoundedGlobal;
  static const import = HugeIcons.strokeRoundedImport;
  static const battery = HugeIcons.strokeRoundedBattery;
  static const batteryLow = HugeIcons.strokeRoundedBatteryLow;
  static const flashlight = HugeIcons.strokeRoundedFlashlight;
  static const camera = HugeIcons.strokeRoundedCamera01;
  static const arrowUp = HugeIcons.strokeRoundedArrowUp01;
  static const arrowDown = HugeIcons.strokeRoundedArrowDown01;
  static const save = HugeIcons.strokeRoundedSave;
}

/// The one widget to render catalog glyphs.
///
/// Color resolution order: explicit [color] → ambient [IconTheme] → theme
/// `onSurfaceVariant` (the quiet ink most list rows want).
class AppIcon extends StatelessWidget {
  const AppIcon(this.glyph, {super.key, this.size, this.color, this.semanticLabel});

  final List<List<dynamic>> glyph;
  final double? size;
  final Color? color;

  /// Accessibility label. SVG-based glyphs contribute no semantics of their
  /// own, so a label must be provided wherever the icon is the sole content.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final resolved = color ??
        IconTheme.of(context).color ??
        Theme.of(context).colorScheme.onSurfaceVariant;
    final icon = HugeIcon(
      icon: glyph,
      size: size ?? 24,
      color: resolved,
    );
    if (semanticLabel == null) return icon;
    return Semantics(
      label: semanticLabel,
      child: ExcludeSemantics(child: icon),
    );
  }
}
