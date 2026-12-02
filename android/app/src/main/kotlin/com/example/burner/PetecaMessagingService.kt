package com.example.burner

import android.os.Handler
import android.os.Looper
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/**
 * Receives Nearby requests pushed by the `pushNearbyRequest` function. If
 * Dart is running, it takes over (it checks the request and shows its own
 * dialog or notification, and ignores one polling already brought). If the
 * app was closed, the request is shown natively; tapping it opens the app.
 */
class PetecaMessagingService : FirebaseMessagingService() {
    private val main = Handler(Looper.getMainLooper())

    override fun onNewToken(token: String) {
        main.post { EngineHolder.push?.sendToken(token) }
    }

    override fun onMessageReceived(message: RemoteMessage) {
        val data = message.data
        if (data["type"] != "nearby_request") return
        val id = data["handshakeId"] ?: return
        val context = applicationContext
        main.post {
            val push = EngineHolder.push
            if (push != null && push.dartReady) {
                push.deliver(id, "")
            } else {
                RequestNotification.show(context, data)
            }
        }
    }
}
