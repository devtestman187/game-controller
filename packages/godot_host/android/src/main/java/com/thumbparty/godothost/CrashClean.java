package com.thumbparty.godothost;

import com.thumbparty.crash.CrashFilter;
import io.sentry.SentryEvent;
import io.sentry.SentryOptions;
import io.sentry.protocol.Device;
import io.sentry.protocol.SentryException;
import io.sentry.protocol.SentryStackFrame;
import io.sentry.protocol.SentryStackTrace;
import java.util.Collections;
import java.util.function.BooleanSupplier;

/** What a report may hold: nothing that names a person, a device or an installation. */
public final class CrashClean {
    private CrashClean() {}

    /** The library's settings that are not Android's own. {@code on} says whether the yes still holds. */
    public static void options(SentryOptions options, String address, String release, String environment,
            BooleanSupplier on) {
        options.setDsn(address);
        options.setRelease(release);
        options.setEnvironment(environment);
        options.setSendDefaultPii(false);
        options.setTracesSampleRate(null);
        options.setProfilesSampleRate(null);
        options.setEnableAutoSessionTracking(false);
        options.setSendClientReports(false);
        options.setAttachServerName(false);
        options.setMaxBreadcrumbs(0);
        options.setDistinctId(CrashFiles.EVERYBODY);
        // Nothing waiting is pushed out when a no closes the library.
        options.setShutdownTimeoutMillis(0);
        options.setBeforeBreadcrumb((breadcrumb, hint) -> null);
        options.setBeforeSend((event, hint) -> on.getAsBoolean() ? clean(event) : null);
    }

    private static SentryEvent clean(SentryEvent event) {
        event.setUser(null);
        event.setBreadcrumbs(null);
        CrashFilter.keepListed(event);
        Device device = event.getContexts().getDevice();
        if (device != null) device.setId(null);
        return event;
    }

    /** One of the game's script errors, named as the iPhone's app names it. */
    public static SentryEvent gameError(String text, String script, int line) {
        SentryStackFrame frame = new SentryStackFrame();
        frame.setFilename(script);
        frame.setLineno(line);
        frame.setInApp(true);
        SentryException error = new SentryException();
        error.setType("NewGameError");
        error.setValue(text + " (" + script + ":" + line + ")");
        error.setStacktrace(new SentryStackTrace(Collections.singletonList(frame)));
        SentryEvent event = new SentryEvent();
        event.setExceptions(Collections.singletonList(error));
        event.setTag("where", "new game");
        return event;
    }
}
