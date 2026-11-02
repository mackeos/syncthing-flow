/// Compile-time app identity constants.
///
/// Why this exists: device bug reports arrive as screenshots. If the build
/// itself is not visible in the screenshot, a stale APK from an earlier round
/// (all previous files were named `app-debug.apk`) can masquerade as the
/// newest build and waste an entire debugging round. These constants are
/// rendered in the app bar and on the startup error panel so every capture
/// identifies the exact running build, even when the platform bridge is dead
/// (e.g. MissingPluginException), where the bridge-provided version would be
/// unavailable.
///
/// Kept in sync with pubspec.yaml by test/version_test.dart — an outdated
/// constant fails the test suite, so a release cannot ship with a stale label.
library;

/// Human-readable app name (decision D22, 2026-10-14: "Syncthing Flow",
/// may still change — keep it a single constant so a rename stays one edit).
const String kAppName = 'Syncthing Flow';

/// Human-readable version name; mirrors pubspec.yaml `version:` (name part).
const String kAppVersion = '1.18.1';

/// Human-readable build number; mirrors pubspec.yaml `version:` (build part).
const String kAppBuild = '32';

/// Single rendered label used in the UI.
const String kAppVersionLabel = 'v$kAppVersion (build $kAppBuild)';

/// Project repository (v1.12.0). The About GitHub button and the update
/// feed both resolve here; the repo went public at v1.12.0 (before that the
/// About button linked the developer's personal profile).
const String kProjectRepoUrl = 'https://github.com/mackeos/syncthing-flow';

// ---------------------------------------------------------------------------
// Pinned engine identity (v1.11.4, D28).
//
// Single source of truth for the ENGINE PIN as the UI presents it. History:
// v1.11.2 bumped the engine from v2.1.6 to v2.1.7 but the identity was
// duplicated as string literals at two UI sites (Settings ▸ Engine ▸ Pinned,
// diagnostics header); both kept displaying v2.1.6 until the bug surfaced.
// Rule now: these constants are the ONLY place the
// pinned-engine identity appears, and test/version_test.dart fails the suite
// if they drift from native/ENGINE-VERSION (the build-side pin source).
// ---------------------------------------------------------------------------

/// Pinned engine product name.
const String kPinnedEngineName = 'Syncthing';

/// Pinned engine version (no leading "v"; mirrors native/ENGINE-VERSION).
const String kPinnedEngineVersion = '2.1.7';

/// Pinned engine license.
const String kPinnedEngineLicense = 'MPL-2.0';

/// Rendered pinned-engine label used by the Settings ▸ Engine "Pinned" row.
const String kPinnedEngineLabel =
    '$kPinnedEngineName v$kPinnedEngineVersion ($kPinnedEngineLicense)';
