package com.example.burner

import android.app.Application
import android.content.Context
import com.google.android.recaptcha.Recaptcha
import com.google.android.recaptcha.RecaptchaAction
import com.google.android.recaptcha.RecaptchaTasksClient
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * reCAPTCHA Enterprise tokens for Firebase Auth bot protection
 * (`burner/recaptcha`, see lib/auth/captcha_solver_io.dart). The site key is
 * the Android key Firebase created; Firebase verifies the token itself.
 */
class RecaptchaChannel(context: Context, messenger: BinaryMessenger) {
    private val app = context.applicationContext as Application
    private val clients = HashMap<String, RecaptchaTasksClient>()

    init {
        MethodChannel(messenger, "burner/recaptcha").setMethodCallHandler { call, result ->
            if (call.method != "execute") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val siteKey = call.argument<String>("siteKey").orEmpty()
            val action = call.argument<String>("action").orEmpty()
            if (siteKey.isEmpty() || action.isEmpty()) {
                result.error("BAD_ARGS", "siteKey and action are required", null)
                return@setMethodCallHandler
            }
            val run = { client: RecaptchaTasksClient ->
                client.executeTask(RecaptchaAction.custom(action))
                    .addOnSuccessListener { result.success(it) }
                    .addOnFailureListener { result.error("RECAPTCHA_FAILED", it.message, null) }
                Unit
            }
            val cached = clients[siteKey]
            if (cached != null) {
                run(cached)
            } else {
                Recaptcha.fetchTaskClient(app, siteKey)
                    .addOnSuccessListener { client ->
                        clients[siteKey] = client
                        run(client)
                    }
                    .addOnFailureListener { result.error("RECAPTCHA_FAILED", it.message, null) }
            }
        }
    }
}
