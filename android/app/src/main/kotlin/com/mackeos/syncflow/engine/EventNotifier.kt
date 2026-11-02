package com.mackeos.syncflow.engine

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import com.mackeos.syncflow.MainActivity
import com.mackeos.syncflow.R

/**
 * v1.11.0 (WS-A): user-event notifications on the dedicated `sync_events`
 * channel (second to the low-importance `engine_status` channel), so the
 * user can silence the ticker without losing the engine status.
 *
 * Three event kinds, all REAL observations only — nothing is invented and
 * nothing is sent when the events switch is off:
 *  - **Sync completed** — a folder actually left the syncing states this
 *    poll cycle (observed by [StatusPoller]);
 *  - **Engine restarted** — the watchdog actually performed an auto-restart
 *    ([EngineManager.attemptAutoRestart] returned true);
 *  - **New device pending approval** — the device ID appeared in
 *    /rest/cluster/pending/devices for the first time.
 *
 * Permission-honest: on Android 13+ a notification is only posted when the
 * POST_NOTIFICATIONS grant exists ([NotificationManager.areNotificationsEnabled]).
 */
class EventNotifier(private val appContext: Context) {

    companion object {
        const val CHANNEL_ID = "sync_events"
        private const val TAG = "EventNotifier"
        private const val BASE_NOTIFICATION_ID = 2000
    }

    private var nextId = BASE_NOTIFICATION_ID

    fun createChannel() {
        if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                appContext.getString(R.string.events_channel_name),
                NotificationManager.IMPORTANCE_DEFAULT,
            )
            val nm =
                appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(channel)
        }
    }

    private fun canPost(): Boolean {
        val nm = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.areNotificationsEnabled()
    }

    private fun post(id: Int, title: String, text: String) {
        if (!RunConditionsStore(appContext).eventsEnabled) return
        if (!canPost()) {
            Log.i(TAG, "event suppressed (notifications disabled): $title")
            return
        }
        val launchIntent = Intent(appContext, MainActivity::class.java)
        val pending = PendingIntent.getActivity(
            appContext, 0, launchIntent,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            Notification.Builder(appContext, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(appContext)
        }
        val notification: Notification = builder
            .setSmallIcon(R.drawable.ic_stat_livingmark)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setAutoCancel(true)
            .setContentIntent(pending)
            .build()
        try {
            val nm = appContext.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(id, notification)
        } catch (t: Throwable) {
            Log.w(TAG, "event notification failed", t)
        }
    }

    /** One or more folders finished syncing this cycle. */
    fun notifySyncCompleted(folderCount: Int) {
        post(
            nextId++,
            appContext.getString(R.string.event_sync_completed_title),
            appContext.getString(R.string.event_sync_completed_text, folderCount),
        )
    }

    /** The watchdog auto-restarted the engine. */
    fun notifyWatchdogRestart() {
        post(
            nextId++,
            appContext.getString(R.string.event_watchdog_title),
            appContext.getString(R.string.event_watchdog_text),
        )
    }

    /** A new device showed up in the pending list. */
    fun notifyPendingDevice(deviceId: String) {
        post(
            nextId++,
            appContext.getString(R.string.event_device_title),
            appContext.getString(R.string.event_device_text, deviceId),
        )
    }
}
