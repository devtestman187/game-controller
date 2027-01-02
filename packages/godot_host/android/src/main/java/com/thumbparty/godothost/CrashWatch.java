package com.thumbparty.godothost;

import java.io.File;

/** When the crash library runs: only with an address in the build and a yes in the game's answers. */
public final class CrashWatch {
    /** What is turned on and off. */
    public interface Reporter {
        void start();

        /** Also deletes what was stored and not sent; safe when never started. */
        void stop();

        void send(String text, String script, int line);
    }

    private final File folder;
    private final boolean hasAddress;
    private final Reporter reporter;
    // Null until the first look, so that a no at the start deletes what an earlier run stored.
    private Boolean on;
    // The library could not start: it stays off until the app runs again.
    private boolean broken;

    public CrashWatch(File folder, boolean hasAddress, Reporter reporter) {
        this.folder = folder;
        this.hasAddress = hasAddress;
        this.reporter = reporter;
    }

    /** Follows the answers and hands the game's errors on. Never throws. */
    public void look() {
        try {
            boolean yes = hasAddress && !broken && CrashFiles.saidYes(folder);
            if (on == null || on != yes) {
                if (yes) yes = started();
                else reporter.stop();
                on = yes;
            }
            for (CrashFiles.GameError error : CrashFiles.takeErrors(folder)) {
                if (yes) reporter.send(error.text, error.script, error.line);
            }
        } catch (RuntimeException failed) {
            // A reporter that cannot stop never stops the game; the next look tries again.
        }
    }

    // Anything can go wrong in a library's start, a missing class too. Half started is closed again, so that no report
    // leaves without its filter.
    private boolean started() {
        try {
            reporter.start();
            return true;
        } catch (Throwable failed) {
            broken = true;
            reporter.stop();
            return false;
        }
    }
}
