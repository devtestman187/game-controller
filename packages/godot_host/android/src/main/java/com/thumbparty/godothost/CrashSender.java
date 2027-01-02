package com.thumbparty.godothost;

import android.content.Context;
import android.content.pm.ApplicationInfo;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.os.Bundle;
import com.thumbparty.crash.CrashFilter;
import io.sentry.Sentry;
import io.sentry.android.core.SentryAndroid;
import io.sentry.protocol.User;
import java.io.File;

/** The new game's crash reports: Sentry's Android library, run and stopped by CrashWatch. */
final class CrashSender implements CrashWatch.Reporter {
    // The name the module's build script gives the address in the app's manifest (base64).
    private static final String ADDRESS = "com.thumbparty.crash.address";

    private final Context context;
    private final String address;
    private final File stored;
    // Also read on the library's own threads.
    private volatile boolean on;
    private boolean started;

    private CrashSender(Context context) {
        this.context = context;
        address = address(context);
        stored = new File(context.getCacheDir(), "new-game-reports");
    }

    /** The watch on the game's user folder. It starts nothing before its first look. */
    static CrashWatch watch(Context context) {
        CrashSender sender = new CrashSender(context.getApplicationContext());
        return new CrashWatch(context.getFilesDir(), sender.address != null, sender);
    }

    /** The build's crash address, or null when it was given none. */
    static String address(Context context) {
        try {
            Bundle meta = context.getPackageManager()
                    .getApplicationInfo(context.getPackageName(), PackageManager.GET_META_DATA).metaData;
            String held = meta == null ? null : AppFile.decoded(meta.getString(ADDRESS));
            return held == null || held.isEmpty() ? null : held;
        } catch (PackageManager.NameNotFoundException | RuntimeException failed) {
            return null;
        }
    }

    @Override
    public void start() {
        CrashFiles.noId(context.getFilesDir());
        String release = release();
        boolean debug = (context.getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) != 0;
        on = true;
        // Before the start, so that a start that fails half way is closed too.
        started = true;
        // The same filter the apps' own start gets: before the start, and armed right after it.
        CrashFilter.install();
        SentryAndroid.init(context, options -> {
            CrashClean.options(options, address, release, debug ? "debug" : "production", () -> on);
            options.setCacheDirPath(stored.getPath());
            options.setTransportGate(() -> on);
            options.setAttachScreenshot(false);
            options.setAttachViewHierarchy(false);
            options.setEnableUserInteractionBreadcrumbs(false);
            options.setEnableUserInteractionTracing(false);
            options.setEnableActivityLifecycleBreadcrumbs(false);
            options.setEnableAppLifecycleBreadcrumbs(false);
            options.setEnableSystemEventBreadcrumbs(false);
            options.setEnableAppComponentBreadcrumbs(false);
            options.setEnableAutoActivityLifecycleTracing(false);
            options.setEnableNdk(true);
            options.setAnrEnabled(true);
        });
        CrashFilter.arm();
        // Native crashes are written past beforeSend, with the scope's user.
        User everybody = new User();
        everybody.setId(CrashFiles.EVERYBODY);
        Sentry.setUser(everybody);
    }

    @Override
    public void stop() {
        on = false;
        delete(stored);
        if (started) {
            Sentry.close();
            started = false;
            delete(stored);
        }
    }

    @Override
    public void send(String text, String script, int line) {
        Sentry.captureEvent(CrashClean.gameError(text, script, line));
    }

    // The same form as the Dart reports: "1.2.3+45".
    private String release() {
        try {
            PackageInfo info = context.getPackageManager().getPackageInfo(context.getPackageName(), 0);
            return info.versionName + "+" + info.getLongVersionCode();
        } catch (PackageManager.NameNotFoundException unknown) {
            return "unknown";
        }
    }

    private static void delete(File file) {
        File[] inside = file.listFiles();
        if (inside != null) {
            for (File child : inside) delete(child);
        }
        file.delete();
    }
}
