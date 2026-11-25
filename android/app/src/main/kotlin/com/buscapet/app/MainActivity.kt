package com.buscapet.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "buscapet/legacy")
            .setMethodCallHandler { call, result ->
                if (call.method != "readLegacyData") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val legacy = getSharedPreferences("buscapet_data", MODE_PRIVATE)
                result.success(mapOf(
                    "users" to legacy.getString("users", null),
                    "pets" to legacy.getString("pets", null),
                    "posts" to legacy.getString("posts", null),
                    "session" to legacy.getString("session", "")
                ))
            }
    }
}
