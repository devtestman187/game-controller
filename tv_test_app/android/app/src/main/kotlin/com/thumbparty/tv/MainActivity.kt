package com.thumbparty.tv

import android.app.Activity
import android.content.Intent
import android.os.SystemClock
import android.util.Log
import com.thumbparty.crash.CrashFilter
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var godotChannel: MethodChannel? = null
    private var godotStartedAt = 0L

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
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, GODOT_CHANNEL)
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "launch" -> launchGodot(call.arguments as? String, result)
                "keepLaunch" -> swap("keepLaunch", result) {
                    Intent(this, it).putExtra("args", call.arguments as? String ?: "compatibility")
                }
                "front" -> swap("front", result) { Intent(this, it).addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT) }
                "finishGodot" -> swap("finishGodot", result) {
                    Intent(this, it).putExtra("finish", true).addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                }
                "back" -> {
                    keepLog("back call")
                    startActivity(Intent(this, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT))
                    result.success("ok")
                }
                else -> result.notImplemented()
            }
        }
        godotChannel = channel
        // Godot TV host wiring (packages/godot_host/android/wiring): present only in a godotTest build; a normal
        // build has no such class, registers no handler, and Dart reads that as "not available".
        try {
            Class.forName(HOST_WIRING).getMethod("install", Activity::class.java, BinaryMessenger::class.java)
                .invoke(null, this, flutterEngine.dartExecutor.binaryMessenger)
        } catch (e: ClassNotFoundException) {
            // Normal build.
        }
    }

    // Step 0 keep-alive probe. The host activity exists only in a godotTest
    // build; a normal build answers "not available". Never moveTaskToBack.
    private fun swap(name: String, result: MethodChannel.Result, intent: (Class<*>) -> Intent) {
        val activity = try {
            Class.forName(HOST_ACTIVITY)
        } catch (e: ClassNotFoundException) {
            result.success("not available")
            return
        }
        keepLog("$name call")
        startActivity(intent(activity))
        result.success("ok")
    }

    private fun keepLog(what: String) {
        Log.i("KEEPALIVE", "MainActivity $what ${System.currentTimeMillis()}")
    }

    override fun onResume() {
        keepLog("onResume")
        super.onResume()
    }

    override fun onPause() {
        keepLog("onPause")
        super.onPause()
    }

    override fun onStop() {
        keepLog("onStop")
        super.onStop()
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
        const val HOST_WIRING = "com.thumbparty.godothost.GodotHostWiring"
        const val GODOT_ACTIVITY = "com.thumbparty.godothost.TestGodotActivity"
        const val HOST_ACTIVITY = "com.thumbparty.godothost.HostGodotActivity"
        const val GODOT_REQUEST = 4217
    }
}
