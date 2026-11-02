/// Update checker (v1.11.4, decision D29).
///
/// Design rulings (2026-10-24):
///  * Manual "Check now" is the primary path; a weekly auto-check exists
///    but defaults OFF — the app never contacts the feed unless the user
///    turns it on (the app otherwise phones home never).
///  * The feed is a single URL constant. The parsed shape is the GitHub
///    Releases API "latest release" response (the project's distribution is
///    direct APK per D5, so the release asset IS the delivery vehicle).
///  * Honest failure: feed errors surface as typed results — a manual check
///    shows them in the dialog, the auto-check stays silent and only the
///    status line changes. No retry loops, no background scheduling beyond
///    the weekly throttle.
///  * No in-app APK installation: the result offers a Download deep-link
///    (browser), plus the expected SHA-256 when the feed provides it.
library;

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../app_version.dart';

/// Release feed URL. One constant to flip when the release channel
/// moves; the default targets the GitHub Releases API.
const String kUpdateFeedUrl =
    'https://api.github.com/repos/mackeos/syncthing-flow/releases/latest';

/// A release as reported by the feed, normalized.
class UpdateFeedInfo {
  const UpdateFeedInfo({
    required this.version,
    this.build,
    this.apkUrl,
    this.expectedSha256,
    this.releaseName,
    this.publishedAt,
    this.notesBody,
  });

  /// Normalized semver triple string, no leading "v", no "+build" suffix.
  final String version;

  /// Build number from a "+N" tag suffix, when present.
  final int? build;

  /// Download URL of the release's universal APK asset, when present.
  final String? apkUrl;

  /// SHA-256 hex digest of the APK as reported by the feed (no prefix).
  final String? expectedSha256;

  final String? releaseName;
  final String? publishedAt;

  /// Release notes body from the feed (English per release-notes rule).
  final String? notesBody;
}

/// Result of one check. [error] is non-null only when the feed could not be
/// read or parsed; a readable feed always produces [feed] plus [isNewer].
class UpdateCheckResult {
  const UpdateCheckResult({
    this.feed,
    required this.isNewer,
    this.error,
    required this.elapsedMs,
  });

  final UpdateFeedInfo? feed;
  final bool isNewer;
  final String? error;
  final int elapsedMs;

  bool get succeeded => feed != null;
}

/// Compares [candidate] against [current] (both "major.minor.patch").
/// Returns a positive number when candidate is newer, negative when older,
/// zero when equal. Malformed segments parse as 0 (feed quality is not our
/// problem, but the comparison must never throw).
int compareVersions(String current, String candidate) {
  int triple(String s) {
    final parts = s.split('.');
    var acc = 0;
    for (var i = 0; i < 3; i++) {
      final v = i < parts.length ? int.tryParse(parts[i]) ?? 0 : 0;
      acc = acc * 1000 + v;
    }
    return acc;
  }

  final a = triple(current);
  final b = triple(candidate);
  if (a != b) return b.compareTo(a);
  return 0;
}

/// Parses a release tag ("v1.12.0", "1.12.0+24") into (version, build?).
(String, int?) parseReleaseTag(String raw) {
  var tag = raw.trim();
  if (tag.startsWith('v')) tag = tag.substring(1);
  final plus = tag.indexOf('+');
  if (plus == -1) return (tag, null);
  final build = int.tryParse(tag.substring(plus + 1));
  return (tag.substring(0, plus), build);
}

/// Picks the release asset that is our universal APK.
/// Prefers the exact artifact name; falls back to any .apk.
Map<String, Object?>? pickUniversalApkAsset(List<Object?> assets) {
  Map<String, Object?>? exact;
  Map<String, Object?>? anyApk;
  for (final entry in assets) {
    if (entry is! Map<String, Object?>) continue;
    final name = entry['name'] as String? ?? '';
    if (!name.endsWith('.apk')) continue;
    anyApk ??= entry;
    if (name.contains('universal-release.apk')) {
      exact ??= entry;
    }
  }
  return exact ?? anyApk;
}

UpdateFeedInfo? parseGitHubRelease(Object? decoded) {
  if (decoded is! Map<String, Object?>) return null;
  final tag = decoded['tag_name'] as String?;
  if (tag == null || tag.trim().isEmpty) return null;
  final (version, build) = parseReleaseTag(tag);
  String? apkUrl;
  String? sha;
  final assets = decoded['assets'];
  if (assets is List<Object?>) {
    final asset = pickUniversalApkAsset(assets);
    if (asset != null) {
      apkUrl = asset['browser_download_url'] as String?;
      final digest = asset['digest'] as String?;
      if (digest != null && digest.startsWith('sha256:')) {
        sha = digest.substring('sha256:'.length);
      }
    }
  }
  return UpdateFeedInfo(
    version: version,
    build: build,
    apkUrl: apkUrl,
    expectedSha256: sha,
    releaseName: decoded['name'] as String?,
    publishedAt: decoded['published_at'] as String?,
    notesBody: decoded['body'] as String?,
  );
}

class UpdateChecker {
  UpdateChecker({http.Client? client, Uri? feedUrl})
      : _httpClient = client,
        _feedUrl = feedUrl ?? Uri.parse(kUpdateFeedUrl);

  final http.Client? _httpClient;
  final Uri _feedUrl;

  bool get _ownsClient => _httpClient == null;

  /// Runs one check against the feed. Never throws — failures come back as
  /// results with [UpdateCheckResult.error] set.
  Future<UpdateCheckResult> check({
    String currentVersion = kAppVersion,
    String currentBuild = kAppBuild,
  }) async {
    final sw = Stopwatch()..start();
    final client = _httpClient ?? http.Client();
    try {
      final response = await client
          .get(
            _feedUrl,
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'Syncthing-Flow/$kAppVersion',
            },
          )
          .timeout(const Duration(seconds: 15));
      sw.stop();
      if (response.statusCode != 200) {
        return UpdateCheckResult(
          isNewer: false,
          error: 'HTTP ${response.statusCode}',
          elapsedMs: sw.elapsedMilliseconds,
        );
      }
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final feed = parseGitHubRelease(decoded);
      if (feed == null) {
        return UpdateCheckResult(
          isNewer: false,
          error: 'Feed response had no recognizable release tag',
          elapsedMs: sw.elapsedMilliseconds,
        );
      }
      var newer = compareVersions(currentVersion, feed.version) > 0;
      if (!newer &&
          feed.build != null &&
          compareVersions(currentVersion, feed.version) == 0) {
        final localBuild = int.tryParse(currentBuild);
        newer = localBuild != null && feed.build! > localBuild;
      }
      return UpdateCheckResult(
        feed: feed,
        isNewer: newer,
        elapsedMs: sw.elapsedMilliseconds,
      );
    } on TimeoutException {
      sw.stop();
      return UpdateCheckResult(
        isNewer: false,
        error: 'Timed out after 15 s',
        elapsedMs: sw.elapsedMilliseconds,
      );
    } catch (e) {
      sw.stop();
      return UpdateCheckResult(
        isNewer: false,
        error: e.toString(),
        elapsedMs: sw.elapsedMilliseconds,
      );
    } finally {
      if (_ownsClient) client.close();
    }
  }
}

// ---------------------------------------------------------------------------
// v1.12.0: persisted last-check state. The About button must reflect a found
// update across restarts — whether the check that found it was manual or the
// weekly auto-check — so the last SUCCESSFUL outcome survives in prefs. A
// failed check never overwrites it: the release is still on the feed, so a
// transient network error must not un-find it.
// ---------------------------------------------------------------------------

/// The last successful check outcome plus when it happened.
class PersistedUpdateState {
  const PersistedUpdateState({required this.result, required this.checkedAt});

  final UpdateCheckResult result;
  final DateTime checkedAt;
}

/// Serializes [state] to JSON (only successful results are persisted by the
/// caller; a failed result encodes fine but carries no feed).
String encodeUpdateState(PersistedUpdateState state) {
  final r = state.result;
  final f = r.feed;
  return jsonEncode(<String, Object?>{
    'checkedAtMs': state.checkedAt.millisecondsSinceEpoch,
    'isNewer': r.isNewer,
    if (f != null) ...<String, Object?>{
      'version': f.version,
      'build': f.build,
      'apkUrl': f.apkUrl,
      'expectedSha256': f.expectedSha256,
      'releaseName': f.releaseName,
      'publishedAt': f.publishedAt,
      'notesBody': f.notesBody,
    },
  });
}

/// Reverses [encodeUpdateState]; returns null on anything malformed (a stale
/// or hand-edited prefs value must never crash the app — it just resets to
/// "not checked yet").
PersistedUpdateState? decodeUpdateState(String raw) {
  try {
    final obj = jsonDecode(raw);
    if (obj is! Map<String, Object?>) return null;
    final checkedAtMs = obj['checkedAtMs'];
    if (checkedAtMs is! int) return null;
    final version = obj['version'];
    // A version key that is present but malformed means the value is
    // corrupt (or hand-edited) — reset to "not checked yet" instead of
    // inventing a state.
    if (version != null && version is! String) return null;
    final feed = version is String
        ? UpdateFeedInfo(
            version: version,
            build: obj['build'] is int ? obj['build'] as int : null,
            apkUrl: obj['apkUrl'] as String?,
            expectedSha256: obj['expectedSha256'] as String?,
            releaseName: obj['releaseName'] as String?,
            publishedAt: obj['publishedAt'] as String?,
            notesBody: obj['notesBody'] as String?,
          )
        : null;
    return PersistedUpdateState(
      result: UpdateCheckResult(
        feed: feed,
        isNewer: obj['isNewer'] is bool && obj['isNewer'] as bool,
        elapsedMs: 0,
      ),
      checkedAt: DateTime.fromMillisecondsSinceEpoch(checkedAtMs),
    );
  } catch (_) {
    return null;
  }
}
