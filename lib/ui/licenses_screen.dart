/// Two-tier licenses screen (v1.16.0).
///
/// Settings ▸ About ▸ Licenses used to open the stock Flutter license page,
/// which lists only the framework and pub packages — the embedded engine's
/// MPL-2.0 text was nowhere to be seen. This screen
/// fixes that with a two-tier layout:
///
///   1. **Core** — three featured cards (Syncthing engine, Flutter, Go)
///      with the FULL license text inline, expandable per card. These are
///      the components this app is *made of*, deliberately separated from
///      the long tail below.
///   2. **Libraries** — one button into the registry-backed package page
///      (framework + pub packages from LicenseRegistry; the core texts are
///      registered there too via main.dart). v1.18.1: the
///      page is OURS — the stock license page's "Powered by Flutter" header
///      line is hardcoded in the Flutter SDK (_AboutProgram) and cannot be
///      changed, and the Libraries header must stay PARALLEL to the Core
///      header — so the page opens with the same _CoreHeader widget and
///      renders the same registry data the stock page would have.
///
/// License texts are legal documents: they are never translated (the
/// standing technical-strings ruling) — only section headers, roles, and
/// the view-license label carry l10n keys (en + fa).
library;

import 'dart:async' show StreamSubscription;

import 'package:flutter/foundation.dart'
    show LicenseEntry, LicenseParagraph, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../app_version.dart';
import '../l10n/app_localizations.dart';
import 'app_icon.dart';
import 'common.dart';

/// Bundled full-text license assets (shipped verbatim, never edited).
const String kSyncthingLicenseAsset =
    'native/licenses/syncthing-engine-MPL-2.0.txt';
const String kFlutterLicenseAsset =
    'native/licenses/flutter-framework-BSD-3-Clause.txt';
const String kGoLicenseAsset = 'native/licenses/go-runtime-BSD-3-Clause.txt';

/// Go toolchain version the pinned engine was built with (recorded in
/// native/PROVENANCE.md); shown on the Go card so the credit is precise.
const String kEngineGoToolchain = 'go1.27.1';

class LicensesScreen extends StatelessWidget {
  const LicensesScreen({super.key, this.textOverrides});

  /// Test seam: when non-null, cards read full texts from this map
  /// (keyed by asset path) instead of the asset bundle, so widget tests
  /// never depend on packaging.
  final Map<String, String>? textOverrides;

  Future<String> _loadText(String asset) async {
    final override = textOverrides?[asset];
    if (override != null) return override;
    return rootBundle.loadString(asset);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsLicensesButton)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // v1.17.0 (minimal plan): the header the stock
          // license page carries, brought onto the Core page MOVED, NOT
          // RESTYLED (follow-up): the exact stock typography and
          // rhythm, with the full credit line — "Powered by Syncthing ·
          // Built with Flutter" — in place of the stock page's
          // "Powered by Flutter".
          _CoreHeader(credit: l10n.settingsAboutPoweredBy),
          SectionHeader(l10n.licensesCoreTitle),
          _CoreLicenseCard(
            title: '$kPinnedEngineName v$kPinnedEngineVersion',
            license: kPinnedEngineLicense,
            role: l10n.licensesEngineRole,
            asset: kSyncthingLicenseAsset,
            loadText: _loadText,
          ),
          _CoreLicenseCard(
            title: 'Flutter',
            license: 'BSD-3-Clause',
            role: l10n.licensesFlutterRole,
            asset: kFlutterLicenseAsset,
            loadText: _loadText,
          ),
          _CoreLicenseCard(
            title: 'Go ($kEngineGoToolchain)',
            license: 'BSD-3-Clause',
            role: l10n.licensesGoRole,
            asset: kGoLicenseAsset,
            loadText: _loadText,
          ),
          SectionHeader(l10n.licensesLibrariesTitle),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const _LibrariesScreen(),
                ),
              ),
              icon: const AppIcon(AppIcons.verified, size: 16),
              label: Text(l10n.licensesLibrariesButton),
            ),
          ),
        ],
      ),
    );
  }
}

/// v1.17.0: the stock license page's identity header moved onto the Core
/// page VERBATIM (moved, not restyled). The stock header
/// (Flutter's _AboutProgram) renders the app name in headlineSmall, the
/// version line in bodyMedium with an 18 px separation, then — after a
/// further 18 px gap — the "Powered by Flutter" line, also bodyMedium.
/// That last slot here carries the full credit
/// "Powered by Syncthing · Built with Flutter" instead.
///
/// Wrap rule (unchanged): when the screen is too narrow for the
/// credit line, each statement ("Powered by Syncthing" / "Built with
/// Flutter") renders centered on its own line and the mid-dot is dropped —
/// the dot only earns its place while both fit one line. The fit is
/// measured with a TextPainter against the actual available width, not
/// guessed from a hard-coded breakpoint.
class _CoreHeader extends StatelessWidget {
  const _CoreHeader({required this.credit});

  final String credit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The stock "Powered by Flutter" slot: plain bodyMedium, no tint.
    final creditStyle = theme.textTheme.bodyMedium;
    return Padding(
      // The stock header pads 24 px vertically inside the page gutter; the
      // list view above already contributes 4 px top and the SectionHeader
      // below 16 px top, so 20/8 here completes the same rhythm.
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            kAppName,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall,
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 18.0),
            child: Text(
              kAppVersionLabel,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 18.0),
          LayoutBuilder(builder: (context, constraints) {
            const dot = ' · ';
            final statements =
                credit.split(dot).map((s) => s.trim()).toList();
            if (statements.length < 2) {
              // Unexpected copy (translation drift): render as-is.
              return Text(credit, style: creditStyle,
                  textAlign: TextAlign.center);
            }
            final painter = TextPainter(
              text: TextSpan(text: credit, style: creditStyle),
              textDirection: TextDirection.ltr,
            )..layout();
            final fits = painter.width <= constraints.maxWidth;
            painter.dispose();
            if (fits) {
              return Text(credit, style: creditStyle,
                  textAlign: TextAlign.center);
            }
            return Column(
              children: [
                for (final s in statements)
                  Text(s, style: creditStyle, textAlign: TextAlign.center),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// One featured core-component card: name, license badge, one-line role,
/// and the full license text behind an expandable section.
class _CoreLicenseCard extends StatefulWidget {
  const _CoreLicenseCard({
    required this.title,
    required this.license,
    required this.role,
    required this.asset,
    required this.loadText,
  });

  final String title;
  final String license;
  final String role;
  final String asset;
  final Future<String> Function(String asset) loadText;

  @override
  State<_CoreLicenseCard> createState() => _CoreLicenseCardState();
}

class _CoreLicenseCardState extends State<_CoreLicenseCard> {
  late final Future<String> _text = widget.loadText(widget.asset);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: theme.textTheme.titleSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    widget.license,
                    style: theme.textTheme.labelSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              widget.role,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 12),
              title: Text(
                l10n.licensesViewLicense,
                style: theme.textTheme.bodySmall,
              ),
              children: [
                FutureBuilder<String>(
                  future: _text,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: LinearProgressIndicator(),
                      );
                    }
                    if (snap.hasError) {
                      // Honest failure: surface the load error instead of
                      // an empty expansion.
                      return Text(
                        snap.error.toString(),
                        style: theme.textTheme.bodySmall,
                      );
                    }
                    return SelectableText(
                      snap.data ?? '',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(fontFamily: 'monospace', height: 1.35),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}


/// v1.18.1: the Libraries tier page (headers parallel to Core).
/// Opens with the SAME [_CoreHeader] the Core page uses — identical app
/// name, version line and the full credit line "Powered by Syncthing ·
/// Built with Flutter" (the stock page's hardcoded "Powered by Flutter"
/// could not carry it) — then lists every license registered under
/// [LicenseRegistry]: the framework and pub packages, plus the core
/// entries registered in main.dart, so the list stays complete.
class _LibrariesScreen extends StatefulWidget {
  const _LibrariesScreen();

  @override
  State<_LibrariesScreen> createState() => _LibrariesScreenState();
}

class _LibrariesScreenState extends State<_LibrariesScreen> {
  final List<LicenseEntry> _entries = [];
  StreamSubscription<LicenseEntry>? _sub;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    // The same data source the stock license page renders. Entries arrive
    // incrementally and render as they land; the stream's done event ends
    // the loading state.
    _sub = LicenseRegistry.licenses.listen(
      (entry) {
        if (!mounted) return;
        setState(() => _entries.add(entry));
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _done = true);
      },
      onError: (Object _) {
        if (!mounted) return;
        setState(() => _done = true);
      },
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.licensesLibrariesTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // The parallel header — the exact widget the Core page opens with.
          _CoreHeader(credit: l10n.settingsAboutPoweredBy),
          if (_done && _entries.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                l10n.licensesLibrariesEmpty,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            )
          else
            for (final entry in _entries) _LibraryLicenseCard(entry: entry),
          if (!_done)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// One package-license card, mirroring the Core cards' visual language:
/// package name(s) and the full text behind an expandable section. The
/// paragraph indentation follows the stock page's rendering (16 px per
/// indent level; centered paragraphs render bold and centered).
class _LibraryLicenseCard extends StatelessWidget {
  const _LibraryLicenseCard({required this.entry});

  final LicenseEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.packages.join(', '),
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 12),
              title: Text(
                l10n.licensesViewLicense,
                style: theme.textTheme.bodySmall,
              ),
              children: [
                for (final paragraph in entry.paragraphs)
                  if (paragraph.indent == LicenseParagraph.centeredIndent)
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Text(
                        paragraph.text,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    )
                  else
                    Padding(
                      padding: EdgeInsets.only(
                          top: 8, bottom: 8, left: 16.0 * paragraph.indent),
                      child: Text(
                          paragraph.text,
                          style: theme.textTheme.bodySmall),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
