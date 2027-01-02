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
import io.sentry.protocol.User;
import java.io.File;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.List;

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

    static final class Library implements CrashWatch.Reporter {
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
  files=("$src/CrashFiles.java" "$src/CrashWatch.java" "$src/CrashClean.java")
  sep=:
  if command -v cygpath >/dev/null 2>&1; then
    out="$(cygpath -m "$work")"
    jar="$(cygpath -m "$jar")"
    files=("$(cygpath -m "${files[0]}")" "$(cygpath -m "${files[1]}")" "$(cygpath -m "${files[2]}")")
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

printed="$(grep -nE 'Log\.|System\.(out|err)|printStackTrace|println|logger\.' <<<"$sender
$(code "$src/CrashFiles.java")
$(code "$src/CrashWatch.java")
$(code "$src/CrashClean.java")")"
verdict nothing-printed "${printed:+prints: $printed}"

exit "$bad"
