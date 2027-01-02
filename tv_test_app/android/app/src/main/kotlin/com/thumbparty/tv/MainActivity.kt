package com.thumbparty.tv

import com.thumbparty.crash.CrashFilter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Asked for by party_host right before ("install") and right after ("arm") it starts the crash
        // library. A throw here reaches it as an error.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.thumbparty/crash_filter")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "install" -> {
                        CrashFilter.install()
                        result.success(null)
                    }
                    "arm" -> {
                        CrashFilter.arm()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
