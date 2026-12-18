package com.thumbparty.godothost

import android.app.Activity
import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The host channel handler ("thumbparty/godot_host"), shared by the apps that can show the Godot map home.
 *
 * This file is NOT part of the godot_host module and NOT in any normal build: an app's Gradle adds this folder to
 * its own source set only in a godotTest build, and its Activity calls [install] by reflection. In a normal build the
 * class does not exist, no handler is registered, and the Dart side reads the missing handler as "not available".
 *
 * The feed's port and token travel as intent extras; the launch is a plain startActivity. "look" is the optional
 * list of Godot look switches (docs/godot-feed.md); absent: none are added. Never moveTaskToBack.
 */
object GodotHostWiring {
    private const val HOST_CHANNEL = "thumbparty/godot_host"
    private const val HOST_ACTIVITY = "com.thumbparty.godothost.HostGodotActivity"

    /** Called reflectively as `install(activity, messenger)` by the app's Activity. */
    @JvmStatic
    fun install(activity: Activity, messenger: BinaryMessenger) {
        MethodChannel(messenger, HOST_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "launch" -> launch(
                    activity,
                    call.argument<Int>("port"),
                    call.argument<String>("token"),
                    call.argument<List<String>>("look"),
                    result,
                )
                "front" -> swap(activity, result) { Intent(activity, it).addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT) }
                "finish" -> if (godotProcessAlive(activity)) {
                    swap(activity, result) {
                        Intent(activity, it).putExtra("finish", true).addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
                    }
                } else {
                    // A finish intent would start a new ":godot" process just to end it, and cover Flutter for a moment.
                    Log.i("KEEPALIVE", "finish skipped: no :godot process")
                    result.success("ok")
                }
                "back" -> {
                    activity.startActivity(
                        Intent(activity, activity.javaClass).addFlags(Intent.FLAG_ACTIVITY_REORDER_TO_FRONT),
                    )
                    result.success("ok")
                }
                else -> result.notImplemented()
            }
        }
    }

    /** True when this app's ":godot" process is running. */
    private fun godotProcessAlive(activity: Activity): Boolean {
        val manager = activity.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        val processes = manager.runningAppProcesses ?: return false
        return processes.any { it.processName == activity.packageName + ":godot" }
    }

    private fun launch(activity: Activity, port: Int?, token: String?, look: List<String>?, result: MethodChannel.Result) {
        if (port == null || token == null) {
            result.error("bad_args", "launch needs port and token", null)
            return
        }
        swap(activity, result) {
            val intent = Intent(activity, it).putExtra("port", port).putExtra("token", token)
            if (!look.isNullOrEmpty()) intent.putExtra("look", look.toTypedArray())
            intent
        }
    }

    private fun swap(activity: Activity, result: MethodChannel.Result, intent: (Class<*>) -> Intent) {
        val host = try {
            Class.forName(HOST_ACTIVITY)
        } catch (e: ClassNotFoundException) {
            result.success("not available")
            return
        }
        activity.startActivity(intent(host))
        result.success("ok")
    }
}
