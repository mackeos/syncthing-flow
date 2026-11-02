/// QR scanner screen (M4, D15 closure): camera-based scanning of a peer's
/// device ID with the mobile_scanner plugin (CameraX + bundled MLKit, no
/// NDK build requirement — evidence in docs/REST-VERIFICATION.md M4
/// addendum and CHANGELOG).
///
/// Behaviour contract:
///   * only QR codes are requested (formats: [BarcodeFormat.qrCode]);
///   * the payload is parsed with [deviceIdFromScan] — a raw dashed ID, a
///     Web GUI share URL, lowercase or typo'd digits all validate through
///     the same engine-ported path as manual entry; codes without a valid
///     ID surface an explicit error, never a guess;
///   * camera-permission denial shows an explanation and a retry path —
///     manual entry stays available on the underlying form at all times;
///   * the camera is released when leaving the screen.
library;

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../engine/device_id.dart';
import '../l10n/app_localizations.dart';
import 'app_icon.dart';

/// Pops with the validated canonical device ID (String) on success, or
/// `null` when the user cancelled.
Future<String?> showQrScannerScreen(BuildContext context) {
  return Navigator.of(context).push<String>(
    MaterialPageRoute<String>(builder: (_) => const QrScannerScreen()),
  );
}

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key});

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  final MobileScannerController _camera = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _handled = false;
  String? _rejectReason;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled || !mounted) return;
    for (final barcode in capture.barcodes) {
      final payload = barcode.rawValue ?? barcode.displayValue;
      if (payload == null || payload.isEmpty) continue;
      final validation = deviceIdFromScan(payload);
      if (validation.isValid) {
        _handled = true;
        Navigator.of(context).pop(validation.canonical);
        return;
      }
      setState(() => _rejectReason = validation.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.qrScreenTitle),
        actions: [
          IconButton(
            tooltip: l10n.qrToggleTorchTooltip,
            icon: const AppIcon(AppIcons.flashlight),
            onPressed: () => _camera.toggleTorch(),
          ),
        ],
      ),
      backgroundColor: Colors.black,
      body: Stack(
        alignment: Alignment.center,
        children: [
          MobileScanner(
            controller: _camera,
            onDetect: _onDetect,
            errorBuilder: (context, error) => _ScannerError(
              exception: error,
              onRetry: () => _camera.start(),
            ),
          ),
          // Scan window frame.
          IgnorePointer(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white70, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          Positioned(
            top: 24,
            left: 24,
            right: 24,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _rejectReason == null
                    ? l10n.qrScanHint
                    : _rejectReason!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: _rejectReason == null ? Colors.white : Colors.amber,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Permission-denied / unsupported state with a retry path.
class _ScannerError extends StatelessWidget {
  const _ScannerError({required this.exception, required this.onRetry});

  final MobileScannerException exception;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final isPermission = exception.errorCode == MobileScannerErrorCode.permissionDenied;
    final message = isPermission
        ? l10n.qrPermissionDenied
        : l10n.qrScannerFailed(
            exception.errorCode.message,
            exception.errorDetails?.message ?? l10n.qrNoFurtherDetail,
          );
    return Container(
      color: Colors.black,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const AppIcon(AppIcons.camera, color: Colors.white70, size: 48),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: onRetry,
                child: Text(l10n.qrTryAgain),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.qrClose),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
