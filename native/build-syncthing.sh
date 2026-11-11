#!/usr/bin/env bash
# Builds the pinned Syncthing engine for Android and places the binaries in
# the app's jniLibs. Upstream-derived recipe (syncthing/syncthing-android
# syncthing/build-syncthing.py), adapted for the pinned v2.1.6 tag.
#
# Requirements: go (see PROVENANCE.md for the tested version), Android NDK
# (see PROVENANCE.md), git, curl or git-fetch network access.
set -euo pipefail

ENGINE_TAG="$(cat "$(dirname "$0")/ENGINE-VERSION")"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORKDIR="${ENGINE_WORKDIR:-$PROJECT_ROOT/../engine-build}"
ABIS=("arm64-v8a x86_64" "armeabi-v7a x86" ) # first group for M1; second group re-enabled in M2
SELECTED="${1:-arm64-v8a}"

GOARCH_FOR_JNI_DIR() {
  case "$1" in
    arm64-v8a) echo arm64 ;;
    armeabi-v7a) echo arm ;;
    x86_64) echo amd64 ;;
    x86) echo 386 ;;
    *) echo "unknown abi $1" >&2; exit 1 ;;
  esac
}

CC_FOR_JNI_DIR() { # uses minSdk 23 (decision D2)
  case "$1" in
    arm64-v8a) echo "aarch64-linux-android23-clang" ;;
    armeabi-v7a) echo "armv7a-linux-androideabi23-clang" ;;
    x86_64) echo "x86_64-linux-android23-clang" ;;
    x86) echo "i686-linux-android23-clang" ;;
  esac
}

: "${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME to the NDK (see native/PROVENANCE.md)}"

mkdir -p "$WORKDIR/src/github.com/syncthing"
cd "$WORKDIR/src/github.com/syncthing"
if [ ! -d syncthing ]; then
  git clone --depth 1 --branch "$ENGINE_TAG" https://github.com/syncthing/syncthing.git
fi
cd syncthing
ACTUAL="$(git describe --tags)"
echo "engine checkout: $ACTUAL (expected $ENGINE_TAG)"
[ "$ACTUAL" = "$ENGINE_TAG" ] || { echo "FATAL: checkout does not match pin" >&2; exit 1; }

export CGO_ENABLED=1
export EXTRA_LDFLAGS=-checklinkname=0
export GO111MODULE=on

for ABI in $SELECTED; do
  echo "=== building $ABI"
  CC="$ANDROID_NDK_HOME/toolchains/llvm/prebuilt/linux-x86_64/bin/$(CC_FOR_JNI_DIR "$ABI")"
  go run build.go -goos android -goarch "$(GOARCH_FOR_JNI_DIR "$ABI")" -cc "$CC" -no-upgrade build
  DEST="$PROJECT_ROOT/android/app/src/main/jniLibs/$ABI/libsyncthing.so"
  mkdir -p "$(dirname "$DEST")"
  mv -f syncthing "$DEST"
  sha256sum "$DEST"
done
echo "done — verify checksums against native/PROVENANCE.md"
