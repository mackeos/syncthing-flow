#!/bin/bash
# Strip libflutter.so inside the RELEASE engine jars (flutter build apk uses
# these when packaging release APKs).
#
# Why this exists (M6): M5's build host had the Android NDK, so AGP's
# stripDebugSymbols task stripped the engine lib during packaging
# (165 MB -> 11.7 MB). The M6 host has no NDK, so packaging now ships the
# raw unstripped engine lib (~165 MB per ABI). This script applies the exact
# same strip AGP would (llvm-strip equivalent: --strip-unneeded) directly to
# the release jars, restoring the M5 packaging sizes. Idempotent: already-
# small jars are detected by size and left untouched.
set -euo pipefail

TOOLCHAIN=${STRIP_TOOLCHAIN:-${SYNCFLOW_SANDBOX_ROOT:-/tmp/my-project}/toolchain}
FL=$TOOLCHAIN/flutter/bin/cache/artifacts/engine
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

pick_strip() { # $1 = abi dir name
  # The NDK dir carries a broken llvm-strip wrapper (rc 127);
  # the GNU cross-binutils strips are the proven path (v1.0.2+4 size-verified).
  case "$1" in
    android-arm64*) echo "$TOOLCHAIN/cross-binutils/root/usr/bin/aarch64-linux-gnu-strip" ; return ;;
    android-arm*) echo "$TOOLCHAIN/cross-binutils-arm/root/usr/bin/arm-linux-gnueabihf-strip" ; return ;;
    arm64-v8a) echo "$TOOLCHAIN/cross-binutils/root/usr/bin/aarch64-linux-gnu-strip" ; return ;;
    armeabi-v7a) echo "$TOOLCHAIN/cross-binutils-arm/root/usr/bin/arm-linux-gnueabihf-strip" ; return ;;
    x86*|android-x64*) echo "strip" ; return ;;
    *) echo "strip" ; return ;;
  esac
  case "$1" in
    android-arm64) echo "$TOOLCHAIN/cross-binutils/root/usr/bin/aarch64-linux-gnu-strip" ;;
    android-arm) echo "$TOOLCHAIN/cross-binutils-arm/root/usr/bin/arm-linux-gnueabihf-strip" ;;
    *) echo "strip" ;;
  esac
}

for V in android-arm64-release android-arm-release android-x64-release; do
  JAR="$FL/$V/flutter.jar"
  [ -f "$JAR" ] || { echo "== $V: no release jar, skipping =="; continue; }
  echo "== $V =="
  unzip -o -q "$JAR" 'lib/*/libflutter.so' -d "$WORK"
  SO=$(find "$WORK/lib" -name libflutter.so | head -1)
  INABI=$(basename "$(dirname "$SO")")
  BEFORE=$(stat -c%s "$SO")
  if [ "$BEFORE" -lt 100000000 ]; then
    echo "   already small ($BEFORE B) — skipping"
    rm -rf "$WORK/lib"
    continue
  fi
  "$(pick_strip "$V")" --strip-unneeded "$SO"
  AFTER=$(stat -c%s "$SO")
  echo "   stripped: $BEFORE -> $AFTER B"
  (cd "$WORK" && zip -q "$JAR" "lib/$INABI/libflutter.so")
  rm -rf "$WORK/lib"
done
echo "== release jars done =="
