package com.tvri.security

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        // Android mengunci suara/getaran channel setelah pertama dibuat; update
        // APK tidak mengubah channel dengan ID sama. Naikkan sufiks _vN bila
        // setelan urgent berubah dan samakan dengan payload FcmPushSender.
        private const val URGENT_CHANNEL_ID = "secpat_urgent_v2"
        private const val LEGACY_URGENT_CHANNEL_ID = "secpat_urgent"
        private const val NORMAL_CHANNEL_ID = "secpat_normal"
        private const val ALARM_METHOD_CHANNEL = "com.tvri.security/urgent_alarm"
        private const val NOTIFICATION_PERMISSION_REQUEST = 9001

        private val VIBRATION_PATTERN = longArrayOf(
            0, 800, 400, 800, 400, 800, 400, 800, 400, 1500,
        )
    }

    private var alarmPlayer: MediaPlayer? = null
    private var alarmVibrator: Vibrator? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
        requestNotificationPermissionIfNeeded()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        startUrgentAlarm()
                        result.success(null)
                    }
                    "stop" -> {
                        stopUrgentAlarm()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        stopUrgentAlarm()
        super.onDestroy()
    }

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                NOTIFICATION_PERMISSION_REQUEST,
            )
        }
    }

    // FCM notification payloads select these channels by id. On Android 8+
    // the channel, not the message, owns the sound and vibration.
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)

        // Bersihkan channel lama dari APK sebelumnya agar tidak tampil ganda.
        manager.deleteNotificationChannel(LEGACY_URGENT_CHANNEL_ID)

        val urgentSound =
            Uri.parse("android.resource://$packageName/${R.raw.urgent_bib}")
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

    // Foreground urgent alert: loop the loud alarm file on the alarm stream and
    // vibrate with the same long repeating waveform as the notification channel.
    private fun startUrgentAlarm() {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager =
                getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        alarmVibrator = vibrator
        if (vibrator != null && vibrator.hasVibrator()) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                vibrator.vibrate(VibrationEffect.createWaveform(VIBRATION_PATTERN, 0), attributes)
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(VIBRATION_PATTERN, 0)
            }
        }

        val existing = alarmPlayer
        if (existing != null) {
            try {
                existing.start()
            } catch (_: IllegalStateException) {
            }
            return
        }

        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val player = MediaPlayer.create(this, R.raw.urgent_bib, attributes, 0)
            ?: MediaPlayer.create(this, R.raw.urgent_bib)
        if (player != null) {
            player.isLooping = true
            player.setVolume(1f, 1f)
            player.start()
            alarmPlayer = player
        }
    }

    private fun stopUrgentAlarm() {
        alarmPlayer?.let { player ->
            try {
                if (player.isPlaying) player.stop()
            } catch (_: IllegalStateException) {
            } finally {
                player.release()
            }
        }
        alarmPlayer = null
        alarmVibrator?.cancel()
        alarmVibrator = null
    }
}
