/// Bidirectional-text helpers (v1.10.0 WS5).
///
/// Persian is the first RTL language of the app, and the UI is full of
/// LTR-embedded technical values (device IDs, paths, addresses). These tiny
/// helpers pin the affected runs so mixed-direction text never scrambles:
/// inputs are already covered by the universal LTR-input rule
/// (WS3); these widgets are for DISPLAY surfaces.
library;

import 'package:flutter/material.dart';

/// A [Text] whose glyph run is forced LTR — for technical values (device
/// IDs, paths, URLs, version strings) displayed inside RTL layouts.
class LtrText extends StatelessWidget {
  const LtrText(this.data, {super.key, this.style, this.maxLines, this.overflow});

  final String data;
  final TextStyle? style;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(data, style: style, maxLines: maxLines, overflow: overflow),
    );
  }
}

/// Prepends the Unicode RIGHT-TO-LEFT MARK so an RTL paragraph that BEGINS
/// with an LTR run (e.g. a version number or an English token) keeps its
/// RTL paragraph direction.
String rtlParagraph(String text) => '\u200F$text';
