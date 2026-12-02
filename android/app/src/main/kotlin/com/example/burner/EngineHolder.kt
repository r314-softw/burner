package com.example.burner

import android.content.Context
import io.flutter.embedding.engine.FlutterEngine

/**
 * Keeps one Flutter engine for the whole process instead of one per activity.
 *
 * While Peteca is "visible nearby" a foreground service keeps the process
 * alive; with a shared engine the Dart side (Bluetooth beacon, polling for
 * requests, downloads, notifications) keeps running after the screen is
 * closed or the app is swiped away, and the activity simply re-attaches to it.
 */
object EngineHolder {
    private var engine: FlutterEngine? = null

    /** Plugins are registered once, when the engine is created. */
    var pluginsRegistered = false

    /** True once Dart asked for the share that launched the app. */
    var initialShareTaken = false

    /** Notifications and their buttons, owned by the engine (not an activity). */
    var notifications: AppNotifications? = null

    /** Firebase Cloud Messaging for Dart (pushed Nearby requests). */
    var push: PushChannel? = null

    fun get(context: Context): FlutterEngine {
        engine?.let { return it }
        val created = FlutterEngine(context.applicationContext)
        engine = created
        notifications = AppNotifications(context.applicationContext, created.dartExecutor.binaryMessenger)
        BackgroundChannel.register(context.applicationContext, created.dartExecutor.binaryMessenger)
        FilesChannel(context.applicationContext, created.dartExecutor.binaryMessenger)
        push = PushChannel(context.applicationContext, created.dartExecutor.binaryMessenger)
        RecaptchaChannel(context.applicationContext, created.dartExecutor.binaryMessenger)
        return created
    }
}
