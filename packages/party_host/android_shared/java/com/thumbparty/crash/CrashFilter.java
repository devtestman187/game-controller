package com.thumbparty.crash;

import io.sentry.Breadcrumb;
import io.sentry.EventProcessor;
import io.sentry.Hint;
import io.sentry.ScopesAdapter;
import io.sentry.Sentry;
import io.sentry.SentryEvent;
import io.sentry.SentryOptions;
import io.sentry.protocol.App;
import io.sentry.protocol.Contexts;
import io.sentry.protocol.DebugImage;
import io.sentry.protocol.DebugMeta;
import io.sentry.protocol.Device;
import io.sentry.protocol.Message;
import io.sentry.protocol.OperatingSystem;
import io.sentry.protocol.SentryException;
import io.sentry.protocol.SentryStackFrame;
import io.sentry.protocol.SentryStackTrace;
import io.sentry.protocol.SentryThread;
import io.sentry.protocol.User;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.HashMap;
import java.util.HashSet;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/**
 * Keeps only the listed details on the reports the Android library makes (Java and native crashes).
 * The Dart side has the same lists in scrub.dart. No Flutter here, so any app can use it.
 *
 * The library fills the device block after the global scope's event processors have run, so the
 * processor does not filter: it wraps beforeSend, which the library reads later for the same event.
 */
public final class CrashFilter {
    private static final Set<String> TAGS = set("event.origin", "event.environment", "where");
    private static final Set<String> OS_KEYS =
            set("name", "version", "build", "kernel_version", "rooted", "raw_description");
    private static final Set<String> CRUMB_DATA = set("state", "action", "level", "charging");

    private static final EventProcessor WRAPPER = new EventProcessor() {
        @Override
        public SentryEvent process(SentryEvent event, Hint hint) {
            try {
                wrap(ScopesAdapter.getInstance().getOptions());
                return event;
            } catch (Throwable t) {
                return null;
            }
        }
    };

    private CrashFilter() {}

    /** Takes out of the report everything the lists do not name, for a sender with its own beforeSend. */
    public static void keepListed(SentryEvent event) {
        filter(event);
    }

    /** Call before every start of the library: closing it empties the global scope. */
    public static void install() {
        Sentry.getGlobalScope().addEventProcessor(WRAPPER);
    }

    /**
     * Call right after every start. ANR and exit reports skip the global scope's processors, so one of
     * them could otherwise leave before anything had put the wrapper in.
     */
    public static void arm() {
        if (!Sentry.isEnabled()) throw new IllegalStateException("The library is not running.");
        wrap(ScopesAdapter.getInstance().getOptions());
    }

    private static synchronized void wrap(SentryOptions options) {
        SentryOptions.BeforeSendCallback own = options.getBeforeSend();
        if (!(own instanceof Filtered)) options.setBeforeSend(new Filtered(own));
    }

    static final class Filtered implements SentryOptions.BeforeSendCallback {
        final SentryOptions.BeforeSendCallback own;

        Filtered(SentryOptions.BeforeSendCallback own) {
            this.own = own;
        }

        @Override
        public SentryEvent execute(SentryEvent event, Hint hint) {
            try {
                SentryEvent result = own == null ? event : own.execute(event, hint);
                if (result != null) filter(result);
                return result;
            } catch (Throwable t) {
                return null;
            }
        }
    }

    /**
     * A path under /data/, or /mnt/expand/&lt;volume&gt;/ on adopted storage, where an app is installed and
     * keeps its files. Part of it is random for each installation or card, so it would link one
     * installation's reports. System libraries are elsewhere.
     */
    private static final Pattern INSTALL_PATH = Pattern.compile("(?<![\\w.\\-~@])"
            + "(?:/data/|/mnt/expand/[^/\\s\"'()\\[\\]<>,:;]+/(?:app|user|user_de)/)"
            + "[^\\s\"'()\\[\\]<>,:;]*");

    /** Cuts every such path down to the file's own name. Symbols are found by the ids, not the path. */
    private static String plain(String text) {
        if (text == null) return null;
        Matcher match = INSTALL_PATH.matcher(text);
        StringBuffer out = new StringBuffer();
        while (match.find()) match.appendReplacement(out, Matcher.quoteReplacement(fileOnly(match.group())));
        match.appendTail(out);
        return out.toString();
    }

    private static String fileOnly(String found) {
        int end = found.length();
        while (end > 0 && (found.charAt(end - 1) == '.' || found.charAt(end - 1) == '/')) end--;
        String path = found.substring(0, end);
        String name = path.substring(path.lastIndexOf('/') + 1);
        // Compiled code is named after the whole path, with @ for /.
        if (name.startsWith("data@")) name = name.substring(name.lastIndexOf('@') + 1);
        // The folders themselves: random, or the app id followed by a random end.
        if (name.startsWith("~~")) {
            name = "";
        } else if (name.endsWith("==") && name.indexOf('-') >= 0) {
            name = name.substring(0, name.indexOf('-'));
        }
        return name + found.substring(end);
    }

    private static void plainPaths(SentryStackTrace trace) {
        if (trace == null || trace.getFrames() == null) return;
        for (SentryStackFrame frame : trace.getFrames()) {
            frame.setPackage(plain(frame.getPackage()));
            frame.setAbsPath(plain(frame.getAbsPath()));
            frame.setFilename(plain(frame.getFilename()));
        }
    }

    private static void plainPaths(SentryEvent event) {
        if (event.getExceptions() != null) {
            for (SentryException exception : event.getExceptions()) {
                exception.setValue(plain(exception.getValue()));
                plainPaths(exception.getStacktrace());
            }
        }
        if (event.getThreads() != null) {
            for (SentryThread thread : event.getThreads()) plainPaths(thread.getStacktrace());
        }
        Message message = event.getMessage();
        if (message != null) {
            message.setMessage(plain(message.getMessage()));
            message.setFormatted(plain(message.getFormatted()));
        }
        DebugMeta meta = event.getDebugMeta();
        if (meta != null && meta.getImages() != null) {
            for (DebugImage image : meta.getImages()) {
                image.setCodeFile(plain(image.getCodeFile()));
                image.setDebugFile(plain(image.getDebugFile()));
            }
        }
    }

    private static void filter(SentryEvent event) {
        plainPaths(event);
        // No person and no machine: the user is the id that is the same everywhere, nothing else.
        if (event.getUser() != null) {
            User everybody = new User();
            everybody.setId("player");
            event.setUser(everybody);
        }
        event.setServerName(null);
        event.setExtras(null);
        filterContexts(event.getContexts());
        Map<String, String> tags = event.getTags();
        if (tags != null) {
            Map<String, String> kept = new HashMap<>(tags);
            kept.keySet().retainAll(TAGS);
            event.setTags(kept);
        }
        List<Breadcrumb> crumbs = event.getBreadcrumbs();
        if (crumbs != null) {
            List<Breadcrumb> kept = new ArrayList<>();
            for (Breadcrumb crumb : crumbs) {
                if (isKept(crumb)) kept.add(copy(crumb));
            }
            event.setBreadcrumbs(kept);
        }
    }

    private static void filterContexts(Contexts contexts) {
        for (String key : Collections.list(contexts.keys())) {
            Object value = contexts.get(key);
            if (key.equals("device") && value instanceof Device) {
                contexts.setDevice(copy((Device) value));
            } else if (key.equals("app") && value instanceof App) {
                contexts.setApp(copy((App) value));
            } else if ((key.equals("os") || key.equals("os_linux")) && value instanceof OperatingSystem) {
                contexts.put(key, copy((OperatingSystem) value));
            } else if ((key.equals("os") || key.equals("os_linux")) && value instanceof Map) {
                Map<Object, Object> kept = new LinkedHashMap<>();
                for (Map.Entry<?, ?> entry : ((Map<?, ?>) value).entrySet()) {
                    if (OS_KEYS.contains(String.valueOf(entry.getKey()))) kept.put(entry.getKey(), entry.getValue());
                }
                contexts.put(key, kept);
            } else if (!key.equals("trace")) {
                contexts.remove(key);
            }
        }
    }

    private static Device copy(Device from) {
        Device to = new Device();
        to.setManufacturer(from.getManufacturer());
        to.setBrand(from.getBrand());
        to.setFamily(from.getFamily());
        to.setModel(from.getModel());
        to.setModelId(from.getModelId());
        to.setArchs(from.getArchs());
        to.setChipset(from.getChipset());
        to.setCpuDescription(from.getCpuDescription());
        to.setProcessorCount(from.getProcessorCount());
        to.setProcessorFrequency(from.getProcessorFrequency());
        to.setSimulator(from.isSimulator());
        to.setMemorySize(from.getMemorySize());
        to.setFreeMemory(from.getFreeMemory());
        to.setUsableMemory(from.getUsableMemory());
        to.setLowMemory(from.isLowMemory());
        to.setStorageSize(from.getStorageSize());
        to.setFreeStorage(from.getFreeStorage());
        to.setExternalStorageSize(from.getExternalStorageSize());
        to.setExternalFreeStorage(from.getExternalFreeStorage());
        to.setBatteryLevel(from.getBatteryLevel());
        to.setCharging(from.isCharging());
        to.setScreenWidthPixels(from.getScreenWidthPixels());
        to.setScreenHeightPixels(from.getScreenHeightPixels());
        to.setScreenDensity(from.getScreenDensity());
        to.setScreenDpi(from.getScreenDpi());
        to.setOrientation(from.getOrientation());
        to.setConnectionType(from.getConnectionType());
        to.setOnline(from.isOnline());
        if (from.getId() != null) to.setId("player");
        return to;
    }

    private static App copy(App from) {
        App to = new App();
        to.setAppIdentifier(from.getAppIdentifier());
        to.setAppName(from.getAppName());
        to.setAppVersion(from.getAppVersion());
        to.setAppBuild(from.getAppBuild());
        to.setAppStartTime(from.getAppStartTime());
        to.setInForeground(from.getInForeground());
        return to;
    }

    private static OperatingSystem copy(OperatingSystem from) {
        OperatingSystem to = new OperatingSystem();
        to.setName(from.getName());
        to.setVersion(from.getVersion());
        to.setBuild(from.getBuild());
        to.setKernelVersion(from.getKernelVersion());
        to.setRooted(from.isRooted());
        to.setRawDescription(from.getRawDescription());
        return to;
    }

    /** App in front or back, low memory, battery level. Nothing about the network or the dock. */
    private static boolean isKept(Breadcrumb crumb) {
        if ("app.lifecycle".equals(crumb.getCategory())) return true;
        Object action = crumb.getData("action");
        return "device.event".equals(crumb.getCategory())
                && ("LOW_MEMORY".equals(action) || "BATTERY_CHANGED".equals(action));
    }

    private static Breadcrumb copy(Breadcrumb from) {
        Breadcrumb to = new Breadcrumb(from.getTimestamp());
        to.setType(from.getType());
        to.setCategory(from.getCategory());
        to.setMessage(from.getMessage());
        to.setLevel(from.getLevel());
        for (Map.Entry<String, Object> entry : from.getData().entrySet()) {
            if (CRUMB_DATA.contains(entry.getKey())) to.setData(entry.getKey(), entry.getValue());
        }
        return to;
    }

    private static Set<String> set(String... values) {
        return new HashSet<>(Arrays.asList(values));
    }
}
