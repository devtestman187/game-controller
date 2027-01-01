#!/usr/bin/env bash
# Checks, by reading the sources of packages/godot_host/android, the rules every app that starts the new game gets
# from that module: its game activity, the keep rules and the game pack. Then, by reading the phone app's sources, that
# its release build starts that activity. When a release build of the phone app is there, its merged manifest and R8
# map are read too. This script builds nothing and needs no device or network.
#
#   bash tools/tests/godot-app-test.sh
#
# Prints PASS <case> / FAIL <case> (with what was got and wanted) and exits 1 if any case failed.
set -u

root="$(cd "$(dirname "$0")/../.." && pwd)" || exit 2
module="$root/packages/godot_host/android"
manifest="$module/src/main/AndroidManifest.xml"
activity="$module/src/main/java/com/thumbparty/godothost/GameActivity.java"
gradle="$module/build.gradle.kts"
rules="$module/consumer-rules.pro"
bad=0

verdict() { # <case> <what is wrong, empty when nothing is>
  if [ -z "$2" ]; then
    echo "PASS $1"
  else
    echo "FAIL $1: $2"
    bad=1
  fi
}

# The file without comment lines, so that a comment can neither satisfy nor break a rule.
code() {
  [ -f "$1" ] || return 0
  sed -e 's/\r$//' -e 's/<!--.*-->//g' -e '/<!--/,/-->/d' -e '/^[[:space:]]*\/\//d' -e '/^[[:space:]]*\/\*/d' \
    -e '/^[[:space:]]*\*/d' -e '/^[[:space:]]*#/d' "$1"
}

has() { grep -qF -- "$2" <<<"$1" || echo "want \"$2\"; "; }
lacks() { ! grep -qiF -- "$2" <<<"$1" || echo "want no \"$2\"; "; }

# The manifest element of the game activity, from <activity to its closing bracket.
element="$(code "$manifest" | awk '
  /<activity/ { block = ""; open = 1 }
  open { block = block $0 "\n" }
  open && />/ { if (index(block, "\"com.thumbparty.godothost.GameActivity\"")) printf "%s", block; open = 0 }')"

declared() { [ -n "$element" ] || echo "want an <activity> for GameActivity in the module manifest, got none; "; }

verdict declared "$(declared)"
verdict own-process "$(declared)$(lacks "$element" 'android:process')$(lacks "$(code "$manifest" | grep '<application')" 'android:process')"
verdict one-instance "$(declared)$(has "$element" 'android:launchMode="singleTask"')"
verdict landscape "$(declared)$(has "$element" 'android:screenOrientation="sensorLandscape"')"

# Turning to the other side, screen off and on, a call, home and back: none of them may build the activity anew.
changes="|$(sed -n 's/.*android:configChanges="\([^"]*\)".*/\1/p' <<<"$element")|"
missing=""
for change in orientation screenSize smallestScreenSize screenLayout keyboard keyboardHidden navigation uiMode \
  density fontScale locale layoutDirection; do
  case "$changes" in *"|$change|"*) ;; *) missing="$missing $change" ;; esac
done
verdict not-recreated "${missing:+configChanges misses:$missing}"

java="$(code "$activity")"
verdict starts-game-pack "$(has "$java" '"--main-pack"')$(has "$java" 'PACK_ASSET = "game.pck"')$(has "$java" '"res://" + PACK_ASSET')"
verdict no-test-flags "$(has "$java" 'class GameActivity')$(lacks "$java" 'tour-quit')$(lacks "$java" 'step0')"
verdict full-screen "$(has "$java" '"--fullscreen"')$(has "$java" 'enableImmersiveMode(true, true)')"
verdict screen-stays-on "$(has "$java" 'FLAG_KEEP_SCREEN_ON')"

build="$(code "$gradle")"
keep="$(code "$rules")"
verdict keep-rules-reach-apps "$(has "$build" 'consumerProguardFiles("consumer-rules.pro")')"
verdict keep-godot "$(has "$keep" '-keep class org.godotengine.** { *; }')"
verdict keep-our-classes "$(has "$keep" '-keep class com.thumbparty.godothost.** { *; }')"

verdict pack-from-iphone-file "$(has "$build" '../../../controller_app/ios/GodotMap/Runner.pck')$(has "$build" '"game.pck"')"
verdict pack-missing-says-why "$(has "$build" 'The game pack is missing')"
verdict test-builds-keep-their-pack "$(has "$build" 'GODOT_TEST_PCK')$(has "$build" '"godot-test.pck"')$(has "$build" 'gradleProperty("godotTest")')$(has "$build" 'environmentVariable("GODOT_TEST")')"

# ---- The phone app: the shipped (release) build starts the new game from its icon. ----

phone="$root/controller_app/android"
app_gradle="$(code "$phone/app/build.gradle.kts")"
settings="$(code "$phone/settings.gradle.kts")"
app_manifest="$(code "$phone/app/src/main/AndroidManifest.xml")"
release_manifest="$(code "$phone/app/src/godot/AndroidManifest.xml")"
theme="$(code "$phone/app/src/main/res/values/game_theme.xml")"
game=com.thumbparty.godothost.GameActivity

# The <activity> element with this android:name, its children included.
activity_of() { # <manifest text> <name>
  awk -v name="android:name=\"$2\"" '
    /<activity([ \t>]|$)/ { block = ""; open = 1; head = 1 }
    open { block = block $0 "\n" }
    open && head && />/ { head = 0; if ($0 ~ /\/>[ \t]*$/) last = 1 }
    open && /<\/activity>/ { last = 1 }
    last { if (index(block, name)) printf "%s", block; open = 0; last = 0 }' <<<"$1"
}

# A top-level block of a Kotlin script: from the line matching the pattern to the next line that starts with "}".
top_block() { # <text> <pattern of the first line>
  awk -v first="$2" '
    !on && $0 ~ first { on = 1; print; next }
    on { print; if (/^}/) on = 0 }' <<<"$1"
}

test_only="$(top_block "$app_gradle" '^if [(]godotTest[)]')"
shipped="$(top_block "$app_gradle" '^[}] else [{]')"

verdict app-module-always-in "$(grep -qx 'include(":godot_host")' <<<"$settings" || echo 'want include(":godot_host") outside any condition; ')$(has "$(top_block "$app_gradle" '^dependencies')" 'implementation(project(":godot_host"))')"
verdict app-release-manifest-added "$(has "$shipped" 'withBuildType("release")')$(has "$shipped" 'addStaticManifestFile("src/godot/AndroidManifest.xml")')$(lacks "$test_only" 'addStaticManifestFile')"

element="$(activity_of "$release_manifest" "$game")"
verdict app-launcher-is-game "$(has "$element" 'android.intent.action.MAIN')$(has "$element" 'android.intent.category.LAUNCHER')$(has "$element" 'android:exported="true"')$(has "$element" 'tools:replace="android:exported,android:theme"')$(lacks "$element" 'android:process')"
element="$(activity_of "$release_manifest" .MainActivity)"
verdict app-old-activity-hidden "$(has "$element" 'android:exported="false"')$(has "$element" 'tools:node="removeAll"')$(lacks "$element" 'android.intent.category.LAUNCHER')"
# flutter run and the integration tests start the app through the launcher entry of the main manifest.
verdict app-test-builds-launch-flutter "$(has "$(activity_of "$app_manifest" .MainActivity)" 'android.intent.category.LAUNCHER')$(lacks "$app_manifest" 'GameActivity')"

verdict app-release-arm-only "$(has "$shipped" '"lib/x86/**", "lib/x86_64/**"')$(lacks "$shipped" 'lib/armeabi-v7a')$(lacks "$shipped" 'lib/arm64-v8a')"
verdict app-test-build-abis "$(has "$test_only" '"lib/armeabi-v7a/**", "lib/x86/**"')$(has "$app_gradle" '".godottest"')"
verdict app-pack-uncompressed "$(has "$(top_block "$app_gradle" '^android')" 'noCompress += "pck"')"
verdict app-name-and-icon "$(has "$app_manifest" 'android:label="Thumb Party${thumbLabelEnd}"')$(has "$app_manifest" 'android:icon="@mipmap/ic_launcher"')"

# The first picture: the game's paper color (the engine's start picture), no title bar.
verdict app-paper-first-picture "$(has "$(cat "$root/newgame/project.godot")" 'boot_splash/bg_color=Color(1, 0.9647059, 0.89411765, 1)')$(has "$theme" '<color name="game_paper">#FFF6E4</color>')$(has "$theme" 'parent="@android:style/Theme.Light.NoTitleBar.Fullscreen"')$(has "$theme" '"android:windowBackground">@color/game_paper<')$(has "$theme" '"android:windowSplashScreenBackground">@color/game_paper<')$(has "$(activity_of "$release_manifest" "$game")" 'android:theme="@style/GameTheme"')"

verdict app-id-suffix "$(has "$app_gradle" 'environmentVariable("THUMB_ID_SUFFIX")')$(has "$app_gradle" 'manifestPlaceholders["thumbLabelEnd"]')$(has "$app_gradle" 'it.name == "bundleRelease"')"
loose="$(grep -F '.godottest' <<<"$app_gradle" | grep -vF 'if (godotTest)')"
verdict app-plain-build-no-test-id "$(has "$app_gradle" '.godottest')${loose:+\".godottest\" outside the godotTest condition: $loose}"
verdict app-no-machine-settings "$(lacks "$(code "$phone/gradle.properties")" 'org.gradle.workers')$(lacks "$(code "$phone/gradle.properties")" 'org.gradle.daemon')$(lacks "$settings" 'isOffline')"

# ---- A release build that is already there: its merged manifest and the renaming map of R8. ----

built="$root/controller_app/build/app"
merged="$built/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml"
mapping="$built/outputs/mapping/release/mapping.txt"

if [ -f "$merged" ]; then
  xml="$(code "$merged")"
  element="$(activity_of "$xml" "$game")"
  verdict built-launcher-is-game "$(has "$element" 'android.intent.category.LAUNCHER')$(has "$element" 'android:exported="true"')$(has "$element" 'android:launchMode="singleTask"')$(lacks "$element" 'android:process')"
  launchers="$(grep -cF 'android.intent.category.LAUNCHER' <<<"$xml")"
  verdict built-one-launcher "$([ "$launchers" = 1 ] || echo "want 1 launcher entry, got $launchers; ")"
  element="$(activity_of "$xml" com.thumbparty.app.MainActivity)"
  verdict built-old-activity-hidden "$(has "$element" 'android:exported="false"')$(lacks "$element" 'android.intent.category.LAUNCHER')"
  verdict built-no-test-id "$(lacks "$xml" '.godottest')"
else
  echo "SKIP built manifest: no release build in controller_app/build"
fi

if [ -f "$mapping" ]; then
  # Class lines start a section; the engine looks these six Godot methods up by name.
  wrong="$(awk '
    { sub(/\r$/, "") }
    /^[^ #]/ {
      name = $1; to = $3; sub(/:$/, "", to)
      # R8 writes its own classes for lambdas ($$ExternalSynthetic...); no code of the engine can name those.
      ours = (name ~ /^org\.godotengine\./ || name ~ /^com\.thumbparty\.godothost\./) && name !~ /[$][$]ExternalSynthetic/
      if (ours && name != to) renamed++
      if (name == to && name == "org.godotengine.godot.Godot") godot = 1
      if (name == to && name == "com.thumbparty.godothost.GameActivity") activity = 1
      next
    }
    ours && / -> / && $2 ~ /^([0-9]+:[0-9]+:)?[^ ]*$/ {
      member = $2; sub(/\(.*/, "", member)
      if (member ~ /^(alert|getActivity|requestPermission|setWindowColor|onGodotSetupCompleted|onGodotMainLoopStarted)$/ &&
        $0 ~ /\(/ && $NF != member && !seen[member]++) methods = methods " " member "->" $NF
    }
    END {
      if (renamed) printf "%d classes renamed; ", renamed
      if (!godot) printf "org.godotengine.godot.Godot not kept; "
      if (!activity) printf "GameActivity not kept; "
      if (methods != "") printf "methods renamed:%s; ", methods
    }' "$mapping")"
  verdict built-keep-rules "$wrong"
else
  echo "SKIP built mapping: no release build in controller_app/build"
fi

exit "$bad"
