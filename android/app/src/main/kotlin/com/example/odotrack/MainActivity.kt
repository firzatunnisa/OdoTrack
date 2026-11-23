package com.example.odotrack

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.odotrack/launcher"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "launchUrl") {
                val urlString = call.argument<String>("url")
                if (urlString.isNullOrEmpty()) {
                    result.error("INVALID_URL", "URL string cannot be empty", null)
                    return@setMethodCallHandler
                }

                try {
                    val uri = Uri.parse(urlString)
                    val action = if (urlString.startsWith("tel:")) {
                        Intent.ACTION_DIAL
                    } else {
                        Intent.ACTION_VIEW
                    }
                    val intent = Intent(action, uri).apply {
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    startActivity(intent)
                    result.success(true)
                } catch (e: Exception) {
                    result.error("ACTIVITY_NOT_FOUND", "Could not launch URL: ${e.message}", null)
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
