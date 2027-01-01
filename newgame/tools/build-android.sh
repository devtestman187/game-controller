#!/usr/bin/env bash
# Test apk of the new game for an Android TV or tablet: exports the pack from newgame/ and builds the profile apk that
# runs it (tv_test_app's gated Godot test path). Its id suffix .step0 and label "TP step0" are from the game's first
# trial; they keep it beside the real app on a device. Installs nothing, calls no adb, and builds offline.
#
# Usage: newgame/tools/build-android.sh <armeabi-v7a|arm64-v8a>
#        newgame/tools/build-android.sh --check <apk> <armeabi-v7a|arm64-v8a>
# GODOT is the Godot console program (required to build). STEP0_LIMIT_S is the overall limit (default 900).
set -euo pipefail

usage() { echo "usage: build-android.sh <armeabi-v7a|arm64-v8a> | --check <apk> <abi>" >&2; exit 2; }
fail() { echo "FAIL step0 apk: $1"; exit 1; }

repo="$(cd "$(dirname "$0")/../.." && pwd)"
app="$repo/tv_test_app"
out="$repo/newgame/build/step0"
max_bytes=$((150 * 1000 * 1000))

win_path() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s\n' "$1"; fi; }

find_aapt() {
  local sdk found
  sdk="$(sed -n 's/^sdk\.dir=//p' "$app/android/local.properties" | tr -d '\r' | sed 's/\\\\/\//g; s/\\:/:/g')"
  found="$(ls -1 "$sdk"/build-tools/*/aapt "$sdk"/build-tools/*/aapt.exe 2>/dev/null | sort -V | tail -n 1)"
  [ -n "$found" ] || fail "aapt not found in the Android SDK"
  printf '%s\n' "$found"
}

# Fails unless the apk is a step 0 test apk for exactly this CPU type.
check_apk() { # <apk> <abi>
  local apk="$1" abi="$2" aapt badging pkg libs abis exported size bad=0
  [ -f "$apk" ] || fail "apk missing: $apk"
  aapt="$(find_aapt)"
  badging="$("$aapt" dump badging "$(win_path "$apk")" | tr -d '\r')"
  pkg="$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<<"$badging")"
  case "$pkg" in *.step0) ;; *) echo "bad id: $pkg"; bad=1 ;; esac
  grep -qx "application-label:'TP step0'" <<<"$badging" || { echo "bad label"; bad=1; }
  grep -q "uses-permission: name='android.permission.INTERNET'" <<<"$badging" || { echo "no INTERNET permission"; bad=1; }
  libs="$("$aapt" list "$(win_path "$apk")" | tr -d '\r' | grep '^lib/' | sort)"
  abis="$(cut -d/ -f2 <<<"$libs" | sort -u | tr '\n' ' ')"
  [ "$abis" = "$abi " ] || { echo "bad CPU types: $abis"; bad=1; }
  grep -qx "lib/$abi/libgodot_android.so" <<<"$libs" || { echo "no Godot library"; bad=1; }
  "$aapt" list "$(win_path "$apk")" | tr -d '\r' | grep -qx 'assets/godot-test.pck' || { echo "no pack"; bad=1; }
  # aapt may list exported before or after the name, so judge each element as a whole.
  exported="$("$aapt" dump xmltree "$(win_path "$apk")" AndroidManifest.xml | tr -d '\r' | awk '
    function done_element() { if (mine && open) print "yes" }
    /E: / { done_element(); mine = 0; open = 0 }
    /A: android:name.*"com\.thumbparty\.godothost\.TestGodotActivity"/ { mine = 1 }
    /A: android:exported/ && /0xffffffff/ { open = 1 }
    END { done_element() }')"
  [ -n "$exported" ] || { echo "test activity not startable from outside"; bad=1; }
  size="$(wc -c <"$apk" | tr -d ' ')"
  [ "$size" -lt "$max_bytes" ] || { echo "over 150 MB: $size"; bad=1; }
  [ "$bad" = 0 ] || fail "check failed: $apk"
  echo "id $pkg"
  echo "libraries:"
  echo "$libs"
  echo "PASS step0 apk check: $apk ($size bytes)"
}

if [ "${1:-}" = --check ]; then
  [ $# = 3 ] || usage
  check_apk "$2" "$3"
  exit 0
fi

[ $# = 1 ] || usage
abi="$1"
case "$abi" in
  armeabi-v7a) platform=android-arm ;;
  arm64-v8a) platform=android-arm64 ;;
  *) usage ;;
esac
# One overall time limit for the whole build.
if [ -z "${STEP0_TIMED:-}" ]; then
  STEP0_TIMED=1 exec timeout "${STEP0_LIMIT_S:-900}" bash "$0" "$abi"
fi
[ -n "${GODOT:-}" ] && [ -f "$GODOT" ] || fail "GODOT must name the Godot console program"

mkdir -p "$out"
# Godot must not import the build outputs as project files.
: >"$repo/newgame/build/.gdignore"
pack="$out/newgame.pck"
rm -f "$pack"
timeout 120 "$GODOT" --headless --path "$(win_path "$repo/newgame")" --log-file "$(win_path "$out/import.log")" --import \
  || fail "pack import failed (log $out/import.log)"
timeout 120 "$GODOT" --headless --path "$(win_path "$repo/newgame")" --log-file "$(win_path "$out/export.log")" \
  --export-pack Android "$(win_path "$pack")" || fail "pack export failed (log $out/export.log)"
[ -s "$pack" ] || fail "no pack written (log $out/export.log)"

export GODOT_TEST=true STEP0=true STEP0_ABI="$abi"
GODOT_TEST_PCK="$(win_path "$pack")"
export GODOT_TEST_PCK
(cd "$app" && flutter pub get --offline) || fail "offline pub get failed"
(cd "$app" && flutter build apk --profile --no-pub --target-platform "$platform" --dart-define=GODOT_TEST=true) \
  || fail "build failed"

apk="$out/thumbparty-step0-$abi.apk"
cp "$app/build/app/outputs/flutter-apk/app-profile.apk" "$apk"
check_apk "$apk" "$abi"
echo "apk: $apk"
echo "size: $(wc -c <"$apk" | tr -d ' ') bytes"
echo "pack sha256: $(sha256sum "$pack" | cut -d' ' -f1)"
