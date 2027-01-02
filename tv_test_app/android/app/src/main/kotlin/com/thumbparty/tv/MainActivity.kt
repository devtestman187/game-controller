package com.thumbparty.tv

import com.thumbparty.crash.CrashFilter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Asked for by party_host right before it starts the crash library.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.thumbparty/crash_filter")
            .setMethodCallHandler { call, result ->
                if (call.method == "install") {
                    CrashFilter.install()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
