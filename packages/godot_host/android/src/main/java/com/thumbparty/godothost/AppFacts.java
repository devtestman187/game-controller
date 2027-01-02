package com.thumbparty.godothost;

import android.app.UiModeManager;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.os.BatteryManager;
import android.os.Build;
import android.os.Bundle;
import android.os.PowerManager;
import android.util.DisplayMetrics;
import android.view.WindowManager;
import java.io.IOException;
import java.util.LinkedHashMap;
import java.util.Map;

/** What the app knows about this device, written for the game (AppFile). */
final class AppFacts {
    // The names the module's build script gives the store's values in the app's manifest.
    private static final String PROJECT = "com.thumbparty.store.project";
    private static final String KEY = "com.thumbparty.store.key";
    // The smallest width, in dp, from which a screen counts as a tablet's.
    private static final int TABLET_DP = 600;

    private AppFacts() {}

    /** Writes from_app.json into the game's user folder. A failure never stops the game. */
    static void write(Context context) {
        try {
            PackageManager packages = context.getPackageManager();
            Bundle meta = packages.getApplicationInfo(context.getPackageName(), PackageManager.GET_META_DATA).metaData;
            // The old phone app's id (Flutter's preferences), so that a phone has one id. A TV has none.
            String id = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
                    .getString("flutter.controllerId", null);
            AppFile.write(context.getFilesDir(), AppFile.text(
                    meta == null ? null : meta.getString(PROJECT),
                    meta == null ? null : meta.getString(KEY),
                    device(context),
                    app(packages.getPackageInfo(context.getPackageName(), 0)),
                    id,
                    battery(context),
                    CrashSender.address(context) != null));
        } catch (PackageManager.NameNotFoundException | IOException | RuntimeException failed) {
            // The game takes a missing file; nothing is said here, as the values must not reach a log.
        }
    }

    private static Map<String, Object> device(Context context) {
        UiModeManager modes = context.getSystemService(UiModeManager.class);
        boolean tv = modes.getCurrentModeType() == Configuration.UI_MODE_TYPE_TELEVISION;
        int smallest = context.getResources().getConfiguration().smallestScreenWidthDp;
        DisplayMetrics screen = new DisplayMetrics();
        context.getSystemService(WindowManager.class).getDefaultDisplay().getRealMetrics(screen);
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("kind", tv ? "tv" : smallest >= TABLET_DP ? "tablet" : "phone");
        out.put("model", Build.MODEL);
        out.put("os", "Android " + Build.VERSION.RELEASE);
        // The screen's own pixels, the long side first.
        out.put("screen", Math.max(screen.widthPixels, screen.heightPixels)
                + "x" + Math.min(screen.widthPixels, screen.heightPixels));
        return out;
    }

    private static Map<String, Object> app(PackageInfo info) {
        Map<String, Object> out = new LinkedHashMap<>();
        out.put("version", info.versionName);
        out.put("build", String.valueOf(info.getLongVersionCode()));
        return out;
    }

    private static Map<String, Object> battery(Context context) {
        Map<String, Object> out = new LinkedHashMap<>();
        Intent now = context.registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        if (now == null) return out;
        int level = now.getIntExtra(BatteryManager.EXTRA_LEVEL, -1);
        int scale = now.getIntExtra(BatteryManager.EXTRA_SCALE, -1);
        if (level >= 0 && scale > 0) out.put("level", Math.round(100f * level / scale));
        int status = now.getIntExtra(BatteryManager.EXTRA_STATUS, -1);
        out.put("charging", status == BatteryManager.BATTERY_STATUS_CHARGING
                || status == BatteryManager.BATTERY_STATUS_FULL);
        PowerManager power = context.getSystemService(PowerManager.class);
        out.put("low_power", power.isPowerSaveMode());
        out.put("heat", heat(power.getCurrentThermalStatus()));
        return out;
    }

    // The same words as the old phone app's MainActivity; null (left out) for a status it does not know.
    private static String heat(int status) {
        switch (status) {
            case PowerManager.THERMAL_STATUS_NONE:
                return "nominal";
            case PowerManager.THERMAL_STATUS_LIGHT:
                return "fair";
            case PowerManager.THERMAL_STATUS_MODERATE:
                return "serious";
            case PowerManager.THERMAL_STATUS_SEVERE:
            case PowerManager.THERMAL_STATUS_CRITICAL:
            case PowerManager.THERMAL_STATUS_EMERGENCY:
            case PowerManager.THERMAL_STATUS_SHUTDOWN:
                return "critical";
            default:
                return null;
        }
    }
}
