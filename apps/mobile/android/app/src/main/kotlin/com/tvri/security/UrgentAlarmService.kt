package com.tvri.security

import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat

/// Foreground media service for background urgent alerts. Keeps the alarm
/// looping for a bounded time even when the Flutter activity is gone.
class UrgentAlarmService : Service() {
    companion object {
        const val ACTION_START = "com.tvri.security.action.START_URGENT_ALARM"
        const val ACTION_STOP = "com.tvri.security.action.STOP_URGENT_ALARM"
        const val ACTION_DISMISS = "com.tvri.security.action.DISMISS_URGENT_ALARM"
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_BODY = "body"
        private const val EXTRA_INCIDENT_ID = "incident_id"
        private const val EXTRA_REPORT_NUMBER = "report_number"
        private const val ALARM_TIMEOUT_MS = 60_000L

        @Volatile
        var isRinging: Boolean = false
            private set

        fun start(
            context: Context,
            title: String,
            body: String,
            incidentId: String,
            reportNumber: String,
        ) {
            val intent = Intent(context, UrgentAlarmService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_TITLE, title)
                putExtra(EXTRA_BODY, body)
                putExtra(EXTRA_INCIDENT_ID, incidentId)
                putExtra(EXTRA_REPORT_NUMBER, reportNumber)
            }
            ContextCompat.startForegroundService(context, intent)
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private val timeoutRunnable = Runnable { finishAlarm(keepNotification = true) }

    private var foreground = false
    private var active = false
    private var title = ""
    private var body = ""
    private var incidentId = ""
    private var reportNumber = ""

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                finishAlarm(keepNotification = true)
                return START_NOT_STICKY
            }
            ACTION_DISMISS -> {
                finishAlarm(keepNotification = false)
                return START_NOT_STICKY
            }
            ACTION_START -> {
                UrgentNotifications.ensureChannels(this)
                title = intent.getStringExtra(EXTRA_TITLE).orEmpty()
                body = intent.getStringExtra(EXTRA_BODY).orEmpty()
                incidentId = intent.getStringExtra(EXTRA_INCIDENT_ID).orEmpty()
                reportNumber = intent.getStringExtra(EXTRA_REPORT_NUMBER).orEmpty()
                val notification = UrgentNotifications.buildUrgentNotification(
                    this,
                    title,
                    body,
                    incidentId,
                    reportNumber,
                    includeStopAction = true,
                )
                val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK
                } else {
                    0
                }
                ServiceCompat.startForeground(
                    this,
                    UrgentNotifications.NOTIFICATION_ID,
                    notification,
                    type,
                )
                foreground = true
                active = true
                isRinging = true
                UrgentAlarmPlayer.start(this)
                handler.removeCallbacks(timeoutRunnable)
                handler.postDelayed(timeoutRunnable, ALARM_TIMEOUT_MS)
                return START_NOT_STICKY
            }
            else -> {
                finishAlarm(keepNotification = false)
                return START_NOT_STICKY
            }
        }
    }

    private fun finishAlarm(keepNotification: Boolean) {
        handler.removeCallbacks(timeoutRunnable)
        UrgentAlarmPlayer.stop()
        isRinging = false
        val wasActive = active
        active = false

        if (keepNotification && wasActive) {
            val updated = UrgentNotifications.buildUrgentNotification(
                this,
                title,
                body,
                incidentId,
                reportNumber,
                includeStopAction = false,
            )
            try {
                NotificationManagerCompat.from(this)
                    .notify(UrgentNotifications.NOTIFICATION_ID, updated)
            } catch (_: SecurityException) {
            }
            if (foreground) {
                ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_DETACH)
                foreground = false
            }
        } else {
            try {
                NotificationManagerCompat.from(this)
                    .cancel(UrgentNotifications.NOTIFICATION_ID)
            } catch (_: SecurityException) {
            }
            if (foreground) {
                ServiceCompat.stopForeground(this, ServiceCompat.STOP_FOREGROUND_REMOVE)
                foreground = false
            }
        }
        stopSelf()
    }

    override fun onDestroy() {
        handler.removeCallbacks(timeoutRunnable)
        UrgentAlarmPlayer.stop()
        isRinging = false
        super.onDestroy()
    }
}
