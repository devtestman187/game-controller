package com.thumbparty.godothost;

import java.util.ArrayList;
import java.util.List;
import org.godotengine.godot.GodotActivity;

/** Runs the Godot test pack (assets/godot-test.pck) in this app's ":godot" process. */
public class TestGodotActivity extends GodotActivity {
    private static final String PACK_ASSET = "godot-test.pck";

    @Override
    public List<String> getCommandLine() {
        // Source: Godot 4.8 main.cpp (ACCESS_RESOURCES check) and os_android.cpp
        // (res:// maps to the APK assets). The release templates accept a
        // --main-pack only inside res://, so the pack stays in the APK, stored
        // uncompressed (build.gradle.kts noCompress), and is named by res://.
        // A filesDir path is refused ("compiled without support for path overrides").
        List<String> args = new ArrayList<>(super.getCommandLine());
        args.add("--main-pack");
        args.add("res://" + PACK_ASSET);
        // Compatibility is Godot's default; Mobile only when asked for.
        if ("mobile".equals(getIntent().getStringExtra("renderer"))) {
            args.add("--rendering-method");
            args.add("mobile");
        }
        args.add("--");
        if (getPackageName().endsWith(".step0")) {
            // The step 0 speed test apk: no flags opens the start page; the launch may name some, space-separated.
            String extra = getIntent().getStringExtra("step0_args");
            if (extra != null) {
                for (String flag : extra.trim().split("\\s+")) {
                    if (flag.startsWith("--") && flag.length() > 2) args.add(flag);
                }
            }
            return args;
        }
        // User args: the test scene quits itself after its tour.
        args.add("--tour-quit");
        return args;
    }
}
