#!/bin/bash
# Strip debug symbols from the Flutter debug engine libs and the prebuilt
# engine binaries so the debug APK matches the shipped packaging size.
#
# M2 update: the app now ships FOUR ABIs (arm64-v8a, armeabi-v7a, x86_64,
# x86) and the build host HAS the Android NDK again (needed for the engine
# rebuild) — so stripping uses the NDK's llvm-strip, which is exactly what
# AGP's stripDebugSymbols would invoke, for every ABI uniformly. The old
# GNU-cross-binutils path remains as a fallback when no NDK is installed.
#
# - libflutter.so (inside flutter tool cache jars, per ABI): unstripped
#   ~390/348/342 MB -> ~40 MB. Already-stripped jars are detected by size
#   and left untouched (idempotent runs).
# - jniLibs/<abi>/libsyncthing.so (in-tree): strip --strip-unneeded only;
#   Go runtime does not need DWARF at runtime. Build-output hashes stay in
#   native/PROVENANCE.md; post-strip hashes are appended there as the
#   shipped-artifact identity.
set -euo pipefail

TOOLCHAIN=${STRIP_TOOLCHAIN:-/home/z/my-project/toolchain}
FL=$TOOLCHAIN/flutter/bin/cache/artifacts/engine
JNILIBS=/home/z/my-project/syncthing-modern/android/app/src/main/jniLibs
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# --- pick a strip tool per ABI ----------------------------------------------
NDK_BIN="$TOOLCHAIN/android-sdk/ndk/30.0.16248370/toolchains/llvm/prebuilt/linux-x86_64/bin"

pick_strip() { # $1 = abi
  if [ -x "$NDK_BIN/llvm-strip" ]; then
    echo "$NDK_BIN/llvm-strip"
    return
  fi
  # Fallback (NDK-less sandboxes): host strip for x86/x86_64, aarch64 GNU
  # cross-strip for arm64; 32-bit ARM has no local fallback.
  case "$1" in
    x86_64 | x86) echo "strip" ;;
    arm64-v8a)
      XBINUTILS=$TOOLCHAIN/cross-binutils/root/usr/bin
      echo "$XBINUTILS/aarch64-linux-gnu-strip"
      ;;
    armeabi-v7a)
      XBINUTILS=$TOOLCHAIN/cross-binutils-arm/root/usr/bin
      echo "$XBINUTILS/arm-linux-gnueabihf-strip"
      ;;
    *) echo "ERROR: no strip tool for $1 (install NDK)" >&2; exit 1 ;;
  esac
}

strip_so() { # $1 = strip tool, $2 = file, $3 = mode (jar|jni)
  local before after
  before=$(stat -c%s "$2")
  if [ "$3" = jar ] && [ "$before" -lt 100000000 ]; then
    echo "   already small ($before B) — skipping"
    return
  fi
  if [ "$3" = jni ] && ! file -b "$2" | grep -q 'not stripped'; then
    echo "   already stripped — skipping (byte-exact preserved)"
    return
  fi
  "$1" --strip-unneeded "$2"
  after=$(stat -c%s "$2")
  echo "   stripped: $before -> $after B"
}

# --- flutter jars (all four ABIs) --------------------------------------------
declare -A FLDIR=(
  [arm64-v8a]=android-arm64
  [armeabi-v7a]=android-arm
  [x86_64]=android-x64
  [x86]=android-x86
)
declare -A JARABI=(
  [arm64-v8a]=arm64-v8a
  [armeabi-v7a]=armeabi-v7a
  [x86_64]=x86_64
  [x86]=x86
)

for ABI in arm64-v8a armeabi-v7a x86_64 x86; do
  JAR="$FL/${FLDIR[$ABI]}/flutter.jar"
  INABI="${JARABI[$ABI]}"
  echo "== $ABI: flutter.jar =="
  unzip -o -q "$JAR" "lib/$INABI/libflutter.so" -d "$WORK"
  SIZE_BEFORE=$(stat -c%s "$WORK/lib/$INABI/libflutter.so")
  STRIP_TOOL="$(pick_strip "$ABI")"
  strip_so "$STRIP_TOOL" "$WORK/lib/$INABI/libflutter.so" jar
  if [ "$(stat -c%s "$WORK/lib/$INABI/libflutter.so")" != "$SIZE_BEFORE" ]; then
    (cd "$WORK" && zip -q "$JAR" "lib/$INABI/libflutter.so")
    echo "   updated $JAR"
  else
    echo "   jar unchanged"
  fi

  echo "== $ABI: jniLibs libsyncthing.so =="
  SO="$JNILIBS/$ABI/libsyncthing.so"
  if [ ! -f "$SO" ]; then
    echo "   MISSING (engine not built for this ABI yet)" >&2
    exit 1
  fi
  sha256sum "$SO"
  strip_so "$STRIP_TOOL" "$SO" jni
  sha256sum "$SO"
done

echo "== done =="
