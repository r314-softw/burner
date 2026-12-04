package com.example.burner

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Foreground service shown while Peteca is "visible nearby": it keeps the
 * process (and the shared Flutter engine, see [EngineHolder]) alive so the
 * device can still receive when the app is closed.
 */
class ReceiverService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }
        ensureChannel(this)
        val notification = buildNotification(
            this,
            intent?.getStringExtra(EXTRA_TITLE) ?: "Peteca is visible nearby",
            intent?.getStringExtra(EXTRA_TEXT) ?: "",
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_NOT_STICKY
    }

    companion object {
        const val ACTION_STOP = "com.example.burner.STOP_RECEIVER"
        const val EXTRA_TITLE = "title"
        const val EXTRA_TEXT = "text"
        private const val NOTIFICATION_ID = 4710
        private const val CHANNEL_ID = "burner_visible"

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            context.getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL_ID, "Visible nearby", NotificationManager.IMPORTANCE_LOW).apply {
                    description = "Shown while Peteca can receive from nearby devices"
                    setShowBadge(false)
                },
            )
        }

        private fun buildNotification(context: Context, title: String, text: String): Notification {
            val open = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            return NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_stat_peteca)
                .setColor(0xFF0A5A80.toInt()) // BurnerTheme.brandBlue (readable on light and dark shades)
                .setContentTitle(title)
                .setContentText(text)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .setCategory(NotificationCompat.CATEGORY_SERVICE)
                .setContentIntent(open)
                .build()
        }
    }
}

/** `burner/background`: start/stop [ReceiverService] from Dart. */
object BackgroundChannel {
    fun register(context: Context, messenger: BinaryMessenger) {
        MethodChannel(messenger, "burner/background").setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val intent = Intent(context, ReceiverService::class.java)
                        .putExtra(ReceiverService.EXTRA_TITLE, call.argument<String>("title"))
                        .putExtra(ReceiverService.EXTRA_TEXT, call.argument<String>("text"))
                    try {
                        context.startForegroundService(intent)
                        result.success(null)
                    } catch (e: Exception) {
                        // Not allowed right now (app in the background on Android 12+).
                        result.error("NOT_ALLOWED", e.message, null)
                    }
                }
                "stop" -> {
                    context.startService(Intent(context, ReceiverService::class.java).setAction(ReceiverService.ACTION_STOP))
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }
}
