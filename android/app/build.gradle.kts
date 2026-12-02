import groovy.json.JsonSlurper

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase values for push (FCM), read from the same file the Dart build
// uses. Without them the app builds and runs, just without push.
@Suppress("UNCHECKED_CAST")
val firebaseEnv: Map<String, Any?> = rootProject.file("../config/firebase.env.json").let {
    if (it.exists()) JsonSlurper().parse(it) as Map<String, Any?> else emptyMap()
}

android {
    namespace = "com.example.burner"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.burner"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Read by FirebaseInitProvider (what google-services.json would do).
        mapOf(
            "google_app_id" to "FIREBASE_ANDROID_APP_ID",
            "google_api_key" to "FIREBASE_ANDROID_API_KEY",
            "gcm_defaultSenderId" to "FIREBASE_MESSAGING_SENDER_ID",
            "project_id" to "FIREBASE_PROJECT_ID",
            "google_storage_bucket" to "FIREBASE_STORAGE_BUCKET",
        ).forEach { (res, key) ->
            val value = firebaseEnv[key]?.toString()
            if (!value.isNullOrBlank()) resValue("string", res, value)
        }
    }

    buildFeatures {
        resValues = true
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    // Pushed Nearby requests (see PushChannel.kt and functions/index.js).
    implementation("com.google.firebase:firebase-messaging:26.0.2")
    // Firebase Auth bot protection tokens (see RecaptchaChannel.kt).
    implementation("com.google.android.recaptcha:recaptcha:18.9.4")
}
