package com.example.burner

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.text.format.Formatter
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONArray
import java.security.MessageDigest

/**
 * The pop-up for a Nearby request while Peteca is closed (built from the
 * push payload, since Dart isn't running). Heads-up on the "Send requests"
 * channel, full-screen on the lock screen where allowed, with the files'
 * types and the verification code. Every action opens the app, which
 * re-checks the request with Firestore before answering it.
 */
object RequestNotification {
    const val CHANNEL_ID = "burner_requests"

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        context.getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(
                CHANNEL_ID,
                context.getString(R.string.channel_requests),
                NotificationManager.IMPORTANCE_HIGH,
            ).apply { description = context.getString(R.string.channel_requests_description) },
        )
    }

    /** Same id as the notification Dart shows for this request. */
    private fun idFor(handshakeId: String) = AppNotifications.idFor("request-$handshakeId")

    fun cancel(context: Context, handshakeId: String) {
        NotificationManagerCompat.from(context).cancel(idFor(handshakeId))
    }

    fun show(context: Context, data: Map<String, String>) {
        val id = data["handshakeId"] ?: return
        if (!AppNotifications.canNotify(context)) return
        val left = (data["expiresAt"]?.toLongOrNull() ?: 0L) - System.currentTimeMillis()
        if (left <= 0) return
        ensureChannel(context)

        val from = data["fromName"].orEmpty().ifBlank { "Peteca" }
        val code = verificationCode(data["beaconId"].orEmpty(), data["nonce"].orEmpty())
        val lines = fileLines(context, data)
        val body = context.getString(R.string.request_body, code)
        val style = NotificationCompat.InboxStyle().addLine(body)
        lines.forEach { style.addLine(it) }

        val open = openIntent(context, id, "")
        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_peteca)
            .setColor(0xFF0A5A80.toInt()) // BurnerTheme.brandBlue (readable on light and dark shades)
            .setContentTitle(context.getString(R.string.request_title, from))
            .setContentText(body)
            .setStyle(style)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setAutoCancel(true)
            .setTimeoutAfter(left)
            .setContentIntent(open)
            .setFullScreenIntent(open, true)
            .addAction(0, context.getString(R.string.request_decline), openIntent(context, id, "decline"))
            .addAction(0, context.getString(R.string.request_accept), openIntent(context, id, "accept"))
            .build()
        NotificationManagerCompat.from(context).notify(idFor(id), notification)
    }

    private fun openIntent(context: Context, handshakeId: String, button: String): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .setAction(PushChannel.ACTION_REQUEST)
            .putExtra(PushChannel.EXTRA_HANDSHAKE, handshakeId)
            .putExtra(PushChannel.EXTRA_BUTTON, button)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_NEW_TASK)
        return PendingIntent.getActivity(
            context,
            AppNotifications.idFor("push/$handshakeId/$button"),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    /** "🖼️ photo.jpg · 2.1 MB" per file (first 5), then the text note. */
    private fun fileLines(context: Context, data: Map<String, String>): List<String> {
        val lines = mutableListOf<String>()
        val files = try {
            JSONArray(data["files"] ?: "[]")
        } catch (_: Exception) {
            JSONArray()
        }
        for (i in 0 until minOf(files.length(), 5)) {
            val f = files.optJSONObject(i) ?: continue
            val name = f.optString("n")
            val size = Formatter.formatShortFileSize(context, f.optLong("s"))
            lines.add("${emoji(name, f.optString("t"))} $name · $size")
        }
        val count = data["fileCount"]?.toIntOrNull() ?: files.length()
        if (count > 5) {
            lines.add(context.resources.getQuantityString(R.plurals.request_more_files, count - 5, count - 5))
        }
        if (data["hasText"] == "true") lines.add("📝 ${context.getString(R.string.request_text_note)}")
        return lines
    }

    /** Mirrors FileKind in lib/util/file_kind.dart. */
    private fun emoji(name: String, type: String): String {
        val t = type.lowercase()
        val n = name.lowercase()
        return when {
            t.startsWith("image/") -> "🖼️"
            t.startsWith("video/") -> "🎬"
            t.startsWith("audio/") -> "🎵"
            t == "application/pdf" || n.endsWith(".pdf") -> "📕"
            t.contains("zip") || t.contains("tar") || t.contains("gzip") -> "🗜️"
            t.startsWith("text/") || t.contains("json") -> "📝"
            n.endsWith(".apk") || n.endsWith(".deb") || n.endsWith(".exe") -> "📦"
            else -> "📄"
        }
    }

    /** Mirrors Handshake.verificationCodeFor in lib/nearby/handshake.dart. */
    fun verificationCode(beaconId: String, nonce: String): String {
        val d = MessageDigest.getInstance("SHA-256").digest("burner-handshake:$beaconId:$nonce".toByteArray())
        val n = ((d[0].toInt() and 0xff shl 24) or (d[1].toInt() and 0xff shl 16) or
            (d[2].toInt() and 0xff shl 8) or (d[3].toInt() and 0xff)) and 0x7fffffff
        return (n % 10000).toString().padStart(4, '0')
    }
}
