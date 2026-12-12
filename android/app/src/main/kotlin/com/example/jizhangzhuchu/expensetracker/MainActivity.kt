package com.example.jizhangzhuchu

import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterActivity
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app/build_info")
            .setMethodCallHandler { call, result ->
                if (call.method == "gitCommitHash") {
                    result.success(BuildConfig.GIT_COMMIT_HASH)
                } else {
                    result.notImplemented()
                }
            }
    }
}
