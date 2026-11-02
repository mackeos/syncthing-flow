# Engine Provenance (Milestone 1; extended for Milestone 2; v2.1.7 since v1.11.2+21)

| Field | Value |
|---|---|
| Engine source | https://github.com/syncthing/syncthing |
| Pinned tag | `v2.1.7` (upgrade from `v2.1.6` ratified 2026-10-23; upstream release 2026-10-21 — sqlite resource-leak + protocol-robustness fixes) |
| Pinned commit | `d6d0181f7d466381c4b39ec8fd944c364f939b32` (tag object `b4e2084ba1c1a557aed429cdb600a8b9a1038578` → commit, verified via GitHub git API) |
| Source artifact | codeload tarball `refs/tags/v2.1.7`, SHA-256 `e9794cab0adf5b0a59d9b631e994dce055c57cb805228555bdfa68118be4bd0a` (the build-host git clone of the tag stalled; the tarball was committed into a local git repo and tagged `v2.1.7` so `build-syncthing.sh`'s `git describe` check passes against the exact upstream bytes) |
| `git describe` at build | `v2.1.7` |
| Engine version string | `syncthing v2.1.7 "Hafnium Hornet" … [noupgrade]` (also verified as an embedded string in the shipped binaries) |
| Go toolchain | go1.27.1 linux/amd64 (upstream built 2.1.7 with go1.27.3; the pinned toolchain is used unchanged — pure-Go dependency graph, no stdlib version constraint hit) |
| Android NDK | 30.0.16248370 (`aarch64-linux-android23-clang`, `armv7a-linux-androideabi23-clang`, `x86_64-linux-android23-clang`, `i686-linux-android23-clang` — API level == minSdk 23 per D2) |
| Build recipe | `native/build-syncthing.sh` (upstream-derived: `go run build.go -goos android -goarch <abi> -cc <ndk-clang> -no-upgrade build` with `CGO_ENABLED=1`, `EXTRA_LDFLAGS=-checklinkname=0` — the linkname relaxation required by Go ≥1.23 for the Android network stack) |

## Binary checksums (SHA-256) — v2.1.7

Build output (pre-strip), as produced by `native/build-syncthing.sh`:

| ABI | File | SHA-256 |
|---|---|---|
| arm64-v8a | `libsyncthing.so` | `74a224be8c6c19c4a92991d02600bc674886319f23f9cca2e7fb6a31ca056c39` |
| x86_64 | `libsyncthing.so` | `b0c9e764d97fc27346eaa5cabb97a6d9d0d46d2d6ded3f605c9eae27861035e9` |
| armeabi-v7a | `libsyncthing.so` | `a457e586e6eaf6b5c1da68c5fd17bd1b147087fd348bc1c8485b9c8ef89c923d` |
| x86 | `libsyncthing.so` | `f7699c6f4d1150d063d079f2524bd6944b7b7a474517f9f63b2dfb39c340e015` |

Shipped in `jniLibs/` (post-strip — see "Packaging strip step" below):

| ABI | File | Size (B) | SHA-256 |
|---|---|---|---|
| arm64-v8a | `libsyncthing.so` | 35,176,976 | `8bf379a0fe6ac4f500e7450c8ac97c3a409bc51011768b3cddaadb7cae5f8199` |
| x86_64 | `libsyncthing.so` | 37,425,904 | `648956832e52b1b353d42e447434370d7598db62865caf7db60c1bf561f4aa65` |
| armeabi-v7a | `libsyncthing.so` | 34,155,748 | `f15971193e628cdc3c593fc8537372d92c6fd8f55555751f5dfa22febc7c6adb` |
| x86 | `libsyncthing.so` | 34,331,804 | `2cb0cbb46c880069c041e488b61e120ba1c6bbc8cef5c24fc96f3e65f7462d72` |

## v2.1.6 provenance (superseded engine, kept for the shipped v1.11.1-and-older lineage)

| Field | Value |
|---|---|
| Pinned tag | `v2.1.6` (decision D1) |
| Pinned commit | `4461a1ce354d3990660966ad70176e00246adb61` |
| Go toolchain | go1.27.1 linux/amd64 |
| Pre-strip SHA-256 | arm64 `55156b1c…37275` · x86_64 `3995d804…8ede` · armv7 `3857d4e3…be47f` · x86 `68893bde…e55` |
| Post-strip SHA-256 | arm64 `dca37a5b…8086` (27,514,064 B) · x86_64 `dae791f3…093d2` (29,368,368 B) · armv7 `a6b7d94e…aa71` (26,861,164 B) · x86 `79ab5c47…0d973` (27,037,372 B) |
| Build metadata | module `github.com/syncthing/syncthing@v0.0.0-20261005040355-4461a1ce354d`, go1.27.1 |

## M2 packaging note — x86 NOT shipped (toolchain evidence)

The x86 engine binary is built, ELF-verified (i386 PIE, Android 23), and
reproducibility-checked, but is **not packaged** into the APK: Flutter
3.47.7's `flutter build apk --target-platform` accepts exactly
`android-arm`, `android-arm64`, `android-x64` — the `android-x86` target was
removed from the tool. An APK carrying `lib/x86/libsyncthing.so` without a
matching `libflutter.so` would install on 32-bit x86 devices and crash at
startup. Per the guiding principle (evidence over assumption; never
fake support), the shipped APK targets the three ABIs the toolchain genuinely
supports; x86 packaging is revisited only if Flutter restores the target
(recorded as decision D13 in `docs/DECISIONS.md`).

## Rebuild reproducibility (M2; re-proven for v2.1.7)

Rebuilding x86 with `SOURCE_DATE_EPOCH=0` on the pinned toolchain
(go1.27.1, NDK 30.0.16248370, same machine state) produced a **byte-identical**
binary (`68893bde…`) for v2.1.6. For v2.1.7: rebuilding arm64-v8a on the same
pinned toolchain reproduced the pre-strip binary **byte-identically**
(`74a224be…`) and the strip step reproduced its post-strip hash
(`8bf379a0…`) exactly. Scope of the claim: same machine, pinned toolchain
versions — cross-machine reproducibility is not claimed.

## Packaging strip step

Since v1.0.3+5 the engine binaries in `jniLibs/` are pre-stripped with
`strip --strip-unneeded` (removes `.symtab`/debug sections only; Go runtime
data such as `.gopclntab` is untouched and the binary runs identically — the
NDK-stripped equivalents of these same binaries were device-verified in
builds 1.0.1+3 and 1.0.2+4). Rationale: historical builds had no Android NDK
(disk-constrained), so AGP's `stripDebugSymbols` task would silently skip
and ship a ~310 MB unstripped debug APK. Tools used for v2.1.7:
`aarch64-linux-gnu-strip` / `arm-linux-gnueabihf-strip` from the local
cross-binutils extraction + host `strip` for the x86 family
(`toolchain/cross-binutils/`).

AGP re-strip note (observed since the v1.0.2+4 packaging, re-confirmed for
v2.1.7): when the Android NDK IS present at APK build time, AGP's
stripDebugSymbols re-serializes each ELF with its own llvm-strip. The
resulting in-APK payload keeps the exact same file size but differs from the
`jniLibs/` pre-stripped file in the trailing section-header string table
only (a few bytes near EOF; logical content identical — the embedded
`v2.1.7` version string and all program sections are unchanged, and the
forensics engine-identity checks pass on the APK payload). The
APK-extracted payload hashes are recorded per release in
`apk-native-libs.txt`; the `jniLibs/` hashes above are the repo-side
identity.

## Notes
- The host (linux-amd64) build of the pinned commit is used for the REST verification matrix: `docs/REST-VERIFICATION.md`.
- Reproducibility: the script checks out the exact pinned tag with fixed toolchain versions.
