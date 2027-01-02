#!/usr/bin/env bash
# The Android apps hand the new game the same from_app.json as the iPhone's app (newgame's scripts/stats/app_file.gd
# reads it). The class that builds and writes that file is compiled and run here, with made-up values only; the Gradle
# and activity parts around it are read as source. This script builds no app and needs no device or network.
#
#   bash tools/tests/godot-keys-test.sh
#   bash tools/tests/godot-keys-test.sh with|without <app bundle or apk>
#
# The second form reads the manifest of a build made with the made-up values below (with) or with none (without):
#   FIRESTORE_PROJECT=made-up-project   FIRESTORE_API_KEY=made-up-key   SENTRY_DSN=made-up-crash-address
# (Flutter itself cannot compile a define with a line break on Windows; such values are run through AppFile above.)
#
# Prints PASS <case> / FAIL <case> (with what was got and wanted) and exits 1 if any case failed.
set -u

root="$(cd "$(dirname "$0")/../.." && pwd)" || exit 2
module="$root/packages/godot_host/android"
src="$module/src/main/java/com/thumbparty/godothost"
bad=0

verdict() { # <case> <what is wrong, empty when nothing is>
  if [ -z "$2" ]; then
    echo "PASS $1"
  else
    echo "FAIL $1: $2"
    bad=1
  fi
}

names="com.thumbparty.store.project com.thumbparty.store.key com.thumbparty.crash.address"

# ---- A built app (second form): what its manifest holds. ----

if [ $# -eq 2 ]; then
  work="$(mktemp -d)" || exit 2
  trap 'rm -rf "$work"' EXIT
  entry=AndroidManifest.xml
  case "$2" in *.aab) entry=base/manifest/AndroidManifest.xml ;; esac
  # A bundle's manifest is protobuf (plain UTF-8 text), an apk's is binary XML (UTF-16): the zero bytes go away.
  unzip -p "$2" "$entry" | tr -d '\000' >"$work/manifest"
  verdict built-manifest-read "$([ -s "$work/manifest" ] || echo "no $entry in $2")"
  if [ "$1" = with ]; then
    for name in $names; do
      verdict "built-holds-$name" "$(grep -aqF "$name" "$work/manifest" || echo "want meta-data $name, got none")"
    done
    # base64 of the made-up values, each worked out once with the base64 tool.
    for value in project:bWFkZS11cC1wcm9qZWN0 key:bWFkZS11cC1rZXk= \
      address:bWFkZS11cC1jcmFzaC1hZGRyZXNz; do
      verdict "built-value-${value%%:*}" "$(grep -aqF "${value#*:}" "$work/manifest" || echo "want the made-up value ${value#*:}")"
    done
  else
    for name in $names; do
      verdict "built-lacks-$name" "$(! grep -aqF "$name" "$work/manifest" || echo "want no meta-data $name")"
    done
  fi
  exit "$bad"
fi

# ---- The file's text and how it is saved, run. ----

javac="${JAVA_HOME:-}/bin/javac"
java="${JAVA_HOME:-}/bin/java"
[ -x "$javac" ] || [ -x "$javac.exe" ] || { javac="$(command -v javac)"; java="$(command -v java)"; }

if [ -z "$javac" ]; then
  echo "SKIP run: no JDK (JAVA_HOME or javac on the path)"
else
  work="$(mktemp -d)" || exit 2
  trap 'rm -rf "$work"' EXIT
  cat >"$work/Check.java" <<'JAVA'
import com.thumbparty.godothost.AppFile;
import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.LinkedHashMap;
import java.util.Map;

public final class Check {
    static int bad;

    static void same(String name, String want, String got) {
        if (want.equals(got)) {
            System.out.println("PASS " + name);
        } else {
            System.out.println("FAIL " + name + ": got " + got + " want " + want);
            bad = 1;
        }
    }

    static Map<String, Object> map(Object... pairs) {
        Map<String, Object> out = new LinkedHashMap<>();
        for (int i = 0; i < pairs.length; i += 2) out.put((String) pairs[i], pairs[i + 1]);
        return out;
    }

    public static void main(String[] args) throws Exception {
        // base64 of "made-up-project" and of "made-up-key".
        String full = AppFile.text("bWFkZS11cC1wcm9qZWN0", "bWFkZS11cC1rZXk=",
                map("kind", "tablet", "model", "Made Up 1", "os", "Android 99", "screen", "2000x1000"),
                map("version", "1.2.3", "build", "45"), "0123456789abcdef0123456789abcdef",
                map("level", 80, "charging", true, "low_power", false, "heat", "fair"), false);
        same("full-file", "{\"version\":1,\"project\":\"made-up-project\",\"key\":\"made-up-key\","
                + "\"device\":{\"kind\":\"tablet\",\"model\":\"Made Up 1\",\"os\":\"Android 99\",\"screen\":\"2000x1000\"},"
                + "\"app\":{\"version\":\"1.2.3\",\"build\":\"45\"},\"id\":\"0123456789abcdef0123456789abcdef\","
                + "\"can_crash\":false,"
                + "\"battery\":{\"level\":80,\"charging\":true,\"low_power\":false,\"heat\":\"fair\"}}", full);

        same("nothing-known", "{\"version\":1,\"device\":{\"kind\":\"phone\"},\"app\":{},\"can_crash\":true}",
                AppFile.text(null, null, map("kind", "phone", "model", null, "os", ""), map(), null, map(), true));

        // A value that is not base64, and an empty one, are left out.
        same("unreadable-values", "{\"version\":1,\"device\":{},\"app\":{},\"can_crash\":false}",
                AppFile.text("%%%", "", map(), map(), "", map(), false));

        // The game reads only printable ASCII: quote, backslash, line break, e acute, a smiley (two units), no NUL.
        // base64 of the UTF-8 bytes of: a"b\c<LF>d<e acute><U+1F600><NUL>e
        same("escaped", "{\"version\":1,\"key\":\"a\\\"b\\\\c\\u000ad\\u00e9\\ud83d\\ude00e\",\"device\":{},"
                + "\"app\":{},\"can_crash\":false}",
                AppFile.text(null, "YSJiXGMKZMOp8J+YgABl", map(), map(), null, map(), false));

        File folder = new File(args[0], "files");
        folder.mkdir();
        AppFile.write(folder, "first");
        AppFile.write(folder, "second");
        same("saved-over", "second", new String(
                Files.readAllBytes(new File(folder, "from_app.json").toPath()), StandardCharsets.US_ASCII));
        same("no-leftover", "from_app.json", String.join(",", folder.list()));
        System.exit(bad);
    }
}
JAVA
  out="$work"
  file="$src/AppFile.java"
  if command -v cygpath >/dev/null 2>&1; then
    out="$(cygpath -m "$work")"
    file="$(cygpath -m "$file")"
  fi
  if "$javac" -encoding UTF-8 -d "$out" "$file" "$out/Check.java"; then
    "$java" -cp "$out" Check "$out" | tr -d '\r'
    [ "${PIPESTATUS[0]}" -eq 0 ] || bad=1
  else
    verdict compiles "AppFile.java and its check do not compile"
  fi
fi

# ---- The parts around it, read as source. ----

# The file without comment lines, so that a comment can neither satisfy nor break a rule.
code() {
  [ -f "$1" ] || return 0
  sed -e 's/\r$//' -e '/^[[:space:]]*\/\//d' -e '/^[[:space:]]*\/\*/d' -e '/^[[:space:]]*\*/d' "$1"
}
has() { grep -qF -- "$2" <<<"$1" || echo "want \"$2\"; "; }

gradle="$(code "$module/build.gradle.kts")"
facts="$(code "$src/AppFacts.java")"
activity="$(code "$src/GameActivity.java")"

# Exactly these three dart-defines, each under its own name.
wanted='"FIRESTORE_PROJECT" to "com.thumbparty.store.project",
"FIRESTORE_API_KEY" to "com.thumbparty.store.key",
"SENTRY_DSN" to "com.thumbparty.crash.address",'
got="$(grep -oE '"[A-Z_]+" to "com\.thumbparty\.[a-z.]+",' <<<"$gradle")"
verdict three-defines "$([ "$got" = "$wanted" ] || echo "got [$got] want [$wanted]")"
verdict defines-from-flutter "$(has "$gradle" 'gradleProperty("dart-defines")')$(has "$gradle" 'addGeneratedManifestFile')"

for name in com.thumbparty.store.project com.thumbparty.store.key; do
  verdict "reads-$name" "$(has "$facts" "\"$name\"")"
done
verdict crash-address-not-in-the-file "$(! grep -qF 'crash.address' <<<"$facts$(code "$src/AppFile.java")" || echo 'want no crash address in the file')"

first="$(grep -nF 'AppFacts.write(this)' <<<"$activity" | head -n 1 | cut -d: -f1)"
start="$(grep -nF 'super.onCreate(' <<<"$activity" | head -n 1 | cut -d: -f1)"
verdict written-before-the-engine "$([ -n "$first" ] && [ -n "$start" ] && [ "$first" -lt "$start" ] || echo "want AppFacts.write(this) before super.onCreate, got lines ${first:-none} and ${start:-none}")"
verdict user-folder "$(has "$facts" 'getFilesDir()')"

printed="$(grep -nE 'Log\.|System\.(out|err)|printStackTrace|println|logger\.' <<<"$gradle
$facts
$(code "$src/AppFile.java")")"
verdict nothing-printed "${printed:+prints: $printed}"

exit "$bad"
