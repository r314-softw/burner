package com.example.burner

import android.app.DownloadManager
import android.content.ActivityNotFoundException
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/**
 * Receives "Share → Peteca" from other apps (ACTION_SEND / ACTION_SEND_MULTIPLE)
 * and hands the content to Dart over the `burner/share` channel.
 *
 * Shared files arrive as content:// URIs that may stop being readable once the
 * sending app's grant expires, so they are copied into the cache first and
 * Dart receives plain file paths.
 */
class MainActivity : FlutterActivity() {
    private val main = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()
    private var channel: MethodChannel? = null

    /** Share that arrived before Dart asked for it (cold start). */
    private var pending: Map<String, Any?>? = null
    private var pendingReady = false
    private var waiting: MethodChannel.Result? = null

    // One engine for the process, so Dart keeps running with the screen closed
    // (see EngineHolder and ReceiverService).
    override fun provideFlutterEngine(context: Context): FlutterEngine = EngineHolder.get(context)

    override fun shouldDestroyEngineWithHost(): Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        if (!EngineHolder.pluginsRegistered) {
            EngineHolder.pluginsRegistered = true
            super.configureFlutterEngine(flutterEngine)
        }
        EngineHolder.notifications?.activity = this
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeInitialShare" -> {
                        EngineHolder.initialShareTaken = true
                        if (pendingReady) {
                            result.success(pending)
                            pending = null
                        } else {
                            waiting = result
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FILES_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> saveToDownloads(call.argument("path"), call.argument("name"), call.argument("mimeType"), result)
                    "revealDownloads" -> result.success(revealDownloads())
                    else -> result.notImplemented()
                }
            }
        clearOldShares()
        readShare(intent) { payload ->
            if (EngineHolder.initialShareTaken) {
                // Dart is already running (kept alive): deliver it as a new share.
                if (payload != null) channel?.invokeMethod("onShare", payload)
                return@readShare
            }
            pending = payload
            pendingReady = true
            waiting?.let {
                it.success(payload)
                pending = null
                waiting = null
            }
        }
    }

    override fun onResume() {
        super.onResume()
        EngineHolder.notifications?.activity = this
        // A notification tap that (re)opened the app.
        EngineHolder.notifications?.dispatchFrom(intent)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, grants: IntArray) {
        super.onRequestPermissionsResult(code, permissions, grants)
        EngineHolder.notifications?.onPermissionResult(code, grants.firstOrNull() == PackageManager.PERMISSION_GRANTED)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        EngineHolder.notifications?.dispatchFrom(intent)
        readShare(intent) { payload ->
            if (payload != null) channel?.invokeMethod("onShare", payload)
        }
    }

    override fun onDestroy() {
        if (EngineHolder.notifications?.activity === this) EngineHolder.notifications?.activity = null
        io.shutdown()
        super.onDestroy()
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
                val resolver = contentResolver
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
            startActivity(open)
            true
        } catch (_: ActivityNotFoundException) {
            try {
                startActivity(Intent(DownloadManager.ACTION_VIEW_DOWNLOADS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                true
            } catch (_: ActivityNotFoundException) {
                false
            }
        }
    }

    /** Parses [intent] off the main thread and calls [done] on it. */
    private fun readShare(intent: Intent?, done: (Map<String, Any?>?) -> Unit) {
        val action = intent?.action
        if (action != Intent.ACTION_SEND && action != Intent.ACTION_SEND_MULTIPLE) {
            done(null)
            return
        }
        // Don't replay the same share after a configuration change.
        intent.action = null
        io.execute {
            val payload = try {
                buildPayload(intent, action)
            } catch (e: Exception) {
                mapOf("error" to (e.message ?: "Could not read the shared content"))
            }
            main.post { done(payload) }
        }
    }

    private fun buildPayload(intent: Intent, action: String): Map<String, Any?> {
        val uris = mutableListOf<Uri>()
        if (action == Intent.ACTION_SEND) {
            streamExtra(intent)?.let { uris.add(it) }
        } else {
            uris.addAll(streamListExtra(intent))
        }
        val dir = File(cacheDir, "shared/${System.currentTimeMillis()}").apply { mkdirs() }
        val files = uris.mapIndexedNotNull { i, uri -> copyToCache(uri, dir, i) }

        val text = listOfNotNull(
            intent.getStringExtra(Intent.EXTRA_SUBJECT),
            intent.getCharSequenceExtra(Intent.EXTRA_TEXT)?.toString(),
        ).filter { it.isNotBlank() }.distinct().joinToString("\n")

        return mapOf("files" to files, "text" to text)
    }

    private fun copyToCache(uri: Uri, dir: File, index: Int): Map<String, Any?>? {
        var name = "shared_$index"
        var size = -1L
        contentResolver.query(uri, null, null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val n = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val s = c.getColumnIndex(OpenableColumns.SIZE)
                if (n >= 0 && !c.isNull(n)) name = c.getString(n)
                if (s >= 0 && !c.isNull(s)) size = c.getLong(s)
            }
        }
        val safe = name.replace(Regex("[/\\\\\\u0000]"), "_").ifBlank { "shared_$index" }
        // One folder per file keeps the original name (Dart's XFile.name is
        // derived from the path) even when two shared files share a name.
        val target = File(File(dir, "$index").apply { mkdirs() }, safe)
        val input = contentResolver.openInputStream(uri) ?: return null
        input.use { src -> target.outputStream().use { dst -> src.copyTo(dst) } }
        return mapOf(
            "path" to target.absolutePath,
            "name" to safe,
            "size" to if (size >= 0) size else target.length(),
            "mimeType" to contentResolver.getType(uri),
        )
    }

    /** Removes copies from earlier sessions; they were only needed to upload. */
    private fun clearOldShares() {
        io.execute { File(cacheDir, "shared").deleteRecursively() }
    }

    @Suppress("DEPRECATION")
    private fun streamExtra(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

    @Suppress("DEPRECATION")
    private fun streamListExtra(intent: Intent): List<Uri> =
        if (Build.VERSION.SDK_INT >= 33) {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java) ?: emptyList()
        } else {
            intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM) ?: emptyList()
        }

    companion object {
        private const val CHANNEL = "burner/share"
        private const val FILES_CHANNEL = "burner/files"
    }
}
