package com.thumbparty.godothost;

import android.content.Intent;
import android.os.Bundle;
import android.os.Process;
import android.util.Log;
import androidx.fragment.app.FragmentActivity;
import java.lang.invoke.MethodHandle;
import java.lang.invoke.MethodHandles;
import java.lang.invoke.MethodType;
import java.util.ArrayList;
import java.util.List;
import org.godotengine.godot.GodotActivity;

/**
 * The Godot host activity: one Godot activity in the ":godot" process that
 * stays alive while Flutter's MainActivity is brought to the front and back.
 * Every lifecycle call is logged to logcat tag KEEPALIVE. An intent with the
 * extra finish=true ends it.
 */
public class HostGodotActivity extends GodotActivity {
    private static final String PACK_ASSET = "godot-test.pck";
    private static final String TAG = "KEEPALIVE";
    private static int createCount = 0;
    /** True once onCreate chose to end at once; the engine was never started. */
    private boolean ending = false;

    private static void log(String what) {
        Log.i(TAG, "HostGodotActivity " + what + " " + System.currentTimeMillis());
    }

    @Override
    public List<String> getCommandLine() {
        List<String> args = new ArrayList<>(super.getCommandLine());
        args.add("--main-pack");
        args.add("res://" + PACK_ASSET);
        // The extra "args" is split on '|': the first part is the renderer,
        // the rest are user args for the scene. No --tour-quit: it stays alive.
        String raw = getIntent().getStringExtra("args");
        String[] parts = raw == null ? new String[] {"compatibility"} : raw.split("\\|");
        if ("mobile".equals(parts[0])) {
            args.add("--rendering-method");
            args.add("mobile");
        }
        args.add("--");
        for (int i = 1; i < parts.length; i++) {
            if (!parts[i].isEmpty()) args.add(parts[i]);
        }
        // The feed's port and token (Step 2): user args after "--", read in Godot with
        // OS.get_cmdline_user_args(). See docs/godot-feed.md.
        int port = getIntent().getIntExtra("port", 0);
        String token = getIntent().getStringExtra("token");
        if (port > 0) args.add("--feed-port=" + port);
        if (token != null && !token.isEmpty()) args.add("--feed-token=" + token);
        // Look switches from the host ("--lightsper=2" and so on), also user args; none when the extra is absent.
        String[] look = getIntent().getStringArrayExtra("look");
        if (look != null) {
            for (String a : look) {
                if (a != null && a.startsWith("--")) args.add(a);
            }
        }
        return args;
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        createCount++;
        log("onCreate count=" + createCount + " pid=" + Process.myPid());
        if (shouldEndAtOnce(savedInstanceState, getIntent())) {
            // Restored by Android after the ":godot" process died, or started
            // without anything to show: end now, so the Flutter activity beneath shows.
            // GodotActivity.onCreate is what starts the engine, so it is skipped:
            // FragmentActivity.onCreate (its parent) runs instead, to satisfy Android.
            log("onCreate ends at once saved=" + (savedInstanceState != null));
            ending = true;
            finish();
            callFragmentActivityOnCreate();
            return;
        }
        super.onCreate(savedInstanceState);
    }

    /**
     * True when this activity must not start Godot: Android recreated it from
     * saved state, or the launch intent is neither a feed launch (port and
     * token) nor a probe launch (the "args" extra the TV app sends).
     */
    static boolean shouldEndAtOnce(Bundle savedInstanceState, Intent intent) {
        if (savedInstanceState != null) return true;
        if (intent == null) return true;
        if (intent.getBooleanExtra("finish", false)) return true;
        if (intent.hasExtra("args")) return false;
        String token = intent.getStringExtra("token");
        return intent.getIntExtra("port", 0) <= 0 || token == null || token.isEmpty();
    }

    /** Runs FragmentActivity.onCreate, skipping GodotActivity (and so the engine). */
    private void callFragmentActivityOnCreate() {
        try {
            MethodHandle handle = MethodHandles.lookup().findSpecial(
                FragmentActivity.class, "onCreate",
                MethodType.methodType(void.class, Bundle.class), HostGodotActivity.class);
            handle.invoke(this, (Bundle) null);
        } catch (Throwable t) {
            // Not possible on this runtime: nothing was started yet, so the
            // normal parent call (which starts a Godot that is destroyed at once) is the fallback.
            log("skip-engine route failed " + t);
            super.onCreate(null);
        }
    }

    @Override
    public void onNewIntent(Intent intent) {
        log("onNewIntent finish=" + intent.getBooleanExtra("finish", false));
        if (ending) return;
        super.onNewIntent(intent);
        if (intent.getBooleanExtra("finish", false)) finish();
    }

    @Override
    public void onResume() {
        log("onResume");
        super.onResume();
    }

    @Override
    public void onPause() {
        log("onPause");
        super.onPause();
    }

    @Override
    public void onStop() {
        log("onStop");
        super.onStop();
    }

    @Override
    public void onDestroy() {
        log("onDestroy");
        super.onDestroy();
    }
}
