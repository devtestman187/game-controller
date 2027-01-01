package com.thumbparty.godothost;

import android.os.Bundle;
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
        super.onCreate(savedInstanceState);
        // Players watch and wait without touching for longer than a screen timeout.
        getWindow().addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON);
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
