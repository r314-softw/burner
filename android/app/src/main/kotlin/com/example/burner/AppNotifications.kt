package com.example.burner

import android.Manifest
import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Notifications for Nearby requests and received files, on the
 * `burner/notifications` channel. Taps open the app; buttons (Accept, Decline,
 * Show in folder…) are handled without opening it. Both are reported to Dart
 * as `onEvent {id, button, payload}`.
 */
class AppNotifications(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, CHANNEL)
    private var permissionResult: MethodChannel.Result? = null

    /** The foreground activity, for the permission dialog. */
    var activity: Activity? = null

    init {
        ensureChannel()
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "show" -> {
                    show(
                        call.argument<String>("id") ?: "",
                        call.argument<String>("title") ?: "",
                        call.argument<String>("body") ?: "",
                        call.argument<String>("payload") ?: "",
                        call.argument<List<Map<String, String>>>("buttons") ?: emptyList(),
                        call.argument<List<String>>("lines") ?: emptyList(),
                        call.argument<Boolean>("urgent") ?: false,
                        (call.argument<Number>("timeoutMs") ?: 0).toLong(),
                    )
                    result.success(null)
                }
                "cancel" -> {
                    NotificationManagerCompat.from(context).cancel(idFor(call.argument<String>("id") ?: ""))
                    result.success(null)
                }
                "requestPermission" -> requestPermission(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun canNotify() = canNotify(context)

    private fun requestPermission(result: MethodChannel.Result) {
        if (canNotify()) {
            result.success(true)
            return
        }
        val host = activity
        if (host == null) {
            result.success(false)
            return
        }
        permissionResult = result
        host.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), PERMISSION_CODE)
    }

    fun onPermissionResult(code: Int, granted: Boolean) {
        if (code != PERMISSION_CODE) return
        permissionResult?.success(granted)
        permissionResult = null
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Transfers", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Requests and files from nearby devices"
            },
        )
        RequestNotification.ensureChannel(context)
    }

    private fun show(
        id: String,
        title: String,
        body: String,
        payload: String,
        buttons: List<Map<String, String>>,
        lines: List<String>,
        urgent: Boolean,
        timeoutMs: Long,
    ) {
        if (!canNotify()) return
        val style = if (lines.isEmpty()) {
            NotificationCompat.BigTextStyle().bigText(body)
        } else {
            NotificationCompat.InboxStyle().addLine(body).also { s -> lines.forEach { s.addLine(it) } }
        }
        val tap = tapIntent(id, payload)
        val builder = NotificationCompat.Builder(context, if (urgent) RequestNotification.CHANNEL_ID else CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_peteca)
            .setColor(0xFF0A5A80.toInt()) // BurnerTheme.brandBlue (readable on light and dark shades)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(style)
            .setPriority(if (urgent) NotificationCompat.PRIORITY_MAX else NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setAutoCancel(true)
            .setContentIntent(tap)
        // A request pops up over other apps (full screen on the lock screen
        // where the system allows it) and disappears when it expires.
        if (urgent) builder.setFullScreenIntent(tap, true)
        if (timeoutMs > 0) builder.setTimeoutAfter(timeoutMs)
        for (button in buttons) {
            val buttonId = button["id"] ?: continue
            builder.addAction(0, button["label"] ?: buttonId, buttonIntent(id, buttonId, payload))
        }
        NotificationManagerCompat.from(context).notify(idFor(id), builder.build())
    }

    private fun tapIntent(id: String, payload: String): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .setAction(ACTION_EVENT)
            .putExtra(EXTRA_ID, id)
            .putExtra(EXTRA_BUTTON, "")
            .putExtra(EXTRA_PAYLOAD, payload)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_NEW_TASK)
        return PendingIntent.getActivity(context, idFor("$id/tap"), intent, FLAGS)
    }

    private fun buttonIntent(id: String, button: String, payload: String): PendingIntent {
        val intent = Intent(context, NotificationActionReceiver::class.java)
            .setAction(ACTION_EVENT)
            .putExtra(EXTRA_ID, id)
            .putExtra(EXTRA_BUTTON, button)
            .putExtra(EXTRA_PAYLOAD, payload)
        return PendingIntent.getBroadcast(context, idFor("$id/$button"), intent, FLAGS)
    }

    /** Reports a tap or button press to Dart. Returns false if Dart isn't running. */
    fun dispatch(id: String, button: String, payload: String) {
        NotificationManagerCompat.from(context).cancel(idFor(id))
        channel.invokeMethod("onEvent", mapOf("id" to id, "button" to button, "payload" to payload))
    }

    fun dispatchFrom(intent: Intent?) {
        if (intent?.action != ACTION_EVENT) return
        val id = intent.getStringExtra(EXTRA_ID) ?: return
        intent.action = null // don't replay after a rotation
        dispatch(id, intent.getStringExtra(EXTRA_BUTTON) ?: "", intent.getStringExtra(EXTRA_PAYLOAD) ?: "")
    }

    companion object {
        const val CHANNEL = "burner/notifications"
        const val CHANNEL_ID = "burner_transfers"
        const val ACTION_EVENT = "com.example.burner.NOTIFICATION_EVENT"
        const val EXTRA_ID = "id"
        const val EXTRA_BUTTON = "button"
        const val EXTRA_PAYLOAD = "payload"
        const val PERMISSION_CODE = 4711
        private val FLAGS = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

        fun idFor(key: String): Int = key.hashCode() and 0x7fffffff

        fun canNotify(context: Context) = Build.VERSION.SDK_INT < 33 ||
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED
    }
}

/** Handles notification buttons while the app is closed (the engine is kept alive by the service). */
class NotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getStringExtra(AppNotifications.EXTRA_ID) ?: return
        val button = intent.getStringExtra(AppNotifications.EXTRA_BUTTON) ?: ""
        val payload = intent.getStringExtra(AppNotifications.EXTRA_PAYLOAD) ?: ""
        val notifications = EngineHolder.notifications
        if (notifications == null) {
            // Process was restarted: nothing can act on it any more.
            NotificationManagerCompat.from(context).cancel(AppNotifications.idFor(id))
            return
        }
        notifications.dispatch(id, button, payload)
    }
}
