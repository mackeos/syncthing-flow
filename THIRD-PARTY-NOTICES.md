# Third-Party Notices

This project embeds and depends on third-party software. Their licenses are
reproduced or referenced below. This file is re-audited every milestone
(decision D9); the M1 audit covers everything shipped or built here.

## Embedded binary

### Syncthing engine — v2.1.6 (pinned commit 4461a1ce354d…)
- Copyright: The Syncthing Authors
- License: **Mozilla Public License 2.0** — full text in
  `native/licenses/syncthing-engine-MPL-2.0.txt`
- Source: https://github.com/syncthing/syncthing (tag `v2.1.6`)
- The engine is used unmodified, built from source by `native/build-syncthing.sh`
  (provenance and checksums in `native/PROVENANCE.md`). MPL-2.0 file-level
  obligations honored: our derived build script documents its upstream origin;
  no engine source files were copied into this codebase.

## Application framework
| Component | License | Notes |
|---|---|---|
| Flutter SDK / Dart | BSD-3-Clause | flutter.dev |
| Android SDK / AGP / Kotlin | Apache-2.0 / (Kotlin: Apache-2.0) | developer.android.com, kotlinlang.org |
| Gradle | Apache-2.0 | gradle.org |

## Dart packages (pub.dev)
| Package | License |
|---|---|
| http | BSD-3-Clause |
| crypto | BSD-3-Clause |
| flutter_lints (dev) | BSD-3-Clause |

## Android libraries
| Library | License |
|---|---|
| androidx.* (Flutter embedding transitive) | Apache-2.0 |
| junit 4.13.2 (test) | EPL-1.0 |

## Upstream reference projects (no code copied wholesale)
| Project | License | Use |
|---|---|---|
| syncthing/syncthing-android (official, discontinued) | MPL-2.0 | Behavioral reference for engine integration (env vars, exit codes, bootstrap order, trust model) — cited in code comments |
| Catfriend1/syncthing-android (Syncthing-Fork) | MPL-2.0 | Reference for modern Android compatibility patterns (foregroundServiceType=specialUse, NDK/Go pins for engine v2.x) |

## Onest — SIL Open Font License 1.1
The app's typeface (v1.7.0): Onest, the Google-Fonts sans by the Onest
Project Authors (© 2021, simpals/onest). Static weights 400 / 500 / 600 /
700 bundled as TTF assets. Licensed under the SIL Open Font License,
Version 1.1 (https://openfontlicense.org) — free for use, redistribution,
and bundling; the license text is shipped with the font sources.

## hugeicons (v1.2.0) — MIT License
Free stroke-rounded icon set by HugeIcons (© 2024 Halal Labs), rendered via
the `HugeIcon` widget. https://github.com/hugeicons/hugeicons
Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, subject to the MIT conditions (license
text shipped with the package).

## flutter_svg — Apache-2.0 License
SVG rendering engine used by the icon system. Copyright the flutter_svg
authors. Licensed under the Apache License, Version 2.0.

## shared_preferences — BSD-3-Clause License
Flutter plugin for app-local key-value persistence (appearance settings).
Copyright the Flutter authors. Redistribution conditions per BSD-3-Clause.
