package com.secpat.secpat_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    // FCM notification payloads select these channels by id. On Android 8+
    // the channel, not the message, owns the sound and vibration.
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)

        val urgentSound = Uri.parse("android.resource://$packageName/${R.raw.urgent_bib}")
        val audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val urgent = NotificationChannel(
            "secpat_urgent",
            "Insiden darurat",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Laporan URGENT: suara alarm panjang dan getaran kuat."
            setSound(urgentSound, audioAttributes)
            enableVibration(true)
            vibrationPattern = longArrayOf(0, 800, 400, 800, 400, 800, 400, 800, 400, 1500)
            enableLights(true)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }

        val normal = NotificationChannel(
            "secpat_normal",
            "Insiden biasa",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "Laporan insiden dengan prioritas normal."
        }

        manager.createNotificationChannels(listOf(urgent, normal))
    }
}
