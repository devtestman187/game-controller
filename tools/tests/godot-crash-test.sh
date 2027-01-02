#!/usr/bin/env bash
# The new game's crash reports on Android (packages/godot_host/android): when the library runs, what is taken out of a
# report, and that no installation id can arise. The plain Java classes are compiled and run here with made-up values;
# the Android parts around them are read as source. Nothing is sent, and no app or device is needed.
#
#   bash tools/tests/godot-crash-test.sh
#
# Prints PASS <case> / FAIL <case> (with what was got and wanted) and exits 1 if any case failed. The run needs a JDK
# and the library's jar in Gradle's cache (any Android build leaves it there).
set -u

root="$(cd "$(dirname "$0")/../.." && pwd)" || exit 2
module="$root/packages/godot_host/android"
src="$module/src/main/java/com/thumbparty/godothost"
shared="$root/packages/party_host/android_shared/java"
version=8.64.0
bad=0

verdict() { # <case> <what is wrong, empty when nothing is>
  if [ -z "$2" ]; then
    echo "PASS $1"
  else
    echo "FAIL $1: $2"
    bad=1
  fi
}

# ---- The decision, the files and the cleaning, run. ----

javac="${JAVA_HOME:-}/bin/javac"
java="${JAVA_HOME:-}/bin/java"
[ -x "$javac" ] || [ -x "$javac.exe" ] || { javac="$(command -v javac)"; java="$(command -v java)"; }
jar="$(find "${GRADLE_USER_HOME:-$HOME/.gradle}/caches" -name "sentry-$version.jar" 2>/dev/null | head -n 1)"

if [ -z "$javac" ] || [ -z "$jar" ]; then
  echo "SKIP run: no JDK, or no sentry-$version.jar in Gradle's cache"
else
  work="$(mktemp -d)" || exit 2
  trap 'rm -rf "$work"' EXIT
  cat >"$work/Check.java" <<'JAVA'
import com.thumbparty.godothost.CrashClean;
import com.thumbparty.godothost.CrashFiles;
import com.thumbparty.godothost.CrashWatch;
import io.sentry.Breadcrumb;
import io.sentry.Hint;
import io.sentry.SentryEvent;
import io.sentry.SentryOptions;
import io.sentry.protocol.Device;
import io.sentry.protocol.OperatingSystem;
import io.sentry.protocol.SentryException;
import io.sentry.protocol.User;
import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.List;
import java.util.TimeZone;

public final class Check {
    static int bad;
    static File root;
    static int folders;

    static void same(String name, Object want, Object got) {
        if (String.valueOf(want).equals(String.valueOf(got))) {
            System.out.println("PASS " + name);
        } else {
            System.out.println("FAIL " + name + ": got " + got + " want " + want);
            bad = 1;
        }
    }

    static File folder() {
        File out = new File(root, "f" + folders++);
        out.mkdirs();
        return out;
    }

    static void put(File folder, String name, String text) throws IOException {
        Files.write(new File(folder, name).toPath(), text.getBytes(StandardCharsets.UTF_8));
    }

    static String get(File folder, String name) throws IOException {
        return new String(Files.readAllBytes(new File(folder, name).toPath()), StandardCharsets.UTF_8);
    }

    static final String YES = "{\"crash\":\"yes\",\"stats\":\"no\",\"version\":1}";
    static final String NO = "{\"crash\":\"no\",\"version\":1}";

    static boolean answer(String main, String second) throws IOException {
        File folder = folder();
        if (main != null) put(folder, "data_sharing.json", main);
        if (second != null) put(folder, "data_sharing.json.new", second);
        return CrashFiles.saidYes(folder);
    }

    static class Library implements CrashWatch.Reporter {
        final List<String> calls = new ArrayList<>();

        public void start() {
            calls.add("start");
        }

        public void stop() {
            calls.add("stop");
        }

        public void send(String text, String script, int line) {
            calls.add(text + "|" + script + "|" + line);
        }
    }

    // The same lists as the old apps' CrashFilter: what helps stays, the rest goes, new keys too.
    static void listedDetailsOnly(SentryOptions options) throws Exception {
        SentryEvent event = new SentryEvent();
        Device device = new Device();
        device.setModel("Made Up 1");
        device.setMemorySize(2000L);
        device.setFreeStorage(3000L);
        device.setBatteryLevel(40f);
        device.setScreenWidthPixels(1920);
        device.setProcessorCount(4);
        device.setConnectionType("wifi");
        device.setTimezone(TimeZone.getTimeZone("Europe/Paris"));
        device.setLocale("fr_FR");
        device.setBootTime(new Date(1000));
        device.setBatteryTemperature(30f);
        event.getContexts().setDevice(device);
        OperatingSystem os = new OperatingSystem();
        os.setName("Android");
        event.getContexts().setOperatingSystem(os);
        event.getContexts().put("culture", Collections.singletonMap("timezone", "Europe/Paris"));
        event.setExtra("new-key", "made up");
        event.setTag("side-loaded", "true");
        event.setTag("where", "new game");
        SentryEvent out = options.getBeforeSend().execute(event, new Hint());
        Device kept = out.getContexts().getDevice();
        same("memory-kept", 2000L, kept.getMemorySize());
        same("storage-kept", 3000L, kept.getFreeStorage());
        same("battery-kept", 40f, kept.getBatteryLevel());
        same("screen-kept", 1920, kept.getScreenWidthPixels());
        same("processor-kept", 4, kept.getProcessorCount());
        same("connection-kept", "wifi", kept.getConnectionType());
        same("os-kept", "Android", out.getContexts().getOperatingSystem().getName());
        same("time-zone-dropped", null, kept.getTimezone());
        same("locale-dropped", null, kept.getLocale());
        same("boot-time-dropped", null, kept.getBootTime());
        same("battery-temperature-dropped", null, kept.getBatteryTemperature());
        same("culture-dropped", null, out.getContexts().get("culture"));
        same("extras-dropped", null, out.getExtras());
        same("only-listed-tags", "{where=new game}", out.getTags());
    }

    static void installPathsCut(SentryOptions options) {
        SentryEvent event = options.getBeforeSend().execute(
                CrashClean.gameError("open path=/data/user/0/made.up/files/save.json", "/data/app/x/made.gd", 3),
                new Hint());
        SentryException error = event.getExceptions().get(0);
        same("path-after-equals-cut", "open path=save.json (made.gd:3)", error.getValue());
        same("frame-path-cut", "made.gd", error.getStacktrace().getFrames().get(0).getFilename());
    }

    public static void main(String[] args) throws Exception {
        root = new File(args[0]);

        same("yes", true, answer(YES, null));
        same("no", false, answer(NO, null));
        same("missing", false, answer(null, null));
        same("damaged", false, answer("{\"crash\":\"yes\",\"version\":1", null));
        same("other-version", false, answer("{\"crash\":\"yes\",\"version\":2}", null));
        same("two-lines", false, answer("{\"crash\":\"yes\",\n\"version\":1}", null));
        same("yes-inside-a-part", false, answer("{\"a\":{\"crash\":\"yes\"},\"version\":1}", null));
        same("newer-save-wins", false, answer(YES, NO));
        same("newer-save-damaged", false, answer(YES, "{\"crash\":"));

        File folder = folder();
        Library library = new Library();
        CrashWatch watch = new CrashWatch(folder, true, library);
        watch.look();
        watch.look();
        same("off-clears-once", "[stop]", library.calls);
        library.calls.clear();
        put(folder, "data_sharing.json", YES);
        watch.look();
        watch.look();
        put(folder, "data_sharing.json", NO);
        watch.look();
        watch.look();
        same("yes-then-no", "[start, stop]", library.calls);

        File unsent = folder();
        put(unsent, "data_sharing.json", YES);
        put(unsent, "errors.jsonl", "{\"text\":\"Made up\",\"script\":\"res://a.gd\",\"line\":7}\n"
                + "half a line\n{\"text\":\"Two \\\"quoted\\\" \\u00e9\",\"script\":\"res://b.gd\",\"line\":12}\n");
        Library sent = new Library();
        new CrashWatch(unsent, true, sent).look();
        same("errors-sent", "[start, Made up|res://a.gd|7, Two \"quoted\" \u00e9|res://b.gd|12]", sent.calls);
        same("errors-emptied", "", get(unsent, "errors.jsonl"));

        put(unsent, "data_sharing.json", NO);
        put(unsent, "errors.jsonl", "{\"text\":\"Made up\",\"script\":\"res://a.gd\",\"line\":7}\n");
        Library quiet = new Library();
        new CrashWatch(unsent, true, quiet).look();
        same("no-sends-nothing", "[stop]", quiet.calls);
        same("no-empties-too", "", get(unsent, "errors.jsonl"));

        File broken = folder();
        put(broken, "data_sharing.json", YES);
        put(broken, "errors.jsonl", "{\"text\":\"Made up\",\"script\":\"res://a.gd\",\"line\":7}\n");
        Library cannot = new Library() {
            public void start() {
                super.start();
                throw new NoClassDefFoundError("made up");
            }
        };
        CrashWatch failing = new CrashWatch(broken, true, cannot);
        failing.look();
        failing.look();
        same("failed-start-closes-and-stays-off", "[start, stop]", cannot.calls);

        put(unsent, "data_sharing.json", YES);
        Library none = new Library();
        new CrashWatch(unsent, false, none).look();
        same("no-address-never-starts", "[stop]", none.calls);

        File ids = folder();
        put(ids, "INSTALLATION", "made-up-random-id");
        CrashFiles.noId(ids);
        same("installation-id-replaced", "player", get(ids, "INSTALLATION"));

        SentryOptions options = new SentryOptions();
        boolean[] on = {true};
        CrashClean.options(options, "https://made-up@127.0.0.1/1", "1.2.3+45", "debug", () -> on[0]);
        same("address", "https://made-up@127.0.0.1/1", options.getDsn());
        same("release", "1.2.3+45", options.getRelease());
        same("no-default-personal-data", false, options.isSendDefaultPii());
        same("no-traces", null, options.getTracesSampleRate());
        same("no-sessions", false, options.isEnableAutoSessionTracking());
        same("no-client-reports", false, options.isSendClientReports());
        same("no-server-name", false, options.isAttachServerName());
        same("no-breadcrumbs", 0, options.getMaxBreadcrumbs());
        same("constant-distinct-id", "player", options.getDistinctId());
        same("breadcrumb-dropped", null, options.getBeforeBreadcrumb().execute(new Breadcrumb("tap"), new Hint()));

        SentryEvent event = new SentryEvent();
        User user = new User();
        user.setId("made-up-random-id");
        event.setUser(user);
        event.setServerName("made-up-host");
        event.addBreadcrumb(new Breadcrumb("tap"));
        Device device = new Device();
        device.setId("made-up-random-id");
        device.setModel("Made Up 1");
        event.getContexts().setDevice(device);
        SentryEvent cleaned = options.getBeforeSend().execute(event, new Hint());
        same("no-user", null, cleaned.getUser());
        same("no-host-name", null, cleaned.getServerName());
        same("no-trail", null, cleaned.getBreadcrumbs());
        same("no-device-id", null, cleaned.getContexts().getDevice().getId());
        same("model-kept", "Made Up 1", cleaned.getContexts().getDevice().getModel());
        listedDetailsOnly(options);
        installPathsCut(options);
        on[0] = false;
        same("nothing-after-a-no", null, options.getBeforeSend().execute(new SentryEvent(), new Hint()));

        SentryEvent game = CrashClean.gameError("Made up", "res://a.gd", 7);
        same("game-error-text", "Made up (res://a.gd:7)", game.getExceptions().get(0).getValue());
        same("game-error-line", 7, game.getExceptions().get(0).getStacktrace().getFrames().get(0).getLineno());
        same("game-error-tag", "new game", game.getTag("where"));
        System.exit(bad);
    }
}
JAVA
  out="$work"
  files=("$src/CrashFiles.java" "$src/CrashWatch.java" "$src/CrashClean.java" "$shared/com/thumbparty/crash/CrashFilter.java")
  sep=:
  if command -v cygpath >/dev/null 2>&1; then
    out="$(cygpath -m "$work")"
    jar="$(cygpath -m "$jar")"
    for i in "${!files[@]}"; do files[i]="$(cygpath -m "${files[i]}")"; done
    sep=';'
  fi
  if "$javac" -encoding UTF-8 -cp "$jar" -d "$out" "${files[@]}" "$out/Check.java"; then
    "$java" -cp "$out$sep$jar" Check "$out" | tr -d '\r'
    [ "${PIPESTATUS[0]}" -eq 0 ] || bad=1
  else
    verdict compiles "the crash classes and their check do not compile"
  fi
fi

# ---- The Android parts around them, read as source. ----

# The file without comment lines, so that a comment can neither satisfy nor break a rule.
code() {
  [ -f "$1" ] || return 0
  sed -e 's/\r$//' -e '/^[[:space:]]*\/\//d' -e '/^[[:space:]]*\/\*/d' -e '/^[[:space:]]*\*/d' "$1"
}
has() { grep -qF -- "$2" <<<"$1" || echo "want \"$2\"; "; }

gradle="$(code "$module/build.gradle.kts")"
sender="$(code "$src/CrashSender.java")"
activity="$(code "$src/GameActivity.java")"
manifest="$(tr -d '\r\n' <"$module/src/main/AndroidManifest.xml")"

verdict same-library-version "$(has "$gradle" "\"io.sentry:sentry-android:$version\"")"
flutter="$(find "${PUB_CACHE:-${LOCALAPPDATA:-$HOME}/Pub/Cache}" -path '*/sentry_flutter-10.4.0/android/build.gradle' 2>/dev/null | head -n 1)"
[ -z "$flutter" ] || verdict flutter-brings-that-version "$(has "$(cat "$flutter")" "io.sentry:sentry-android:$version")"

for off in AttachScreenshot AttachViewHierarchy EnableUserInteractionBreadcrumbs EnableUserInteractionTracing \
  EnableActivityLifecycleBreadcrumbs EnableAppLifecycleBreadcrumbs EnableSystemEventBreadcrumbs \
  EnableAppComponentBreadcrumbs EnableAutoActivityLifecycleTracing; do
  verdict "off-$off" "$(has "$sender" "set$off(false)")"
done
verdict crashes-and-hangs "$(has "$sender" 'setEnableNdk(true)')$(has "$sender" 'setAnrEnabled(true)')"
verdict constant-user "$(has "$sender" 'Sentry.setUser(')"
verdict closed-and-deleted "$(has "$sender" 'Sentry.close()')$(has "$sender" 'delete(')"
verdict address-from-the-manifest "$(has "$sender" '"com.thumbparty.crash.address"')"
verdict looked-at-every-2s "$(has "$activity" 'LOOK_MS = 2_000')$(has "$activity" 'crashes.look()')"

for provider in io.sentry.android.core.SentryPerformanceProvider io.sentry.ndk.SentryNdkPreloadProvider \
  io.sentry.android.core.SentryInitProvider; do
  verdict "removed-${provider##*.}" "$(grep -qE "<provider[^>]*$provider\"[^>]*tools:node=\"remove\"" <<<"$manifest" || echo "want $provider removed")"
done
verdict no-auto-init "$(grep -qE 'io\.sentry\.auto-init"[^>]*android:value="false"' <<<"$manifest" || echo 'want io.sentry.auto-init false')"
verdict no-id-at-app-start "$(has "$manifest" 'com.thumbparty.godothost.NoIdProvider')$(has "$(code "$src/NoIdProvider.java")" 'CrashFiles.noId(')"

# The one CrashFilter is compiled by this module, which both apps build, so no app lists it a second time.
verdict shared-filter-in-the-module "$(has "$gradle" 'java.srcDir("../../party_host/android_shared/java")')"
apps="$(code "$root/controller_app/android/app/build.gradle.kts")$(code "$root/tv_test_app/android/app/build.gradle.kts")"
verdict shared-filter-once "$(! grep -q 'android_shared' <<<"$apps" || echo 'an app lists android_shared too')"

at() { grep -nF -- "$2" <<<"$1" | head -n 1 | cut -d: -f1; }
order="$(at "$sender" 'CrashFilter.install()') $(at "$sender" 'SentryAndroid.init(') $(at "$sender" 'CrashFilter.arm()')"
read -r install init arm <<<"$order"
verdict filter-around-the-start "$([ -n "${arm:-}" ] && [ "$install" -lt "$init" ] && [ "$init" -lt "$arm" ] || echo "want install, init, arm; got lines $order")"
verdict closed-after-a-failed-start "$([ "$(at "$sender" "started = true")" -lt "$(at "$sender" "SentryAndroid.init(")" ] || echo "started is set after the start")"

printed="$(grep -nE 'Log\.|System\.(out|err)|printStackTrace|println|logger\.' <<<"$sender
$(code "$src/CrashFiles.java")
$(code "$src/CrashWatch.java")
$(code "$src/CrashClean.java")")"
verdict nothing-printed "${printed:+prints: $printed}"

exit "$bad"
