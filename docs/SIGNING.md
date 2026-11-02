# Signing & release identity

How Syncthing Flow releases are signed, what is public by design, and how to
verify an APK before installing it.

## The two identities

| | **Release identity** (since v1.18.0, D30) | **Debug identity** |
|---|---|---|
| Keystore | `syncflow-release.jks` — RSA-4096, valid until 2056 | `android/debug.keystore` — standard Android debug key |
| Where it lives | **Outside this repository.** Ships only in the private handoff package of every release | Committed to this repo (deliberately, see below) |
| Who holds it | The project maintainer | Anyone who clones the repo |
| Signs | Every published release APK | Local development builds, CI gate builds |
| Certificate SHA-256 | `f26045ffa5896b48a38652fe3939238264271d2691ee36b3ed2d84f21caa8a80` | `585876ae…` (the v1.11.0-era identity; retired from releases with v1.18.0) |

## Why the debug keystore is public — on purpose

The debug keystore was committed in v1.11.0 so that losing a build machine
could never invalidate the install base. While the repository was private that
carried no risk; going public does not change the calculus, because:

1. It uses the **standard Android debug credentials** (`android` /
   `androiddebugkey`) — the same pair every Android developer machine
   generates. It guards a free, open-source client, not a secret.
2. Since v1.18.0 (D30) the release identity is a **separate, non-public
   keystore**. Android's signature check means a debug-signed APK can never
   install over a release-signed install — the update-attack surface the
   rotation removed is gone.
3. Git history is never rewritten. Every release's provenance (commit graph,
   forensics evidence) references real history; scrubbing the file would
   invalidate that chain for zero security gain.

## Building with the release identity

The Gradle release build resolves the identity in this order:

1. Environment variables:
   - `SYNCFLOW_RELEASE_STORE` — path to the keystore
   - `SYNCFLOW_RELEASE_STORE_PASSWORD`
   - `SYNCFLOW_RELEASE_KEY_ALIAS` (default `syncflow-release`)
   - `SYNCFLOW_RELEASE_KEY_PASSWORD`
2. Gradle properties: `-Psyncflow.release.store=… -Psyncflow.release.storePassword=… -Psyncflow.release.keyPassword=…`
3. Neither present (third-party / CI builds from public source): the build
   falls back to **debug signing**. Such builds are verifiable from source but
   must not be distributed as updates to the release install base.

CI never sees the release identity; workflow artifacts are gate evidence only.

## Verifying a release APK

The SHA-256 of each release APK is published next to it on the
[Releases](https://github.com/mackeos/syncthing-flow/releases) page
(`SHA256SUMS.txt`).

Checksum:

```sh
sha256sum syncthing-flow-v1.18.0+31-universal-release.apk     # Linux
shasum -a 256 syncthing-flow-v1.18.0+31-universal-release.apk # macOS
certutil -hashfile syncthing-flow-v1.18.0+31-universal-release.apk SHA256 # Windows
```

Signer certificate (requires any JDK):

```sh
keytool -printcert -jarfile syncthing-flow-v1.18.0+31-universal-release.apk
```

The `SHA-256` fingerprint of the signing certificate must be
`F2:60:45:FF:A5:89:6B:48:A3:86:52:FE:39:39:23:82:64:27:1D:26:91:EE:36:B3:ED:2D:84:F2:1C:AA:8A:80`.
Anything else is not an official release build.

## History

- v1.0.0 – v1.10.x: original debug key (lost when the original build machine was wiped).
- v1.11.0 – v1.17.0: the committed debug keystore (`585876ae…`), adopted for
  install-base continuity.
- v1.18.0+: dedicated release identity (D30), off-repo; one-time reinstall
  required when coming from ≤ v1.17.0 (export the config backup first — see
  the v1.18.0 changelog entry).
