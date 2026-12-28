package com.tvri.security

import android.app.ActivityManager
import android.app.KeyguardManager
import android.content.Context
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService

/// Handles our data-only urgent push when the app is not foreground. Extending
/// FlutterFire's service keeps its token/registration callbacks working; the
/// manifest priority makes FCM resolve this subclass instead of the plugin's
/// empty onMessageReceived implementation.
class SecPatFirebaseMessagingService : FlutterFirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        super.onMessageReceived(message)
        val data = message.data
        if (data["type"] != "urgent_incident") return
        // Foreground messages are routed by FlutterFire to Dart, which shows
        // the dialog and owns the alarm. Use the same foreground check as
        // FlutterFire so exactly one path handles every message.
        if (isForegroundForFlutterFire()) return

        val title = data["title"].orEmpty().ifBlank { "Insiden URGENT" }
        val body = data["body"].orEmpty().ifBlank { "Ada petugas yang meminta bantuan." }
        val incidentId = data["incident_id"].orEmpty()
        val reportNumber = data["report_number"].orEmpty()
        try {
            UrgentAlarmService.start(this, title, body, incidentId, reportNumber)
        } catch (_: Exception) {
            // Some OEMs can still deny a background foreground-service start;
            // keep a one-shot notification with the same channel sound.
            UrgentNotifications.ensureChannels(this)
            UrgentNotifications.postFallback(this, title, body, incidentId, reportNumber)
        }
    }

    private fun isForegroundForFlutterFire(): Boolean {
        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (keyguard?.isKeyguardLocked == true) return false
        val activityManager =
            getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return false
        val processes = activityManager.runningAppProcesses ?: return false
        return processes.any { process ->
            process.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND &&
                process.processName == packageName
        }
    }
}
