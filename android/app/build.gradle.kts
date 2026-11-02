plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

dependencies {
    testImplementation("junit:junit:4.13.2")
}

android {
    // Ruling 2026-10-17 (pre-release, supersedes the D6 provisional ID):
    // independent-client identity "com.mackeos.syncflow" (mackeos = the GitHub
    // handle + domain). Pre-release switch = no install-base migration cost;
    // the engine data dir follows the application ID, so this must never
    // change after the first public build.
    namespace = "com.mackeos.syncflow"
    compileSdk = flutter.compileSdkVersion

    // BuildConfig.VERSION_NAME/VERSION_CODE are exposed to the engine bridge
    // so the running app can display its own build identity on device.
    buildFeatures {
        buildConfig = true
    }

    // The app ships PREBUILT engine binaries as jniLibs/<abi>/libsyncthing.so
    // (cross-compiled per native/build-syncthing.sh); there is no native source
    // build, so no NDK toolchain is needed at app build time. The declared
    // version records the NDK used to build the engine for provenance. On NDK-less
    // build machines, see BUILD-AND-INSTALL.md for the two user-level Gradle
    // properties (flutter.androidSdkRoot / flutter.installedNdkVersions) that
    // inform the Flutter Gradle plugin accordingly.
    ndkVersion = "30.0.16248370"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // v1.9.0: final pre-release identity com.mackeos.syncflow
        // (see namespace comment above).
        applicationId = "com.mackeos.syncflow"
        // D2 (DECIDED): minSdk 23 (Android 6.0) — superseded by the pinned
        // Flutter toolchain: Flutter 3.47 no longer supports API 23, its floor
        // is 24 (Android 7.0). Recorded in docs/DECISIONS.md (D2 note).
        minSdk = flutter.minSdkVersion
        // D3 (DECIDED): targetSdk 34 for M1-M4; 35 evaluated before any store-facing release.
        targetSdk = 34
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // v1.18.0 signing rotation (D30, supersedes the v1.11.0 continuity
    // note below): the release identity is a dedicated keystore stored
    // OUTSIDE the repository — a public repo (Phase R) must not publish
    // its signing key, and anyone holding the committed debug key could
    // ship an install-over update to the whole install base. The keystore
    // rides the private handoff zip of every release instead.
    // Resolution order for the release identity:
    //   1. env SYNCFLOW_RELEASE_STORE / SYNCFLOW_RELEASE_STORE_PASSWORD /
    //      SYNCFLOW_RELEASE_KEY_ALIAS / SYNCFLOW_RELEASE_KEY_PASSWORD
    //   2. gradle props -Psyncflow.release.store=... etc.
    // With neither present (third-party/CI builds from public source) the
    // build falls back to the debug signing config: still verifiable from
    // source, NOT distributable as an update to the release install base.
    val releaseStorePath = System.getenv("SYNCFLOW_RELEASE_STORE")
        ?: (project.findProperty("syncflow.release.store") as String?)
    val releaseStorePassword =
        System.getenv("SYNCFLOW_RELEASE_STORE_PASSWORD")
            ?: (project.findProperty("syncflow.release.storePassword")
                as String?)
    val releaseKeyAlias = System.getenv("SYNCFLOW_RELEASE_KEY_ALIAS")
        ?: (project.findProperty("syncflow.release.keyAlias") as String?)
            ?: "syncflow-release"
    val releaseKeyPassword = System.getenv("SYNCFLOW_RELEASE_KEY_PASSWORD")
        ?: (project.findProperty("syncflow.release.keyPassword") as String?)
    val hasReleaseIdentity = releaseStorePath != null &&
        releaseStorePassword != null &&
        releaseKeyPassword != null

    // v1.18.0 (D30): created BEFORE buildTypes — the release build type
    // resolves `signingConfigs.getByName("release")` eagerly, so the custom
    // config must already exist when the env/props identity is wired in.
    // (The default "debug" config needs no declaration-order care.)
    if (hasReleaseIdentity) {
        signingConfigs {
            create("release") {
                storeFile = file(releaseStorePath!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            // v1.18.0 (D30): the dedicated release identity when provided;
            // the debug fallback keeps public source builds working.
            signingConfig = if (hasReleaseIdentity) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            // Explicit, deliberate: R8 shrinking/obfuscation stays OFF. AGP 9
            // flipped the release default to minified; that renames the
            // MainActivity/EngineBridge wiring the D11 bytecode gate proves,
            // and changes the shipped artifact's behavior class from every
            // device-tested build (M1/M2). If minification is ever adopted it
            // needs its own verified keep-rule set + a re-run of the whole
            // verification matrix — not a silent default flip.
            isMinifyEnabled = false
        }
    }

    // v1.11.0 signing continuity (key loss): the machine that
    // held the original debug keystore was destroyed, so every prior build's
    // key is unrecoverable — v1.11.0 is the one-time key change. To make
    // every FUTURE build installable in place, the new keystore is COMMITTED
    // to the repo and pinned here explicitly (PKCS12, standard debug
    // credentials). Losing a build machine can then never invalidate the
    // install base again. Distribution is direct APK (D5); the keystore
    // guards a free client, not a secret.
    signingConfigs {
        getByName("debug") {
            storeFile = file("../debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
        // v1.18.0 (D30): the custom "release" config, when the identity is
        // wired in through env/props, is declared ABOVE buildTypes (see the
        // rotation note) so the build type can resolve it eagerly.
    }

    lint {
        // Intentional, documented decisions:
        disable += "OldTargetApi"              // D3: targetSdk 34 for M1-M4; 35 gate at M5
        disable += "AndroidGradlePluginVersion" // AGP version pinned by the Flutter template
        disable += "CustomX509TrustManager"    // D7: exact-cert pinning of the engine certificate
        // D18 (M5): the battery-optimization exemption is a deliberate,
        // user-confirmed request for a long-running sync engine; distribution
        // is direct APK (D5), not Play — the policy note is recorded in D14/D18.
        disable += "BatteryLife"
    }

    // The Syncthing engine is a standalone Go binary shipped as jniLibs/<abi>/libsyncthing.so
    // and executed from nativeLibraryDir. Legacy packaging keeps it uncompressed and
    // page-aligned so it is directly executable after extraction.
    // Reference: syncthing/syncthing-android app/build.gradle.kts (useLegacyPackaging).
    packaging {
        jniLibs {
            useLegacyPackaging = true
            // Debug-only Vulkan validation layer (~250MB per ABI) is not needed
            // for M1 device verification of the sync engine.
            excludes += "lib/*/libVkLayer_khronos_validation.so"
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
