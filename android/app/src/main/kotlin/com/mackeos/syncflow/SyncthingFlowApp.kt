package com.mackeos.syncflow

import android.app.Application
import com.mackeos.syncflow.engine.EngineManager

/**
 * Application-scoped engine ownership.
 *
 * The engine manager lives at application scope (not activity or service
 * scope) so the engine survives screen rotation and brief UI absence; the
 * foreground service keeps the whole process alive while the engine runs.
 */
class SyncthingFlowApp : Application() {

    val engineManager: EngineManager by lazy { EngineManager(this) }
}
