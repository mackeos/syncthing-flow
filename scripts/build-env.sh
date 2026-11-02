#!/bin/bash
# Build environment for syncthing-modern (source me).
export TOOLCHAIN=/home/z/my-project/toolchain
export PATH=$TOOLCHAIN/flutter/bin:$TOOLCHAIN/jdk17/bin:$PATH
export JAVA_HOME=$TOOLCHAIN/jdk17
export ANDROID_HOME=$TOOLCHAIN/android-sdk
export ANDROID_SDK_ROOT=$TOOLCHAIN/android-sdk
export PUB_CACHE=$TOOLCHAIN/pub-cache

# Gradle user home lives on the data mount (root overridable via
# SYNCFLOW_SANDBOX_ROOT; defaults to a repo-relative layout) because a
# constrained root filesystem cannot hold the Gradle caches (~1.5 GB with
# transforms) plus the Android build intermediates (~1 GB peak) at the same
# time. The directory is created on first use; if the mount is
# session-ephemeral the caches regenerate on the next build (slower first
# build only). All user-facing deliverables remain
# strictly under /home/z/my-project/download/.
SBX_ROOT=${SYNCFLOW_SANDBOX_ROOT:-/tmp/my-project}
export GRADLE_USER_HOME="$SBX_ROOT/gradle-home"
mkdir -p "$GRADLE_USER_HOME"

# NDK-less app build (documented in dist/milestone-1/BUILD-AND-INSTALL.md):
# the app ships prebuilt engine binaries and performs no native compilation.
# These properties must live in $GRADLE_USER_HOME/gradle.properties (NOT
# ~/.gradle — GRADLE_USER_HOME is relocated above, and Gradle only reads
# gradle.properties from ITS user home). They tell the Flutter Gradle plugin
# the "intended" NDK version so it skips auto-provisioning, which would
# otherwise download ~2.3 GB this machine cannot hold.
cat > "$GRADLE_USER_HOME/gradle.properties" << 'PROPS'
flutter.androidSdkRoot=/home/z/my-project/toolchain/android-sdk
flutter.installedNdkVersions=30.0.16248370
PROPS
