/// Device ID parsing, validation, and formatting — a faithful port of the
/// engine's `lib/protocol/deviceid.go` + `lib/protocol/luhn.go` (MPL-2.0,
/// engine v2.1.6 @ 4461a1ce). Pure Dart: validation works offline and is
/// unit-tested against device IDs captured from real engine runs.
///
/// Engine semantics (verified against the pinned source):
///   * normalisation: trim '=' padding, uppercase, typo fixes 0→O 1→I 8→B,
///     strip '-' and ' ';
///   * accepted lengths: 56 chars (7×4 check-digited groups) or the legacy
///     52-char form;
///   * the 56-char form carries four Luhn-mod-32 check digits (alphabet
///     "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"), one per 13-char group;
///   * the canonical display form is the 56-char ID in 7-char dash groups.
library;

import 'dart:math';

const String _luhnBase32 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

int _codepoint32(int byte) {
  const a = 0x41; // 'A'
  const two = 0x32; // '2'
  if (byte >= a && byte <= a + 25) return byte - a;
  if (byte >= two && byte <= two + 5) return byte + 26 - two;
  return -1;
}

/// Returns the Luhn-mod-32 check char for [s] (13 chars of the base32
/// alphabet), or null when [s] contains an out-of-alphabet character.
/// Port of the engine's `luhn32` — note it deliberately does NOT follow the
/// real Luhn algorithm (see upstream forum post linked there).
String? luhn32CheckChar(String s) {
  var factor = 1;
  var sum = 0;
  const n = 32;
  for (var i = 0; i < s.length; i++) {
    final codepoint = _codepoint32(s.codeUnitAt(i));
    if (codepoint == -1) return null;
    var addend = factor * codepoint;
    factor = factor == 2 ? 1 : 2;
    addend = addend ~/ n + addend % n;
    sum += addend;
  }
  final checkCodepoint = (n - sum % n) % n;
  return _luhnBase32[checkCodepoint];
}

/// True when [id] is 56 chars and every 13+1 group validates.
bool _luhnValid56(String id) {
  for (var g = 0; g < 4; g++) {
    final group = id.substring(g * 14, g * 14 + 13);
    final claimed = id[g * 14 + 13];
    if (luhn32CheckChar(group) != claimed) return false;
  }
  return true;
}

class DeviceIdValidation {
  const DeviceIdValidation._(this.canonical, this.error);

  /// Canonical dashed form (e.g. `AIR6PZ2-YUWZ2SV-…`), or '' when invalid.
  final String canonical;

  /// Null when valid; a human-readable reason otherwise.
  final String? error;

  bool get isValid => error == null;
}

/// Validates and canonicalises a user-entered device ID, mirroring the
/// engine's `DeviceID.UnmarshalText` normalisation exactly.
DeviceIdValidation validateDeviceId(String input) {
  var id = input.trim();
  id = id.replaceAll('=', '');
  id = id.toUpperCase();
  id = id.replaceAll('0', 'O').replaceAll('1', 'I').replaceAll('8', 'B');
  id = id.replaceAll('-', '').replaceAll(' ', '');

  if (id.isEmpty) {
    return const DeviceIdValidation._('', 'Device ID is required.');
  }
  if (id.length != 52 && id.length != 56) {
    return DeviceIdValidation._(
      '',
      'Device ID has an incorrect length: expected 56 characters (with '
      'dashes), got ${id.length} after cleaning separators and typo '
      'characters.',
    );
  }
  if (id.length == 56 && !_luhnValid56(id)) {
    return const DeviceIdValidation._(
      '',
      'Checksum invalid — re-check the ID (typical cause: a mis-copied '
      'character).',
    );
  }
  // Length-52 legacy IDs have no check digits; accept as the engine does.
  final padded56 = id.length == 52 ? _addCheckDigits(id) : id;
  if (padded56 == null) {
    return const DeviceIdValidation._(
      '',
      'ID contains characters outside the device-ID alphabet (A–Z, 2–7).',
    );
  }
  return DeviceIdValidation._(_dashify(padded56), null);
}

String? _addCheckDigits(String raw52) {
  final out = StringBuffer();
  for (var g = 0; g < 4; g++) {
    final group = raw52.substring(g * 13, g * 13 + 13);
    final check = luhn32CheckChar(group);
    if (check == null) return null;
    out.write(group);
    out.write(check);
  }
  return out.toString();
}

String _dashify(String id56) {
  final out = StringBuffer();
  for (var i = 0; i < id56.length; i++) {
    if (i > 0 && i % 7 == 0) out.write('-');
    out.write(id56[i]);
  }
  return out.toString();
}

/// Suggests a folder ID from a human label: lowercase, restricted to
/// [a-z0-9-], collapsed separators, trimmed to 63 chars. Empty input yields
/// '' (caller then asks for an explicit ID).
String suggestFolderId(String label) {
  final cleaned = label
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
      .replaceAll(RegExp(r'-{2,}'), '-')
      .replaceAll(RegExp(r'^-+|-+$'), '');
  if (cleaned.isEmpty) return '';
  return cleaned.substring(0, cleaned.length.clamp(0, 63));
}

/// The lowercased form of the engine's unambiguous random charset
/// (`lib/rand/random.go` randomCharset — digits without 0/1/8, lowercase
/// without l, uppercase without B/I/O; the Web GUI lowercases the string it
/// receives, so those are the characters a generated folder ID can show).
const String folderIdCharset = '2345679abcdefghijkmnopqrstuvwxyz';

/// Generates a random default folder ID in the official style: ten
/// characters of the engine's unambiguous random charset split into two
/// 5-char groups joined by a dash, e.g. `a1b2c-3d4e5`.
///
/// This mirrors the official Web GUI's add-folder flow (gui/default/
/// syncthing/core/syncthingController.js: it draws 10 chars from the
/// engine's /rest/svc/random/string?length=10 and joins
/// substr(0,5) + '-' + substr(5,5), lowercased). Drawing locally from
/// [Random.secure] produces the same shape and entropy-per-character
/// without the extra engine round-trip, and keeps the add-folder sheet
/// testable offline.
///
/// [taken] reports IDs already in use (the caller passes the config
/// controller's existence check, which also rejects the reserved
/// "default"). A collision triggers a fresh draw; the attempt bound exists
/// only to stay honest — the space is 33^10 ≈ 1.5e15, so collisions are
/// practically impossible.
String generateFolderId({required bool Function(String) taken}) {
  final random = Random.secure();
  String draw() {
    String group() =>
        List.generate(5, (_) => folderIdCharset[random.nextInt(folderIdCharset.length)])
            .join();
    return '${group()}-${group()}';
  }

  for (var attempt = 0; attempt < 12; attempt++) {
    final id = draw();
    if (!taken(id)) return id;
  }
  throw StateError(
    'generateFolderId: 12 consecutive draws collided — check the taken() '
    'predicate (a always-true predicate is a caller bug).',
  );
}

/// Extracts and validates a device ID from a scanned QR payload (M4).
///
/// Known payload shapes (all handled):
///   * the raw dashed ID — what this app's own QR shows and what the
///     official app/Web GUI encode;
///   * a Web GUI URL carrying the ID, e.g. `https://host:8384/?id=AIR6PZ2-…`
///     (the Web GUI's "show QR" for share links);
///   * the same with lowercase letters or typo characters (0/1/8) — the
///     engine's normalisation is applied to each candidate before the
///     checksum runs, exactly as manual entry would.
///
/// Returns the first candidate that validates. When the payload contains a
/// device-ID-SHAPED token whose checksum fails, that specific reason is
/// surfaced (a re-scan is more actionable than "not found"); when no ID
/// shape exists at all, the returned validation says so explicitly (never a
/// guess).
DeviceIdValidation deviceIdFromScan(String raw) {
  final upper = raw.toUpperCase();
  final pattern = RegExp(r'([A-Z0-9]{7}-){7}[A-Z0-9]{7}');
  String? shapedReason;
  for (final match in pattern.allMatches(upper)) {
    final candidate = validateDeviceId(match.group(0)!);
    if (candidate.isValid) return candidate;
    shapedReason ??= candidate.error;
  }
  // Whole-payload fallback: unpadded / space-separated variants, or any
  // non-dashed 56-char form; validateDeviceId strips dashes and spaces.
  final whole = validateDeviceId(raw);
  if (whole.isValid) return whole;
  if (shapedReason != null) {
    return DeviceIdValidation._('', shapedReason);
  }
  return const DeviceIdValidation._(
    '',
    'No valid device ID found in the scanned code. The code must contain a '
    'Syncthing device ID (a Web GUI share URL works too).',
  );
}
