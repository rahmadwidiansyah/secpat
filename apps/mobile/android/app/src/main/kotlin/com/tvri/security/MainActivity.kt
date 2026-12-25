package com.tvri.security

import android.Manifest
import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    companion object {
        // Android mengunci suara/getaran channel setelah pertama dibuat; update
        // APK tidak mengubah channel dengan ID sama. Naikkan sufiks _vN bila
        // setelan urgent berubah dan samakan dengan payload FcmPushSender.
        private const val URGENT_CHANNEL_ID = "secpat_urgent_v2"
        private const val LEGACY_URGENT_CHANNEL_ID = "secpat_urgent"
        private const val NORMAL_CHANNEL_ID = "secpat_normal"
        private const val ALARM_METHOD_CHANNEL = "com.tvri.security/urgent_alarm"
        private const val UPDATE_METHOD_CHANNEL = "com.tvri.security/app_update"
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATE_METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentVersion" -> {
                        try {
                            result.success(currentVersionInfo())
                        } catch (error: Exception) {
                            result.error(
                                "VERSION_FAILED",
                                error.message ?: "Gagal membaca versi aplikasi",
                                null,
                            )
                        }
                    }
                    "inspectApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENT", "Path APK kosong", null)
                        } else {
                            try {
                                result.success(inspectApk(path))
                            } catch (error: Exception) {
                                result.error(
                                    "INSPECT_FAILED",
                                    error.message ?: "Gagal memeriksa APK",
                                    null,
                                )
                            }
                        }
                    }
                    "canRequestPackageInstalls" -> {
                        result.success(canRequestPackageInstalls())
                    }
                    "openInstallPermissionSettings" -> {
                        openInstallPermissionSettings()
                        result.success(null)
                    }
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENT", "Path APK kosong", null)
                        } else {
                            try {
                                result.success(installApk(path))
                            } catch (error: Exception) {
                                result.error(
                                    "INSTALL_FAILED",
                                    error.message ?: "Gagal membuka pemasang APK",
                                    null,
                                )
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun currentVersionInfo(): Map<String, Any> {
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(
                packageName,
                PackageManager.PackageInfoFlags.of(0),
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(packageName, 0)
        }
        return mapOf(
            "versionName" to (info.versionName ?: ""),
            "versionCode" to versionCodeOf(info),
        )
    }

    private fun archivePackageInfo(path: String, flags: Int): PackageInfo? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageArchiveInfo(
                path,
                PackageManager.PackageInfoFlags.of(flags.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageArchiveInfo(path, flags)
        }
    }

    private fun versionCodeOf(info: PackageInfo): Long {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            info.versionCode.toLong()
        }
    }

    @SuppressLint("NewApi")
    private fun inspectApk(path: String): Map<String, Any> {
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }
        val info = archivePackageInfo(path, flags)
            ?: throw IllegalArgumentException("APK tidak dapat dibaca")
        val rawSigners: List<ByteArray> = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = info.signingInfo
                ?: throw IllegalArgumentException("APK tidak memiliki informasi tanda tangan")
            signingInfo.apkContentsSigners?.map { it.toByteArray() } ?: emptyList()
        } else {
            @Suppress("DEPRECATION")
            info.signatures?.map { it.toByteArray() } ?: emptyList()
        }
        if (rawSigners.isEmpty()) {
            throw IllegalArgumentException("APK tidak ditandatangani")
        }
        val digests = rawSigners.map { bytes ->
            MessageDigest.getInstance("SHA-256")
                .digest(bytes)
                .joinToString("") { "%02x".format(it) }
        }
        return mapOf(
            "packageName" to info.packageName,
            "versionCode" to versionCodeOf(info),
            "versionName" to (info.versionName ?: ""),
            "signers" to digests,
        )
    }

    private fun canRequestPackageInstalls(): Boolean {
        return Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            packageManager.canRequestPackageInstalls()
    }

    private fun openInstallPermissionSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            )
        } else {
            Intent(Settings.ACTION_SECURITY_SETTINGS)
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (_: Exception) {
            try {
                startActivity(
                    Intent(Settings.ACTION_SECURITY_SETTINGS)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                )
            } catch (_: Exception) {
                // Tidak ada layar pengaturan yang bisa dibuka; UI menampilkan pesan.
            }
        }
    }

    private fun installApk(path: String): Boolean {
        val file = File(path)
        if (!file.exists()) {
            throw IllegalArgumentException("File APK tidak ditemukan")
        }
        val updateDirectory = File(cacheDir, "update").canonicalFile
        if (!file.canonicalFile.path.startsWith(updateDirectory.path + File.separator)) {
            throw IllegalArgumentException("Path APK di luar folder update")
        }
        if (!canRequestPackageInstalls()) {
            return false
        }
        val uri = FileProvider.getUriForFile(
            this,
            "$packageName.fileprovider",
            file,
        )
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            clipData = ClipData.newRawUri("apk", uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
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
