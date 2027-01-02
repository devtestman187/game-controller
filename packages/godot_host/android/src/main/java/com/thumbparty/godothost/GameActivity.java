package com.thumbparty.godothost;

import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.WindowManager;
import java.util.ArrayList;
import java.util.List;
import org.godotengine.godot.Godot;
import org.godotengine.godot.GodotActivity;

/**
 * The new game: runs assets/game.pck in the app's own process, without a Flutter engine. The module's manifest keeps
 * this one activity alive across home, calls, screen off and a turn to the other side.
 *
 * Back reaches the game's own Back (GodotActivity passes it on), so nothing of it is handled here.
 */
public class GameActivity extends GodotActivity {
    private static final String PACK_ASSET = "game.pck";
    private static final long REWRITE_MS = 60_000;

    // How often the game's answers and errors are looked at while in front, as on the iPhone.
    private static final long LOOK_MS = 2_000;

    private CrashWatch crashes;
    private final Handler minute = new Handler(Looper.getMainLooper());
    private final Runnable look = new Runnable() {
        @Override
        public void run() {
            crashes.look();
            minute.postDelayed(this, LOOK_MS);
        }
    };
    private final Runnable rewrite = new Runnable() {
        @Override
        public void run() {
            AppFacts.write(GameActivity.this);
            minute.postDelayed(this, REWRITE_MS);
        }
    };

    @Override
    public List<String> getCommandLine() {
        // The pack is named by res:// for the reason given in TestGodotActivity.
        List<String> args = new ArrayList<>(super.getCommandLine());
        args.add("--main-pack");
        args.add("res://" + PACK_ASSET);
        // Only sets Godot's immersive flag; the bars are hidden in onWindowFocusChanged, as in HostGodotActivity.
        args.add("--fullscreen");
        return args;
    }

    @Override
    public void onCreate(Bundle savedInstanceState) {
        // Before the engine starts: the game reads the file as soon as it runs.
        AppFacts.write(this);
        // So that a crash while the engine starts is reported, with a yes from before.
        crashes = CrashSender.watch(this);
        crashes.look();
        super.onCreate(savedInstanceState);
        // Players watch and wait without touching for longer than a screen timeout.
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
    }

    // While in front the file is written again once a minute, for its battery and heat.
    @Override
    protected void onResume() {
        super.onResume();
        minute.postDelayed(rewrite, REWRITE_MS);
        minute.post(look);
    }

    @Override
    protected void onPause() {
        minute.removeCallbacks(rewrite);
        minute.removeCallbacks(look);
        // An answer given just before leaving holds at once.
        crashes.look();
        super.onPause();
    }

    @Override
    public void onWindowFocusChanged(boolean hasFocus) {
        super.onWindowFocusChanged(hasFocus);
        if (hasFocus) {
            Godot godot = getGodot();
            if (godot != null) godot.enableImmersiveMode(true, true);
        }
    }
}
