package com.tvri.security

import android.content.Context
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

/// Plays the looping alarm and strong vibration on the alarm stream. Shared by
/// the foreground Flutter dialog and the background foreground-service alarm.
object UrgentAlarmPlayer {
    private val VIBRATION_PATTERN = longArrayOf(
        0, 800, 400, 800, 400, 800, 400, 800, 400, 1500,
    )

    private var player: MediaPlayer? = null
    private var vibrator: Vibrator? = null

    @Synchronized
    fun start(context: Context) {
        val app = context.applicationContext
        val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager =
                app.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            app.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
        vibrator = vib
        if (vib != null && vib.hasVibrator()) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val attributes = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                vib.vibrate(
                    VibrationEffect.createWaveform(VIBRATION_PATTERN, 0),
                    attributes,
                )
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(VIBRATION_PATTERN, 0)
            }
        }

        val existing = player
        if (existing != null) {
            try {
                if (!existing.isPlaying) existing.start()
            } catch (_: IllegalStateException) {
            }
            return
        }

        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val created = MediaPlayer.create(app, R.raw.urgent_bib, attributes, 0)
            ?: MediaPlayer.create(app, R.raw.urgent_bib)
        if (created != null) {
            try {
                created.setWakeMode(app, PowerManager.PARTIAL_WAKE_LOCK)
            } catch (_: Exception) {
            }
            created.isLooping = true
            created.setVolume(1f, 1f)
            created.start()
            player = created
        }
    }

    @Synchronized
    fun stop() {
        player?.let { active ->
            try {
                if (active.isPlaying) active.stop()
            } catch (_: IllegalStateException) {
            } finally {
                active.release()
            }
        }
        player = null
        vibrator?.cancel()
        vibrator = null
    }
}
