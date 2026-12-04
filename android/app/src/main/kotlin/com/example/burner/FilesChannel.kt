package com.example.burner

import android.app.DownloadManager
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * `burner/files`: saves downloads into Download/Peteca and opens that folder.
 *
 * Owned by the shared engine (not an activity), so background deliveries can
 * be saved while the app is closed. `cacheDir` gives Dart a scratch folder
 * without path_provider, whose JNI lookup fails ("ClassNotFoundException:
 * Landroid/content/Context") on the shared engine.
 */
class FilesChannel(private val context: Context, messenger: BinaryMessenger) {
    private val main = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()

    init {
        MethodChannel(messenger, "burner/files").setMethodCallHandler { call, result ->
            when (call.method) {
                "saveToDownloads" -> saveToDownloads(call.argument("path"), call.argument("name"), call.argument("mimeType"), result)
                "revealDownloads" -> result.success(revealDownloads())
                "cacheDir" -> result.success(context.cacheDir.absolutePath)
                // Stable per device, app signing key and user; only its hash
                // leaves the device (the trial limit, lib/auth/trial_identity.dart).
                "deviceId" -> result.success(
                    android.provider.Settings.Secure.getString(
                        context.contentResolver, android.provider.Settings.Secure.ANDROID_ID)
                )
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Copies the file at [path] into the public Download/Peteca folder
     * (MediaStore, Android 10+) without showing a dialog.
     */
    private fun saveToDownloads(path: String?, name: String?, mime: String?, result: MethodChannel.Result) {
        if (path == null || name == null) {
            result.error("BAD_ARGS", "path and name are required", null)
            return
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            result.error("UNSUPPORTED", "Needs Android 10 or newer", null)
            return
        }
        io.execute {
            try {
                val resolver = context.contentResolver
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, name)
                    put(MediaStore.Downloads.MIME_TYPE, mime ?: "application/octet-stream")
                    put(MediaStore.Downloads.RELATIVE_PATH, "Download/Peteca")
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: throw IllegalStateException("Could not create the file")
                resolver.openOutputStream(uri)?.use { out ->
                    File(path).inputStream().use { it.copyTo(out) }
                } ?: throw IllegalStateException("Could not open the file")
                resolver.update(uri, ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) }, null, null)
                // MediaStore renames duplicates ("name (1).ext"); report the final name.
                var finalName = name
                resolver.query(uri, arrayOf(MediaStore.Downloads.DISPLAY_NAME), null, null, null)?.use {
                    if (it.moveToFirst()) finalName = it.getString(0)
                }
                main.post {
                    result.success(mapOf("uri" to uri.toString(), "display" to "Download/Peteca/$finalName"))
                }
            } catch (e: Exception) {
                main.post { result.error("SAVE_FAILED", e.message, null) }
            }
        }
    }

    /** Opens Download/Peteca in the Files app, or the Downloads list. */
    private fun revealDownloads(): Boolean {
        val folder = Uri.parse("content://com.android.externalstorage.documents/document/primary%3ADownload%2FPeteca")
        val open = Intent(Intent.ACTION_VIEW)
            .setDataAndType(folder, "vnd.android.document/directory")
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(open)
            true
        } catch (_: ActivityNotFoundException) {
            try {
                context.startActivity(Intent(DownloadManager.ACTION_VIEW_DOWNLOADS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                true
            } catch (_: ActivityNotFoundException) {
                false
            }
        }
    }
}
