#!/bin/bash
# llvm-strip shim for the no-NDK build.
#
# Why: no Android NDK in this build layout, so AGP's
# stripDebugSymbols task finds no llvm-strip and silently ships an unstripped
# (~310 MB) debug APK. This shim provides ONLY the strip entry point AGP uses,
# dispatching to real GNU strip binaries by input ELF architecture:
#   - AArch64 (arm64-v8a) -> aarch64-linux-gnu-strip (locally extracted Debian
#     cross-binutils; host binutils lacks the aarch64 BFD target)
#   - ARM (armeabi-v7a) -> arm-linux-gnueabihf-strip (same cross-binutils set;
#     host binutils lacks the 32-bit ARM BFD target; M3: added for the
#     armeabi-v7a engine + flutter libs)
#   - anything else (x86_64) -> host strip
# It performs no compilation and fakes nothing else; the engine and Flutter
# binaries are official prebuilt artifacts, just stripped as AGP would with a
# real NDK (identical output sizes, verified against the v1.0.2+4 APK).
set -u
# Toolchain root auto-detection: the toolchain root moved between
# /home and /tmp across resets (M6+). Prefer the path that EXISTS.
SBX_ROOT=${SYNCFLOW_SANDBOX_ROOT:-/tmp/my-project}
if [ -d "$SBX_ROOT/toolchain/cross-binutils/root/usr/bin" ]; then
  TC="$SBX_ROOT/toolchain"
else
  TC=/home/z/my-project/toolchain
fi
XTOOL="$TC/cross-binutils/root/usr/bin"
# NOTE: must be fully normalized — the glibc loader does NOT resolve ".."
# components inside LD_LIBRARY_PATH entries (a path like .../usr/bin/../usr/lib
# silently fails to match, reproducing RC=127).
XLIB="$TC/cross-binutils/root/usr/lib/x86_64-linux-gnu"
export LD_LIBRARY_PATH="$XLIB${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
LOGF=/tmp/llvm-strip-calls.log

echo "CALL: $*" >> "$LOGF"

input=""
skip_next=0
for a in "$@"; do
  if [ "$skip_next" -eq 1 ]; then skip_next=0; continue; fi
  case "$a" in
    -o|--output) skip_next=1 ;;
    -*) : ;;
    *) input="$a" ;;
  esac
done

if [ -z "$input" ] || [ ! -f "$input" ]; then
  /usr/bin/strip "$@" 2>>"$LOGF"; echo "RC=$? (default path)" >> "$LOGF"
  exit $?
fi

machine=$(/usr/bin/readelf -h "$input" 2>/dev/null | sed -n 's/^ *Machine: *//p')
case "$machine" in
  AArch64)
    "$XTOOL/aarch64-linux-gnu-strip" "$@" 2>>"$LOGF"
    rc=$?
    echo "AA64 RC=$rc" >> "$LOGF"
    exit $rc
    ;;
  ARM)
    "$XTOOL/arm-linux-gnueabihf-strip" "$@" 2>>"$LOGF"
    rc=$?
    echo "ARM32 RC=$rc" >> "$LOGF"
    exit $rc
    ;;
  *)
    /usr/bin/strip "$@" 2>>"$LOGF"
    rc=$?
    echo "X64 RC=$rc machine=$machine" >> "$LOGF"
    exit $rc
    ;;
esac
