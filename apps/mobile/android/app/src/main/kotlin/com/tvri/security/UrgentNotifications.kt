package com.tvri.security

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/// Shared channel setup and urgent notification builder. Channel sound and
/// vibration are immutable after creation; bump the _vN suffix and align the
/// server payload/FcmPushSender if those settings ever change.
object UrgentNotifications {
    const val URGENT_CHANNEL_ID = "secpat_urgent_v2"
    private const val LEGACY_URGENT_CHANNEL_ID = "secpat_urgent"
    private const val NORMAL_CHANNEL_ID = "secpat_normal"
    const val NOTIFICATION_ID = 7101
    private const val REQUEST_OPEN = 7102
    private const val REQUEST_STOP = 7103
    private const val REQUEST_DISMISS = 7104
    const val ACTION_OPEN_URGENT = "com.tvri.security.action.OPEN_URGENT"
    const val EXTRA_INCIDENT_ID = "incident_id"
    const val EXTRA_REPORT_NUMBER = "report_number"

    private val VIBRATION_PATTERN = longArrayOf(
        0, 800, 400, 800, 400, 800, 400, 800, 400, 1500,
    )

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)

        // Bersihkan channel lama dari APK sebelumnya agar tidak tampil ganda.
        manager.deleteNotificationChannel(LEGACY_URGENT_CHANNEL_ID)

        val urgentSound =
            Uri.parse("android.resource://${context.packageName}/${R.raw.urgent_bib}")
        val alarmAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val urgent = NotificationChannel(
            URGENT_CHANNEL_ID,
            "Insiden darurat",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Laporan URGENT: suara alarm panjang dan getaran kuat."
            setSound(urgentSound, alarmAttributes)
            enableVibration(true)
            vibrationPattern = VIBRATION_PATTERN
            enableLights(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }

        val normal = NotificationChannel(
            NORMAL_CHANNEL_ID,
            "Insiden biasa",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "Laporan insiden dengan prioritas normal."
        }

        manager.createNotificationChannels(listOf(urgent, normal))
    }

    fun buildUrgentNotification(
        context: Context,
        title: String,
        body: String,
        incidentId: String,
        reportNumber: String,
        includeStopAction: Boolean,
        onlyAlertOnce: Boolean = true,
    ): Notification {
        val safeTitle = title.ifBlank { "Insiden URGENT" }
        val safeBody = body.ifBlank { "Ada petugas yang meminta bantuan." }
        val openIntent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_OPEN_URGENT
            putExtra(EXTRA_INCIDENT_ID, incidentId)
            putExtra(EXTRA_REPORT_NUMBER, reportNumber)
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val openPending = PendingIntent.getActivity(
            context,
            REQUEST_OPEN,
            openIntent,
            pendingIntentFlags(),
        )

        val builder = NotificationCompat.Builder(context, URGENT_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(safeTitle)
            .setContentText(safeBody)
            .setStyle(NotificationCompat.BigTextStyle().bigText(safeBody))
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOnlyAlertOnce(onlyAlertOnce)
            .setAutoCancel(true)
            .setContentIntent(openPending)
            .setDeleteIntent(
                PendingIntent.getService(
                    context,
                    REQUEST_DISMISS,
                    Intent(context, UrgentAlarmService::class.java)
                        .setAction(UrgentAlarmService.ACTION_DISMISS),
                    pendingIntentFlags(),
                ),
            )

        if (includeStopAction) {
            builder.setOngoing(true)
            builder.addAction(
                R.mipmap.ic_launcher,
                "Matikan suara",
                PendingIntent.getService(
                    context,
                    REQUEST_STOP,
                    Intent(context, UrgentAlarmService::class.java)
                        .setAction(UrgentAlarmService.ACTION_STOP),
                    pendingIntentFlags(),
                ),
            )
        }
        builder.addAction(R.mipmap.ic_launcher, "Lihat", openPending)
        return builder.build()
    }

    fun postFallback(
        context: Context,
        title: String,
        body: String,
        incidentId: String,
        reportNumber: String,
    ) {
        val notification = buildUrgentNotification(
            context,
            title,
            body,
            incidentId,
            reportNumber,
            includeStopAction = false,
            onlyAlertOnce = false,
        )
        try {
            NotificationManagerCompat.from(context).notify(NOTIFICATION_ID, notification)
        } catch (_: SecurityException) {
            // Izin notifikasi ditolak; insiden tetap dapat dibuka dari aplikasi.
        }
    }

    fun cancelUrgent(context: Context) {
        try {
            NotificationManagerCompat.from(context).cancel(NOTIFICATION_ID)
        } catch (_: SecurityException) {
        }
        val stop = Intent(context, UrgentAlarmService::class.java)
            .setAction(UrgentAlarmService.ACTION_DISMISS)
        context.stopService(stop)
    }

    private fun pendingIntentFlags(): Int =
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
}
