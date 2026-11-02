#!/usr/bin/env sh
# v1.10.0 (WS2): string-extraction guard.
#
# Scans lib/ui for USER-FACING string literals that bypass the ARB catalog.
# Deltas here are information, not failures: some literals are permanent
# exemptions (engine-log copy, changelog dialog, technical tokens) — they
# are listed in the ALLOWED files below and in lib/l10n/app_en.arb reviews.
# When this grows after a feature change, either extract the new strings
# (lib/l10n/app_en.arb + regenerate via `dart run scripts/gen_map_overrides.dart`)
# or document the exemption.
set -e
cd "$(dirname "$0")/.."
ALLOWED='changelog_dialog.dart|diagnostics_screen.dart'
echo '# Unextracted sentence-like literals in lib/ui (informational)'
find lib/ui -name '*.dart' ! -name 'app_icon.dart' | sort |
  grep -v -E "$ALLOWED" |
  xargs grep -nE "Text\(\s*'[^a-z']*[A-Z][^']*'|labelText: '[^']+'|hintText: '[^']+'|title: '[^']+'|message: '[^']+'|SnackBar\(content: Text\('[^']+'\)" || true
echo '# (end)'
