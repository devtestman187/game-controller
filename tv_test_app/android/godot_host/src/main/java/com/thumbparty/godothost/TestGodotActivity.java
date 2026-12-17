package com.thumbparty.godothost;

import android.content.res.AssetManager;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.util.ArrayList;
import java.util.List;
import org.godotengine.godot.GodotActivity;

/** Runs the Godot test pack (assets/godot-test.pck) in this app's ":godot" process. */
public class TestGodotActivity extends GodotActivity {
    private static final String PACK_ASSET = "godot-test.pck";

    @Override
    public List<String> getCommandLine() {
        // How Godot takes its main pack: the library's Godot class handles the
        // "--main-pack" argument (found as a string constant in
        // org/godotengine/godot/Godot.class of the 4.8.0.stable AAR), and
        // GodotActivity builds its argument list in getCommandLine(), which a
        // host may override. A pack inside the APK is not a plain file, so it is
        // copied to the app's files folder and that path is given.
        List<String> args = new ArrayList<>(super.getCommandLine());
        File pack = copyPackToFiles();
        args.add("--main-pack");
        args.add(pack.getAbsolutePath());
        // Compatibility is Godot's default; Mobile only when asked for.
        if ("mobile".equals(getIntent().getStringExtra("renderer"))) {
            args.add("--rendering-method");
            args.add("mobile");
        }
        // User args: the test scene quits itself after its tour.
        args.add("--");
        args.add("--tour-quit");
        return args;
    }

    private File copyPackToFiles() {
        File target = new File(getFilesDir(), PACK_ASSET);
        AssetManager assets = getAssets();
        // Copied on every start, so a rebuilt pack never leaves a stale copy.
        try (InputStream in = assets.open(PACK_ASSET);
                OutputStream out = new FileOutputStream(target)) {
            byte[] buffer = new byte[1 << 16];
            int n;
            while ((n = in.read(buffer)) > 0) {
                out.write(buffer, 0, n);
            }
        } catch (IOException e) {
            throw new IllegalStateException("Could not copy the Godot test pack", e);
        }
        return target;
    }
}
