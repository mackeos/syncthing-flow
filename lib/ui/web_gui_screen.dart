/// In-app Web GUI (v1.12.0).
///
/// v1.12.0 decision: the engine's web interface now opens INSIDE
/// the app (webview_flutter — evaluated like share_plus in M3: a thin
/// platform view, no NDK footprint). The v1.11.x external-browser path
/// (D7) stays available as a secondary app-bar action.
///
/// Trust model — belt and suspenders, never a blanket "accept all":
///
///  1. `onSslAuthError` proceeds ONLY when the presented certificate's
///     SHA-256 equals the pinned engine certificate fingerprint (the same
///     `https-cert.pem` pin the REST client uses, surfaced by the native
///     `getCertFingerprint`). The engine serves a self-signed certificate,
///     so every load raises this callback; anything that does not match the
///     pin — or arrives when the pin is unknown — is cancelled.
///  2. `onNavigationRequest` allows only the engine GUI origin (the loopback
///     URL derived natively by WebGuiUrls.kt). External http(s) links the
///     GUI offers (docs, forum) open in the system browser instead; every
///     other navigation is blocked.
///  3. The API key is never injected anywhere: the GUI session
///     authenticates through the engine's own localhost rules (or its login
///     form when GUI credentials are set).
library;

import 'dart:async';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../engine/engine_bridge.dart';
import '../l10n/app_localizations.dart';
import 'app_icon.dart';
import 'common.dart';

/// Pure same-origin rule for the navigation guard (unit tested): the
/// candidate must be HTTPS to the exact host:port the engine serves.
bool isSameGuiOrigin(Uri origin, Uri candidate) =>
    candidate.scheme == 'https' &&
    candidate.host == origin.host &&
    candidate.hasPort &&
    candidate.port == origin.port;

class WebGuiScreen extends StatefulWidget {
  const WebGuiScreen({
    super.key,
    required this.bridge,
    required this.guiUrl,
  });

  final EngineBridge bridge;

  /// Loopback HTTPS URL of the engine GUI (native WebGuiUrls derivation).
  final String guiUrl;

  @override
  State<WebGuiScreen> createState() => _WebGuiScreenState();
}

class _WebGuiScreenState extends State<WebGuiScreen> {
  late final Uri _origin = Uri.parse(widget.guiUrl);
  late final WebViewController _controller;
  String? _fingerprint;
  double _progress = 0;

  @override
  void initState() {
    super.initState();
    _controller = _buildController();
    _loadFingerprint().then((_) => _controller.loadRequest(_origin));
  }

  Future<void> _loadFingerprint() async {
    String? fp;
    try {
      fp = await widget.bridge.getCertFingerprint();
    } catch (_) {
      // The pin stays unknown — the SSL handler below then cancels every
      // certificate; the browser action remains as the honest fallback.
    }
    if (!mounted) return;
    setState(() => _fingerprint = fp?.toLowerCase());
  }

  WebViewController _buildController() {
    return WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (value) => mounted ? setState(() => _progress = value / 100) : null,
          onNavigationRequest: (request) async {
            final uri = Uri.tryParse(request.url);
            if (uri != null && isSameGuiOrigin(_origin, uri)) {
              return NavigationDecision.navigate;
            }
            if (uri != null &&
                (uri.scheme == 'http' || uri.scheme == 'https') &&
                mounted) {
              // External link offered by the GUI (docs, forum, source) —
              // hand it to the system browser instead of leaving the origin.
              unawaited(
                launchUrl(uri, mode: LaunchMode.externalApplication)
                    .catchError((_) => false),
              );
            }
            return NavigationDecision.prevent;
          },
          onSslAuthError: (error) async {
            final der = error.certificate?.data;
            if (_fingerprint != null && der != null) {
              final digest = sha256.convert(der).toString();
              if (digest == _fingerprint) {
                await error.proceed();
                return;
              }
            }
            await error.cancel();
          },
        ),
      );
  }

  Future<void> _openInBrowser() async {
    final l10n = AppLocalizations.of(context);
    try {
      final outcome = await widget.bridge.openWebGui();
      if (!outcome.opened && mounted) {
        await showOperationError(
          context,
          operation: l10n.settingsOperationOpenWebGui,
          error: outcome.error ?? l10n.settingsWebGuiNotOpened,
        );
      }
    } catch (e) {
      if (mounted) {
        await showOperationError(
          context,
          operation: l10n.settingsOperationOpenWebGui,
          error: e.toString(),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsWebGuiTitle),
        actions: [
          IconButton(
            onPressed: () => _controller.reload(),
            icon: const AppIcon(AppIcons.refresh, size: 18),
            tooltip: l10n.settingsRetry,
          ),
          IconButton(
            onPressed: _openInBrowser,
            icon: const AppIcon(AppIcons.global, size: 18),
            tooltip: l10n.settingsOpenInBrowser,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_progress < 1.0)
            LinearProgressIndicator(value: _progress, minHeight: 2),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
