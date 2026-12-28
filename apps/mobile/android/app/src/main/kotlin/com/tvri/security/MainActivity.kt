package com.tvri.security

import android.Manifest
import android.annotation.SuppressLint
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    companion object {
        private const val ALARM_METHOD_CHANNEL = "com.tvri.security/urgent_alarm"
        private const val URGENT_PUSH_METHOD_CHANNEL = "com.tvri.security/urgent_push"
        private const val UPDATE_METHOD_CHANNEL = "com.tvri.security/app_update"
        private const val NOTIFICATION_PERMISSION_REQUEST = 9001
    }

    private var alarmOwnedByActivity = false
    private var urgentPushChannel: MethodChannel? = null
    private var pendingIncident: Map<String, String>? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        UrgentNotifications.ensureChannels(this)
        requestNotificationPermissionIfNeeded()
        handleUrgentIntent(intent, warm = false)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleUrgentIntent(intent, warm = true)
    }

    override fun onResume() {
        super.onResume()
        if (UrgentAlarmService.isRinging) {
            UrgentNotifications.cancelUrgent(this)
            alarmOwnedByActivity = false
        }
    }

    private fun handleUrgentIntent(intent: Intent?, warm: Boolean) {
        if (intent == null) return
        val incidentId = intent
            .getStringExtra(UrgentNotifications.EXTRA_INCIDENT_ID)
            .orEmpty()
            .trim()
        if (intent.action != UrgentNotifications.ACTION_OPEN_URGENT && incidentId.isEmpty()) {
            return
        }
        val reportNumber = intent
            .getStringExtra(UrgentNotifications.EXTRA_REPORT_NUMBER)
            .orEmpty()
        UrgentNotifications.cancelUrgent(this)
        alarmOwnedByActivity = false
        val payload = mapOf(
            "incident_id" to incidentId,
            "report_number" to reportNumber,
        )
        val channel = urgentPushChannel
        if (warm && channel != null) {
            pendingIncident = null
            channel.invokeMethod("openIncident", payload)
        } else {
            pendingIncident = payload
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, URGENT_PUSH_METHOD_CHANNEL)
            .also { channel ->
                urgentPushChannel = channel
                channel.setMethodCallHandler { call, result ->
                    when (call.method) {
                        "takePendingIncident" -> {
                            val pending = pendingIncident
                            pendingIncident = null
                            result.success(pending)
                        }
                        else -> result.notImplemented()
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> {
                        UrgentAlarmPlayer.start(this)
                        alarmOwnedByActivity = true
                        result.success(null)
                    }
                    "stop" -> {
                        UrgentAlarmPlayer.stop()
                        alarmOwnedByActivity = false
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
                    "getDeviceInfo" -> {
                        result.success(
                            mapOf(
                                "manufacturer" to Build.MANUFACTURER,
                                "model" to Build.MODEL,
                                "brand" to Build.BRAND,
                                "device" to Build.DEVICE,
                            ),
                        )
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
        if (alarmOwnedByActivity && !UrgentAlarmService.isRinging) {
            UrgentAlarmPlayer.stop()
        }
        alarmOwnedByActivity = false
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
}
