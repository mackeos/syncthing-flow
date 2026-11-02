package com.mackeos.syncflow.engine

import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import com.mackeos.syncflow.BuildConfig
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Flutter <-> native bridge for engine control and telemetry.
 *
 * MethodChannel `com.mackeos.syncflow/engine`:
 *   bootstrap        -> {configExists, configDir, binaryPath, abi, versionName, versionCode}
 *   ensureConfig     -> {configReady}          (runs `generate` only if config absent)
 *   getConfigInfo    -> {guiAddress, apiKey}   (in-memory only; never logged)
 *   getCertFingerprint -> {sha256: String?}
 *   startEngine      -> {accepted}
 *   stopEngine       -> {accepted}
 *   restartEngine    -> {accepted}
 *   getEngineState   -> {state, detail?, exitCode?}
 *   getRecentLogs    -> [String]
 *   requestNotificationPermission -> {asked, granted?, sdkInt, error?}
 *   getNotificationPermissionState -> {granted, askedOnce, sdkInt}
 *   getBatteryOptimizationState    -> {ignoring, sdkInt}          (M5, D18)
 *   requestBatteryOptimizationExemption -> {opened, fallback?, error?}
 *   getWebGuiUrl                   -> {url}                       (M5, D7)
 *   openWebGui                     -> {opened, error?}            (M5, D7)
 *   exportConfigBackup {uri}       -> {fileCount, totalBytes}     (M5, D20)
 *   inspectConfigBackup {uri}      -> {hasConfigXml, hasCertPem, hasKeyPem,
 *                                      deviceCount, folderCount, manifest?}
 *   importConfigBackup {uri}       -> {restored:[names], backupDir}
 *                                      (refused with code engineRunning
 *                                       while the engine is STARTING/ACTIVE;
 *                                      failures roll back automatically)
 *   getSyncConditions           -> {wifiOnly, chargingOnly, suspended,
 *                                  suspendReason, resumeAfterBoot,
 *                                  eventsEnabled}                (v1.11.0)
 *   setSyncConditions {wifiOnly?, chargingOnly?} -> same map; the change
 *                                  is applied via the service immediately.
 *   setResumeAfterBoot {enabled}   -> {resumeAfterBoot}           (v1.11.0)
 *   setEventsEnabled {enabled}     -> {eventsEnabled}             (v1.11.0)
 *   openOemAutostartSettings       -> {opened, fallback?, error?} (v1.11.0)
 *
 * EventChannels:
 *   com.mackeos.syncflow/engine/state -> {state, detail?, exitCode?}
 *   com.mackeos.syncflow/engine/logs  -> String (one line per event)
 *
 * Error contract (decision D12): every handler failure is translated
 * into `result.error(...)` — a typed PlatformException on the Dart side.
 * The Android embedding wraps this handler in `catch (RuntimeException)` ONLY
 * (verified at bytecode level in shipped v1.0.3+5): a checked exception
 * escapes into JNI, is dropped by the engine, and reaches Dart as a
 * misleading MissingPluginException — the exact field failure of builds
 * 1.0.2+4 / 1.0.3+5. Background-thread bodies are guarded too: an uncaught
 * exception there would kill the process AND leave the Dart await hanging.
 * Error messages carry exception class names and file shapes/sizes only —
 * never engine secrets (config.xml embeds the API key).
 */
object EngineBridge {

    private const val TAG = "EngineBridge"
    private const val METHOD_CHANNEL = "com.mackeos.syncflow/engine"
    private const val STATE_CHANNEL = "com.mackeos.syncflow/engine/state"
    private const val LOGS_CHANNEL = "com.mackeos.syncflow/engine/logs"

    fun install(manager: EngineManager, messenger: BinaryMessenger, appContext: Context) {
        val pendingResult = AtomicBoolean(false)

        MethodChannel(messenger, METHOD_CHANNEL).setMethodCallHandler { call, result ->
            try {
                handleMethodCall(manager, pendingResult, appContext, call, result)
            } catch (t: Throwable) {
                Log.e(TAG, "method ${call.method} failed", t)
                result.error("bridgeError", "${t.javaClass.simpleName}: ${t.message}", null)
            }
        }

        EventChannel(messenger, STATE_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                var listener: EngineManager.StateListener? = null
                var sink: EventChannel.EventSink? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    sink = events
                    val l = object : EngineManager.StateListener {
                        override fun onStateChanged(state: EngineManager.EngineState) {
                            events?.success(stateMap(state))
                        }
                    }
                    listener = l
                    manager.addStateListener(l)
                }

                override fun onCancel(arguments: Any?) {
                    listener?.let { manager.removeStateListener(it) }
                    listener = null
                    sink = null
                }
            },
        )

        EventChannel(messenger, LOGS_CHANNEL).setStreamHandler(
            object : EventChannel.StreamHandler {
                var listener: EngineManager.LogListener? = null

                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    // Replay the ring buffer so a freshly opened UI has context.
                    manager.recentLogs().forEach { events?.success(it) }
                    val l = object : EngineManager.LogListener {
                        override fun onLogLines(lines: List<String>) {
                            lines.forEach { events?.success(it) }
                        }
                    }
                    listener = l
                    manager.addLogListener(l)
                }

                override fun onCancel(arguments: Any?) {
                    listener?.let { manager.removeLogListener(it) }
                    listener = null
                }
            },
        )
    }

    private fun handleMethodCall(
        manager: EngineManager,
        pendingResult: AtomicBoolean,
        appContext: Context,
        call: MethodCall,
        result: MethodChannel.Result,
    ) {
        when (call.method) {
            "bootstrap" -> {
                val info = manager.bootstrap()
                result.success(
                    mapOf(
                        "configExists" to info.configExists,
                        "configDir" to info.configDir,
                        "binaryPath" to info.binaryPath,
                        "abi" to info.abi,
                        // Build identity: the UI renders this next to the
                        // compile-time version constant so a stale or
                        // mismatched APK is visible on the device itself.
                        "versionName" to BuildConfig.VERSION_NAME,
                        "versionCode" to BuildConfig.VERSION_CODE,
                    ),
                )
            }
            "ensureConfig" -> {
                if (!pendingResult.compareAndSet(false, true)) {
                    result.error("busy", "ensureConfig already running", null)
                    return
                }
                Thread {
                    try {
                        val ready = manager.ensureConfig()
                        pendingResult.set(false)
                        result.success(mapOf("configReady" to ready))
                    } catch (t: Throwable) {
                        pendingResult.set(false)
                        Log.e(TAG, "ensureConfig failed", t)
                        result.error("bridgeError", "${t.javaClass.simpleName}: ${t.message}", null)
                    }
                }.start()
            }
            "getConfigInfo" -> {
                val gui = try {
                    manager.guiConfig()
                } catch (e: ConfigReadException) {
                    // Typed, secret-free diagnostics (sizes/presence only).
                    result.error("configUnreadable", e.message, null)
                    return
                }
                if (gui == null) {
                    result.error("noConfig", "config.xml does not exist yet", null)
                } else {
                    result.success(mapOf("guiAddress" to gui.address, "apiKey" to gui.apiKey))
                }
            }
            "getCertFingerprint" -> {
                result.success(mapOf("sha256" to manager.certFingerprint()))
            }
            "startEngine" -> {
                val accepted = manager.start()
                if (accepted) {
                    val intent = Intent(appContext, EngineService::class.java)
                    // startForegroundService requires API 26; older devices
                    // allow a plain startService from the foreground app.
                    if (android.os.Build.VERSION.SDK_INT >= 26) {
                        appContext.startForegroundService(intent)
                    } else {
                        appContext.startService(intent)
                    }
                }
                result.success(mapOf("accepted" to accepted))
            }
            "stopEngine" -> {
                Thread {
                    try {
                        manager.stop()
                    } catch (t: Throwable) {
                        // Outcome surfaces through state events; a throw here
                        // must never kill the process (uncaught handler).
                        Log.e(TAG, "stopEngine failed", t)
                    }
                }.start()
                result.success(mapOf("accepted" to true))
            }
            "restartEngine" -> {
                Thread {
                    try {
                        manager.restart()
                    } catch (t: Throwable) {
                        Log.e(TAG, "restartEngine failed", t)
                    }
                }.start()
                result.success(mapOf("accepted" to true))
            }
            "getEngineState" -> {
                result.success(stateMap(manager.state))
            }
            "getRecentLogs" -> {
                result.success(manager.recentLogs())
            }
            "requestNotificationPermission" -> {
                // M2 onboarding flow: Dart asks after showing the explanation.
                // Platform-channel handlers run on the main thread, so the
                // synchronous requestPermissions call is safe here; the grant
                // answer arrives asynchronously via MainActivity.
                result.success(NotificationPermission.request(appContext))
            }
            "getNotificationPermissionState" -> {
                result.success(NotificationPermission.stateMap(appContext))
            }
            // ---- M5 background hardening + Web GUI + backup/restore ----
            "getBatteryOptimizationState" -> {
                result.success(SystemIntents.batteryState(appContext))
            }
            "requestBatteryOptimizationExemption" -> {
                result.success(SystemIntents.requestBatteryExemption(appContext))
            }
            "getWebGuiUrl" -> {
                val gui = try {
                    manager.guiConfig()
                } catch (e: ConfigReadException) {
                    result.error("configUnreadable", e.message, null)
                    return
                }
                if (gui == null) {
                    result.error("noConfig", "config.xml does not exist yet", null)
                    return
                }
                result.success(mapOf("url" to webGuiUrl(gui.address)))
            }
            "openWebGui" -> {
                val gui = try {
                    manager.guiConfig()
                } catch (e: ConfigReadException) {
                    result.error("configUnreadable", e.message, null)
                    return
                }
                if (gui == null) {
                    result.error("noConfig", "config.xml does not exist yet", null)
                    return
                }
                result.success(SystemIntents.openWebGui(webGuiUrl(gui.address)))
            }
            "exportConfigBackup" -> {
                val uri = call.argument<String>("uri")
                if (uri.isNullOrEmpty()) {
                    result.error("badArgs", "missing backup destination uri", null)
                    return
                }
                Thread {
                    try {
                        val dest = android.net.Uri.parse(uri)
                        val cr = appContext.contentResolver
                        var count = 0
                        var bytes = 0L
                        cr.openOutputStream(dest)?.use { out ->
                            val r = ConfigBackup.export(manager.homeDir(), BuildConfig.VERSION_NAME, out)
                            count = r.fileCount
                            bytes = r.totalBytes
                        } ?: throw IllegalStateException("destination is not writable")
                        // Sizes/counts only — the archive holds the API key.
                        Log.i(TAG, "config backup written: $count entries, $bytes bytes")
                        result.success(mapOf("fileCount" to count, "totalBytes" to bytes))
                    } catch (t: Throwable) {
                        Log.e(TAG, "config backup export failed", t)
                        result.error("backupError", "${t.javaClass.simpleName}: ${t.message}", null)
                    }
                }.start()
            }
            "inspectConfigBackup" -> {
                val uri = call.argument<String>("uri")
                if (uri.isNullOrEmpty()) {
                    result.error("badArgs", "missing backup source uri", null)
                    return
                }
                Thread {
                    try {
                        val src = android.net.Uri.parse(uri)
                        val contents = appContext.contentResolver.openInputStream(src)?.use {
                            ConfigBackup.inspect(it)
                        } ?: throw IllegalStateException("backup file is not readable")
                        result.success(
                            mapOf(
                                "hasConfigXml" to contents.hasConfigXml,
                                "hasCertPem" to contents.hasCertPem,
                                "hasKeyPem" to contents.hasKeyPem,
                                "deviceCount" to contents.deviceCount,
                                "folderCount" to contents.folderCount,
                                "manifest" to contents.manifest,
                            ),
                        )
                    } catch (t: Throwable) {
                        Log.e(TAG, "config backup inspect failed", t)
                        result.error("backupError", "${t.javaClass.simpleName}: ${t.message}", null)
                    }
                }.start()
            }
            "importConfigBackup" -> {
                val uri = call.argument<String>("uri")
                if (uri.isNullOrEmpty()) {
                    result.error("badArgs", "missing backup source uri", null)
                    return
                }
                when (manager.state.state) {
                    EngineManager.State.STARTING, EngineManager.State.ACTIVE -> {
                        result.error(
                            "engineRunning",
                            "Stop the engine before importing a configuration.",
                            null,
                        )
                        return
                    }
                    else -> Unit
                }
                Thread {
                    try {
                        val src = android.net.Uri.parse(uri)
                        val outcome = appContext.contentResolver.openInputStream(src)?.use {
                            ConfigBackup.restore(manager.homeDir(), it)
                        } ?: throw IllegalStateException("backup file is not readable")
                        when (outcome) {
                            is ConfigBackup.RestoreOutcome.Success -> {
                                Log.i(TAG, "config restored: ${outcome.restoredNames} (previous files kept in ${outcome.backupDirName})")
                                result.success(
                                    mapOf(
                                        "restored" to outcome.restoredNames,
                                        "backupDir" to outcome.backupDirName,
                                    ),
                                )
                            }
                            is ConfigBackup.RestoreOutcome.Failed ->
                                result.error("importFailed", outcome.reason, null)
                        }
                    } catch (t: Throwable) {
                        Log.e(TAG, "config import failed", t)
                        result.error("importFailed", "${t.javaClass.simpleName}: ${t.message}", null)
                    }
                }.start()
            }
            // ---- v1.11.0 (WS-A): always-on background behavior ----
            "getSyncConditions" -> {
                result.success(syncConditionsMap(appContext))
            }
            "setSyncConditions" -> {
                val store = RunConditionsStore(appContext)
                val wifi = call.argument<Boolean>("wifiOnly")
                val charging = call.argument<Boolean>("chargingOnly")
                if (wifi != null) store.setWifiOnly(wifi)
                if (charging != null) store.setChargingOnly(charging)
                // Apply immediately: fire the service trigger from a worker
                // thread. When the service is not running (or the FGS start
                // is rejected by background-start restrictions) the switches
                // are still persisted and will be applied at the next engine
                // start / power / network event.
                Thread {
                    try {
                        val svcIntent = Intent(appContext, EngineService::class.java)
                            .setAction(EngineService.ACTION_APPLY_CONDITIONS)
                        if (android.os.Build.VERSION.SDK_INT >= 26) {
                            appContext.startForegroundService(svcIntent)
                        } else {
                            appContext.startService(svcIntent)
                        }
                    } catch (t: Throwable) {
                        Log.w(TAG, "apply-conditions start rejected", t)
                    }
                }.start()
                result.success(syncConditionsMap(appContext))
            }
            "setResumeAfterBoot" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                RunConditionsStore(appContext).setResumeAfterBoot(enabled)
                result.success(mapOf("resumeAfterBoot" to enabled))
            }
            "setEventsEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                RunConditionsStore(appContext).setEventsEnabled(enabled)
                result.success(mapOf("eventsEnabled" to enabled))
            }
            "openOemAutostartSettings" -> {
                result.success(SystemIntents.openOemAutostartSettings(appContext))
            }
            else -> result.notImplemented()
        }
    }

    private fun stateMap(state: EngineManager.EngineState): Map<String, Any?> = mapOf(
        "state" to state.state.name,
        "detail" to state.detail,
        "exitCode" to state.exitCode,
    )

    /** v1.11.0: full background-behavior state for the settings card. */
    private fun syncConditionsMap(context: Context): Map<String, Any?> {
        val store = RunConditionsStore(context)
        return mapOf(
            "wifiOnly" to store.wifiOnly,
            "chargingOnly" to store.chargingOnly,
            "suspended" to store.suspended,
            "suspendReason" to store.suspendReason,
            "resumeAfterBoot" to store.resumeAfterBoot,
            "eventsEnabled" to store.eventsEnabled,
        )
    }

    /**
     * The URL rule lives in [WebGuiUrls] (pure, unit tested); the bridge only
     * supplies the configured address and maps failures to the error contract.
     */
    private fun webGuiUrl(guiAddress: String): String = WebGuiUrls.fromGuiAddress(guiAddress)
}
