#!/usr/bin/env bash
# Checks, by reading the sources of packages/godot_host/android, the rules every app that starts the new game gets
# from that module: its game activity, the keep rules and the game pack. No build, no device, no network.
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
  sed -e 's/\r$//' -e '/<!--/,/-->/d' -e '/^[[:space:]]*\/\//d' -e '/^[[:space:]]*\/\*/d' \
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

exit "$bad"
