package com.thumbparty.tv

import android.content.Intent
import android.os.SystemClock
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var godotChannel: MethodChannel? = null
    private var godotStartedAt = 0L

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, GODOT_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            if (call.method == "launch") launchGodot(call.arguments as? String, result) else result.notImplemented()
        }
        godotChannel = channel
    }

    // The Godot test activity exists only in a build made with godotTest=true,
    // so it is looked up by name: a normal build answers "not available".
    private fun launchGodot(renderer: String?, result: MethodChannel.Result) {
        val activity = try {
            Class.forName(GODOT_ACTIVITY)
        } catch (e: ClassNotFoundException) {
            result.success("not available")
            return
        }
        val intent = Intent(this, activity).putExtra("renderer", renderer ?: "compatibility")
        godotStartedAt = SystemClock.elapsedRealtime()
        @Suppress("DEPRECATION")
        startActivityForResult(intent, GODOT_REQUEST)
        result.success("started")
    }

    // RESULT_OK, RESULT_CANCELED or the Godot process dying all arrive here:
    // each is a normal return to Flutter.
    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == GODOT_REQUEST) {
            godotChannel?.invokeMethod("returned", SystemClock.elapsedRealtime() - godotStartedAt)
        }
    }

    private companion object {
        const val GODOT_CHANNEL = "thumbparty/godot_test"
        const val GODOT_ACTIVITY = "com.thumbparty.godothost.TestGodotActivity"
        const val GODOT_REQUEST = 4217
    }
}
