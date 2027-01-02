package com.thumbparty.crash;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;

import io.sentry.Breadcrumb;
import io.sentry.EventProcessor;
import io.sentry.Hint;
import io.sentry.Sentry;
import io.sentry.SentryEnvelope;
import io.sentry.SentryEvent;
import io.sentry.SentryOptions;
import io.sentry.hints.Backfillable;
import io.sentry.util.HintUtils;
import io.sentry.protocol.App;
import io.sentry.protocol.DebugImage;
import io.sentry.protocol.DebugMeta;
import io.sentry.protocol.Device;
import io.sentry.protocol.OperatingSystem;
import io.sentry.protocol.SentryException;
import io.sentry.protocol.SentryId;
import io.sentry.protocol.SentryStackFrame;
import io.sentry.protocol.SentryStackTrace;
import io.sentry.protocol.SentryThread;
import io.sentry.protocol.User;
import java.util.Arrays;
import io.sentry.transport.ITransport;
import io.sentry.transport.RateLimiter;
import java.nio.charset.StandardCharsets;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.TimeZone;
import org.junit.After;
import org.junit.Test;

/**
 * An event goes through the library's real client. A plain JVM test: javac this and CrashFilter against
 * the sentry jar and junit. No Android classes are used.
 *
 * The event processor in the options stands in for the Android library's own, which fills the device
 * block after the global scope's processors have run.
 */
public class CrashFilterTest {
    private final List<SentryEvent> sent = new ArrayList<>();

    @After
    public void close() {
        Sentry.close();
    }

    private void start(SentryOptions.BeforeSendCallback own) {
        Sentry.init(options -> {
            options.setDsn("http://key@127.0.0.1:9/1");
            options.setEnableExternalConfiguration(false);
            options.setShutdownTimeoutMillis(0);
            options.setBeforeSend((event, hint) -> {
                SentryEvent result = own == null ? event : own.execute(event, hint);
                if (result != null) sent.add(result);
                return result;
            });
            options.addEventProcessor(new EventProcessor() {
                @Override
                public SentryEvent process(SentryEvent event, Hint hint) {
                    fill(event);
                    return event;
                }
            });
            options.setTransportFactory((o, details) -> new ITransport() {
                public void send(SentryEnvelope envelope, Hint hint) {}
                public void flush(long timeout) {}
                public RateLimiter getRateLimiter() { return null; }
                public void close(boolean isRestarting) {}
                public void close() {}
            });
        });
    }

    private static void fill(SentryEvent event) {
        Device device = new Device();
        device.setManufacturer("Maker");
        device.setModel("Made Up 1");
        device.setMemorySize(10L);
        device.setFreeMemory(5L);
        device.setLowMemory(true);
        device.setBatteryLevel(88f);
        device.setConnectionType("wifi");
        device.setId("player");
        device.setName("Ann's tablet");
        device.setTimezone(TimeZone.getTimeZone("UTC"));
        device.setLocale("en_US");
        device.setBootTime(new Date(0));
        device.setBatteryTemperature(27f);
        Map<String, Object> extra = new HashMap<>();
        extra.put("a_new_key", 1);
        device.setUnknown(extra);
        event.getContexts().setDevice(device);

        App app = new App();
        app.setAppName("A");
        app.setAppVersion("1.0");
        app.setAppBuild("1");
        app.setInForeground(true);
        app.setAppStartTime(new Date(0));
        app.setPermissions(Collections.singletonMap("x", "granted"));
        app.setSplitApks(true);
        event.getContexts().setApp(app);

        OperatingSystem os = new OperatingSystem();
        os.setName("Android");
        os.setVersion("12");
        os.setBuild("b");
        os.setKernelVersion("k");
        os.setRooted(false);
        event.getContexts().setOperatingSystem(os);
        Map<String, Object> linux = new HashMap<>();
        linux.put("name", "Linux");
        linux.put("a_new_key", 1);
        event.getContexts().put("os_linux", linux);
        event.getContexts().put("culture", Collections.singletonMap("timezone", "UTC"));

        event.setTag("event.origin", "android");
        event.setTag("isSideLoaded", "true");
        event.setTag("installerStore", "s");

        event.setBreadcrumbs(new ArrayList<>());
        event.addBreadcrumb(crumb("app.lifecycle", "state", "foreground"));
        event.addBreadcrumb(crumb("network.event", "signal_strength", -61));
        event.addBreadcrumb(crumb("device.event", "action", "DOCK_EVENT"));
        event.addBreadcrumb(crumb("device.event", "action", "LOW_MEMORY"));
        Breadcrumb battery = crumb("device.event", "action", "BATTERY_CHANGED");
        battery.setData("level", 88);
        battery.setData("charging", false);
        battery.setData("a_new_key", 1);
        event.addBreadcrumb(battery);
    }

    private static Breadcrumb crumb(String category, String key, Object value) {
        Breadcrumb crumb = new Breadcrumb();
        crumb.setCategory(category);
        crumb.setData(key, value);
        return crumb;
    }

    private SentryEvent capture() {
        Sentry.captureEvent(new SentryEvent());
        assertEquals(1, sent.size());
        return sent.remove(0);
    }

    private static void assertFiltered(SentryEvent event) {
        Device device = event.getContexts().getDevice();
        assertEquals("Maker", device.getManufacturer());
        assertEquals("Made Up 1", device.getModel());
        assertEquals(Long.valueOf(10), device.getMemorySize());
        assertEquals(Long.valueOf(5), device.getFreeMemory());
        assertEquals(Boolean.TRUE, device.isLowMemory());
        assertEquals(Float.valueOf(88), device.getBatteryLevel());
        assertEquals("wifi", device.getConnectionType());
        assertEquals("player", device.getId());
        assertNull(device.getName());
        assertNull(device.getTimezone());
        assertNull(device.getLocale());
        assertNull(device.getBootTime());
        assertNull(device.getBatteryTemperature());
        assertNull(device.getUnknown());

        App app = event.getContexts().getApp();
        assertEquals("A", app.getAppName());
        assertEquals("1.0", app.getAppVersion());
        assertEquals("1", app.getAppBuild());
        assertEquals(Boolean.TRUE, app.getInForeground());
        assertNotNull(app.getAppStartTime());
        assertNull(app.getPermissions());
        assertNull(app.getSplitApks());

        OperatingSystem os = event.getContexts().getOperatingSystem();
        assertEquals("Android", os.getName());
        assertEquals("12", os.getVersion());
        assertEquals("b", os.getBuild());
        assertEquals("k", os.getKernelVersion());
        assertEquals(Boolean.FALSE, os.isRooted());
        assertEquals(Collections.singletonMap("name", "Linux"), event.getContexts().get("os_linux"));
        assertNull(event.getContexts().get("culture"));

        assertEquals(Collections.singletonMap("event.origin", "android"), event.getTags());

        List<Breadcrumb> crumbs = event.getBreadcrumbs();
        assertEquals(3, crumbs.size());
        assertEquals("foreground", crumbs.get(0).getData("state"));
        assertEquals("LOW_MEMORY", crumbs.get(1).getData("action"));
        assertEquals(88, crumbs.get(2).getData("level"));
        assertEquals(false, crumbs.get(2).getData("charging"));
        assertNull(crumbs.get(2).getData("a_new_key"));
    }

    @Test
    public void whatTheLibraryAddsAfterTheScopeIsFiltered() {
        CrashFilter.install();
        start(null);
        assertFiltered(capture());
    }

    @Test
    public void aSecondStartAfterAStopStillFilters() {
        CrashFilter.install();
        start(null);
        capture();
        Sentry.close();
        CrashFilter.install();
        start(null);
        assertFiltered(capture());
    }

    /** ANR and exit reports skip the global scope's processors, so only an armed filter reaches them. */
    @Test
    public void aReportThatSkipsTheScopeIsFilteredOnceArmed() {
        CrashFilter.install();
        start(null);
        CrashFilter.arm();
        SentryEvent event = new SentryEvent();
        fill(event);
        Sentry.captureEvent(event, HintUtils.createWithTypeCheckHint(new Backfillable() {
            @Override
            public boolean shouldEnrich() {
                return false;
            }
        }));
        assertEquals(1, sent.size());
        assertFiltered(sent.remove(0));
    }

    private static final String INSTALLED =
            "/data/app/~~Rnd0m_Fo1der-A==/com.example.game-0therRandom_x==";

    @Test
    public void noPathKeepsTheRandomInstallFolder() {
        CrashFilter.install();
        start(null);

        SentryStackFrame frame = new SentryStackFrame();
        frame.setPackage(INSTALLED + "/base.apk!libflutter.so (offset f18000)");
        frame.setAbsPath(INSTALLED + "/lib/arm64/libx.so");
        frame.setFilename(INSTALLED + "/base.apk");
        SentryStackFrame system = new SentryStackFrame();
        system.setPackage("/apex/com.android.art/lib64/libart.so");
        system.setFilename("ActivityThread.java");
        SentryException exception = new SentryException();
        exception.setValue("dlopen failed: \"" + INSTALLED + "/lib/arm64/libx.so\" not found, see " + INSTALLED);
        exception.setStacktrace(new SentryStackTrace(Arrays.asList(frame, system)));

        SentryStackFrame inThread = new SentryStackFrame();
        inThread.setPackage(INSTALLED + "/base.apk!/lib/x86_64/libflutter.so");
        SentryThread thread = new SentryThread();
        thread.setStacktrace(new SentryStackTrace(Arrays.asList(inThread)));

        DebugImage image = new DebugImage();
        image.setType("elf");
        image.setCodeFile(INSTALLED + "/lib/arm64/libapp.so");
        image.setDebugId("debug-1");
        image.setCodeId("code-1");
        image.setImageAddr("0x7000");
        image.setImageSize(4096L);
        DebugMeta meta = new DebugMeta();
        meta.setImages(Arrays.asList(image));

        SentryEvent event = new SentryEvent();
        event.setExceptions(Arrays.asList(exception));
        event.setThreads(Arrays.asList(thread));
        event.setDebugMeta(meta);
        Sentry.captureEvent(event);
        assertEquals(1, sent.size());
        SentryEvent out = sent.remove(0);

        SentryException error = out.getExceptions().get(0);
        assertEquals("dlopen failed: \"libx.so\" not found, see com.example.game", error.getValue());
        List<SentryStackFrame> frames = error.getStacktrace().getFrames();
        assertEquals("base.apk!libflutter.so (offset f18000)", frames.get(0).getPackage());
        assertEquals("libx.so", frames.get(0).getAbsPath());
        assertEquals("base.apk", frames.get(0).getFilename());
        assertEquals("/apex/com.android.art/lib64/libart.so", frames.get(1).getPackage());
        assertEquals("ActivityThread.java", frames.get(1).getFilename());
        assertEquals("libflutter.so", out.getThreads().get(0).getStacktrace().getFrames().get(0).getPackage());
        DebugImage kept = out.getDebugMeta().getImages().get(0);
        assertEquals("libapp.so", kept.getCodeFile());
        assertEquals("debug-1", kept.getDebugId());
        assertEquals("code-1", kept.getCodeId());
        assertEquals("0x7000", kept.getImageAddr());
        assertEquals(Long.valueOf(4096), kept.getImageSize());
    }

    @Test
    public void noPathKeepsTheVolumeOrFolderOnAdoptedStorage() {
        CrashFilter.install();
        start(null);
        String volume = "/mnt/expand/0A1B2C3D-1111-2222-3333-444455556666";
        SentryException exception = new SentryException();
        exception.setValue(volume + "/app/~~Rnd0m_Fo1der-A==/com.example.game-0therRandom_x==/lib/arm64/libx.so, "
                + volume + "/user/0/com.example.game/files/save.json, "
                + volume + "/user_de/0/com.example.game/files/boot.json");
        SentryEvent event = new SentryEvent();
        event.setExceptions(Arrays.asList(exception));
        Sentry.captureEvent(event);
        assertEquals(1, sent.size());
        assertEquals("libx.so, save.json, boot.json", sent.remove(0).getExceptions().get(0).getValue());
    }

    @Test
    public void aPathRightAfterAnEqualsSignIsCutToo() {
        CrashFilter.install();
        start(null);
        SentryException exception = new SentryException();
        exception.setValue("open failed, path=" + INSTALLED + "/base.apk");
        SentryEvent event = new SentryEvent();
        event.setExceptions(Arrays.asList(exception));
        Sentry.captureEvent(event);
        assertEquals(1, sent.size());
        assertEquals("open failed, path=base.apk", sent.remove(0).getExceptions().get(0).getValue());
    }

    /** What the library fills today is the id alone; these are set here as a later version might. */
    private SentryEvent captureWithAPerson() {
        CrashFilter.install();
        start(null);
        User user = new User();
        user.setId("0f8fad5b-d9cb-469f-a165-70867728950e");
        user.setIpAddress("192.168.1.20");
        user.setName("Made Up Name");
        user.setEmail("made up mail");
        user.setUsername("madeup");
        SentryEvent event = new SentryEvent();
        event.setUser(user);
        event.setServerName("living-room-pc");
        event.setExtra("note", "Made Up Name");
        Sentry.captureEvent(event);
        assertEquals(1, sent.size());
        return sent.remove(0);
    }

    @Test
    public void theUserIdIsTheCommonOne() {
        assertEquals("player", captureWithAPerson().getUser().getId());
    }

    @Test
    public void noIpAddress() {
        assertNull(captureWithAPerson().getUser().getIpAddress());
    }

    @Test
    public void noUserName() {
        assertNull(captureWithAPerson().getUser().getName());
    }

    @Test
    public void noUserMail() {
        assertNull(captureWithAPerson().getUser().getEmail());
    }

    @Test
    public void noUsername() {
        assertNull(captureWithAPerson().getUser().getUsername());
    }

    @Test
    public void noServerName() {
        assertNull(captureWithAPerson().getServerName());
    }

    @Test
    public void noExtras() {
        assertNull(captureWithAPerson().getExtra("note"));
    }

    @Test(expected = IllegalStateException.class)
    public void armingWithoutARunningLibraryIsAnError() {
        CrashFilter.arm();
    }

    @Test
    public void installingTwiceDoesNotWrapTwice() {
        int[] calls = {0};
        CrashFilter.install();
        CrashFilter.install();
        start((event, hint) -> {
            calls[0]++;
            return event;
        });
        capture();
        capture();
        assertEquals(2, calls[0]);
        assertEquals(CrashFilter.Filtered.class, Sentry.getCurrentScopes().getOptions().getBeforeSend().getClass());
        CrashFilter.Filtered filtered = (CrashFilter.Filtered) Sentry.getCurrentScopes().getOptions().getBeforeSend();
        assertEquals(false, filtered.own instanceof CrashFilter.Filtered);
    }

    @Test
    public void theLibrarysOwnCallbackRunsFirstAndMayDrop() {
        CrashFilter.install();
        start((event, hint) -> null);
        SentryId id = Sentry.captureEvent(new SentryEvent());
        assertEquals(SentryId.EMPTY_ID, id);
    }

    @Test
    public void aFailureInsideDropsTheReport() {
        CrashFilter.install();
        start((event, hint) -> {
            throw new IllegalStateException("made up");
        });
        assertEquals(SentryId.EMPTY_ID, Sentry.captureEvent(new SentryEvent()));
    }
}
