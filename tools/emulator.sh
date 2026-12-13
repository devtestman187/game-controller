#!/usr/bin/env bash
# Drives the phone app on an Android emulator (or a phone on adb) for checks:
# start the emulator, install with cleared data, connect to a TV app, list
# what's on screen, tap by name or position, take screenshots.
# Documented in docs/dev-tools.md.
#
#   tools/emulator.sh start [avd]          # boot (default AVD: m7_android12) and wait; an emulator already listed is used, not relaunched
#   tools/emulator.sh install [apk]        # clear data, install (builds the debug APK if missing), clear again
#   tools/emulator.sh install --build      # the same, rebuilding the debug APK first
#   tools/emulator.sh launch               # clear data and open the app on the Connect screen
#   tools/emulator.sh connect 10.0.2.2:45780 1234   # type the TV's address and code, wait until connected
#   tools/emulator.sh ui                   # the labelled things on screen, with their centres
#   tools/emulator.sh tap-name "Connect"   # tap the label exactly, else one containing it
#   tools/emulator.sh tap 1882 870         # tap at screen pixels (as in the screenshot)
#   tools/emulator.sh hold 828 596 2300    # touch and hold for 2300 ms
#   tools/emulator.sh text "hello"; tools/emulator.sh key enter|back|<keycode>
#   tools/emulator.sh shot out.png         # screenshot (pixels match tap coordinates)
#   tools/emulator.sh stop                 # shut the emulator down
#
# The app reconnects to the last TV it paired with, which may be someone's
# real TV app. So launch and install always clear its data first.
# From the emulator, the PC is 10.0.2.2. With several devices attached, set
# ANDROID_SERIAL. Exit code: 0 ok, 1 failed or timed out, 2 bad use.
set -u
export MSYS_NO_PATHCONV=1 # Git Bash: leave /sdcard/... paths alone

cd "$(dirname "$0")/.." || exit 2
root="$(pwd)"
app=com.thumbparty.app
# How many times connect taps and types the address before it gives up: the
# app can ignore a text that lands before it is ready (Nov 7, 2026).
address_tries=3

die() { echo "emulator: $1" >&2; exit "${2:-2}"; }
winpath() { if command -v cygpath > /dev/null 2>&1; then cygpath -w "$1"; else echo "$1"; fi; }

# The Android SDK: ANDROID_HOME, ANDROID_SDK_ROOT, or the usual place per OS.
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [ -z "$sdk" ]; then
  case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*) sdk="${LOCALAPPDATA:-}/Android/Sdk" ;;
    Darwin) sdk="$HOME/Library/Android/sdk" ;;
    *) sdk="$HOME/Android/Sdk" ;;
  esac
fi
sdk="${sdk//\\//}"
ext=""
[ -f "$sdk/platform-tools/adb.exe" ] && ext=".exe"
adb="$sdk/platform-tools/adb$ext"
emulator="$sdk/emulator/emulator$ext"
[ -f "$adb" ] || adb="$(command -v adb || true)" # else adb from the PATH
[ -n "$adb" ] || die "adb not found: set ANDROID_HOME to the Android SDK (docs/building.md)"

a() { "$adb" "$@"; }
device_ready() { [ "$(a shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" = "1" ]; }

# The screen's nodes, one per line, as uiautomator wrote them.
elements() {
  a shell uiautomator dump /sdcard/thumbparty-ui.xml > /dev/null 2>&1 || return 1
  a exec-out cat /sdcard/thumbparty-ui.xml | sed 's/></>\n</g'
}

# Every labelled node on screen: "label|class|x|y" (centre in screen pixels).
nodes() {
  elements |
    sed -nE 's/.*text="([^"]*)".*class="([^"]*)".*content-desc="([^"]*)".*bounds="\[([0-9]+),([0-9]+)\]\[([0-9]+),([0-9]+)\]".*/\1|\3|\2|\4|\5|\6|\7/p' |
    awk -F'|' '{ label = ($2 != "" ? $2 : $1); cls = $3; sub(/.*\./, "", cls);
                 if (label != "" || cls == "EditText") printf "%s|%s|%d|%d\n", label, cls, ($4 + $6) / 2, ($5 + $7) / 2 }'
}

# What the $1-th edit box shows now (the text Android's accessibility tree has
# for it): empty while nothing reached it.
edit_text() {
  elements | sed -nE 's/.* text="([^"]*)".*class="[^"]*EditText".*/\1/p' | sed -n "${1:-1}p"
}

# The centre "x y" of the node whose label matches $1 (or of the $2-th
# EditText when $1 is "EditText"). A label equal to $1 wins, and among equals
# a Button before any other kind; a label that only contains $1 is taken when
# nothing matches exactly (Nov 7, 2026: "Connect" found the title "Connect to
# a TV" before the Connect button).
find_node() {
  if [ "$1" = EditText ]; then
    nodes | awk -F'|' -v n="${2:-1}" '$2 == "EditText" { if (++i == n) { print $3, $4; exit } }'
  else
    nodes | awk -F'|' -v want="$1" '
      BEGIN { best = 0 }
      {
        if ($1 == want) score = ($2 == "Button" ? 4 : 3)
        else if (index($1, want) > 0) score = ($2 == "Button" ? 2 : 1)
        else score = 0
        if (score > best) { best = score; x = $3; y = $4 }
      }
      END { if (best > 0) print x, y }'
  fi
}

# Types $1 into the first box and checks the box shows it: a text that lands
# before the app is ready never reaches the field (Nov 7, 2026), so this taps
# and types again, a second apart, up to $address_tries times. 1 when the box
# never shows it.
type_address() {
  local address="$1" xy
  local try
  for ((try = 1; try <= address_tries; try++)); do
    xy="$(find_node EditText 1)"
    [ -n "$xy" ] || return 1
    a shell input tap $xy
    sleep 1
    a shell input text "$address"
    sleep 1
    case "$(edit_text 1)" in
      *"$address"*) return 0 ;;
    esac
  done
  return 1
}

wait_for() { # label, seconds
  for _ in $(seq 1 "$2"); do
    [ -n "$(find_node "$1")" ] && return 0
    sleep 1
  done
  return 1
}

clear_data() { a shell pm clear "$app" > /dev/null 2>&1 || true; }

case "${1:-}" in
  start)
    avd="${2:-m7_android12}"
    if a get-state > /dev/null 2>&1 && device_ready; then
      echo "A device is already running: $(a get-serialno | tr -d '\r')"
      exit 0
    fi
    # An emulator already listed is used as it is (no second launch). Its state is read first: `device` is ready;
    # only offline or unauthorized ones are listed and the launch is refused until a stop has cleared them.
    listing="$(timeout 20 "$adb" devices 2> /dev/null | tr -d '\r' | awk 'NR > 1 && $1 ~ /^emulator-/ && $2 != "" { print $1, $2 }')"
    serial="$(printf '%s\n' "$listing" | awk '$2 == "device" { print $1; exit }')"
    launched=0
    if [ -n "$serial" ]; then
      echo "Using the emulator already listed: $serial"
    elif [ -n "$listing" ]; then
      die "an emulator is listed but not ready ($(printf '%s\n' "$listing" | awk 'NR == 1 { print $1, $2 }')): run tools/emulator.sh stop first" 1
    else
      [ -f "$emulator" ] || die "emulator not found in $sdk/emulator (sdkmanager emulator)"
      emu_log="${TMPDIR:-/tmp}/thumbparty-emulator.log"
      # Headless, cold boot (Nov 6, 2026): on this PC the
      # emulator's window crashes at start whatever the GPU mode, and the AVD's
      # quick-boot snapshot predates its demo-video hardware changes. adb
      # screenshots work without a window. EMULATOR_FLAGS replaces these.
      # Dec 12: headless with `-gpu host` (the PC's GPU) works on emulator 37.3.10, and Impeller runs on it;
      # on the software modes Impeller crashed the emulator under the moving map. Without a usable GPU, set
      # EMULATOR_FLAGS="-no-window -gpu swangle_indirect -no-snapshot" (it replaces the flags) and run nights with EMU_NIGHT_IMPELLER=off.
      read -r -a flags <<< "${EMULATOR_FLAGS:--no-window -gpu host -no-snapshot}"
      # The wrapper writes the emulator's exit code to $emu_log.rc, so a launch that dies at once is seen
      # in seconds, not after the 3 minute wait (Dec 12).
      rm -f "$emu_log.rc"
      export EMU_RC_FILE="$emu_log.rc"
      (nohup bash -c '"$0" "$@"; echo $? > "$EMU_RC_FILE"' "$emulator" -avd "$avd" "${flags[@]}" -no-audio < /dev/null > "$emu_log" 2>&1 &)
      launched=1
      echo "Starting $avd (emulator output: $emu_log)..."
      # Poll adb every 2 s, up to 3 minutes, until an emulator is listed. Give up early only when the
      # emulator has exited (rc file written) and adb lists none.
      # Only `emulator-* device` counts (an `offline` one is not ready); the serial found is kept for the boot loop.
      listed=0
      for _ in $(seq 1 90); do
        serial="$(timeout 20 "$adb" devices 2> /dev/null | tr -d '\r' | awk 'NR > 1 && $1 ~ /^emulator-/ && $2 == "device" { print $1; exit }')"
        if [ -n "$serial" ]; then
          listed=1
          break
        fi
        if [ -f "$emu_log.rc" ]; then
          last_line="$(grep -v '^[[:space:]]*$' "$emu_log" | tail -n 1)"
          die "the emulator exited (code $(tr -d '\r\n ' < "$emu_log.rc")) before booting; last log line: $last_line (see $emu_log)" 1
        fi
        sleep 2
      done
      [ "$listed" = 1 ] || die "the emulator didn't come up in 3 minutes (see $emu_log)" 1
    fi
    for _ in $(seq 1 180); do
      if [ "$(a -s "$serial" shell getprop sys.boot_completed 2> /dev/null | tr -d '\r')" = "1" ]; then
        echo "Booted: $serial ($(a -s "$serial" shell wm size | tr -d '\r' | sed 's/.*: //'))"
        exit 0
      fi
      # The launched emulator exited (rc file written) and is no longer listed as ready: stop waiting now.
      # The rc file alone is not enough: an early exit of the launcher with the emulator still up keeps booting.
      if [ "$launched" = 1 ] && [ -f "$emu_log.rc" ] &&
        [ -z "$(timeout 20 "$adb" devices 2> /dev/null | tr -d '\r' | awk -v s="$serial" '$1 == s && $2 == "device"')" ]; then
        last_line="$(grep -v '^[[:space:]]*$' "$emu_log" | tail -n 1)"
        die "the emulator exited (code $(tr -d '\r\n ' < "$emu_log.rc")) while booting; last log line: $last_line (see $emu_log)" 1
      fi
      sleep 2
    done
    die "didn't finish booting in 6 minutes" 1
    ;;
  stop)
    # "emu kill" returns at once and adb keeps listing the device for a while: wait until the serial drops.
    # Decide from the `adb devices` listing (get-state fails when several are listed and no serial is set).
    listing="$(timeout 20 "$adb" devices 2> /dev/null | tr -d '\r' | awk 'NR > 1 && $1 ~ /^emulator-/ && $2 ~ /^(device|offline|unauthorized)$/ { print $1 }')"
    if [ -n "${ANDROID_SERIAL:-}" ]; then
      case "$ANDROID_SERIAL" in
        emulator-*) ;;
        *) die "ANDROID_SERIAL=$ANDROID_SERIAL is not an emulator: stop only stops emulators" 2 ;;
      esac
      serial="$ANDROID_SERIAL"
      printf '%s\n' "$listing" | grep -qx -- "$serial" && listed_count=1 || listed_count=0
    else
      listed_count="$(printf '%s' "$listing" | grep -c .)"
      serial="$listing"
    fi
    if [ "$listed_count" = 0 ]; then
      echo "No emulator is running."
      exit 0
    fi
    if [ "$listed_count" -gt 1 ]; then
      die "several devices are listed ($(printf '%s' "$listing" | tr '\n' ' ')): set ANDROID_SERIAL to the one to stop" 1
    fi
    [ -n "$serial" ] || die "no serial to stop" 1
    stop_secs="${EMULATOR_STOP_SECS:-45}"
    "$adb" -s "$serial" emu kill > /dev/null 2>&1 || true
    for ((i = 0; i < stop_secs; i++)); do
      if ! timeout 20 "$adb" devices 2> /dev/null | tr -d '\r' | grep -q "^$serial[[:space:]]"; then
        echo "Stopped $serial."
        exit 0
      fi
      sleep 1
    done
    die "$serial still listed $stop_secs s after emu kill" 1
    ;;
  install)
    build=0
    if [ "${2:-}" = --build ]; then
      build=1
      shift
    fi
    apk="${2:-$root/controller_app/build/app/outputs/flutter-apk/app-debug.apk}"
    if [ -z "${2:-}" ] && { [ $build = 1 ] || [ ! -f "$apk" ]; }; then
      echo "Building the debug APK..."
      (cd "$root/controller_app" && flutter build apk --debug) || die "build failed" 1
    fi
    [ -f "$apk" ] || die "no APK at $apk"
    clear_data
    a install -r "$(winpath "$apk")" | tr -d '\r' | tail -1
    clear_data
    echo "Installed, with no saved TV."
    ;;
  launch)
    clear_data
    a shell monkey -p "$app" -c android.intent.category.LAUNCHER 1 > /dev/null 2>&1
    echo "Opened with cleared data. Waiting for the Connect screen..."
    wait_for "Connect to a TV" 60 && echo "Ready." || die "the Connect screen didn't show (try: tools/emulator.sh shot x.png)" 1
    ;;
  connect)
    address="${2:-}"
    code="${3:-}"
    [ -n "$address" ] && [ -n "$code" ] || die "usage: connect <host:port> <code>"
    [ -n "$(find_node EditText 1)" ] || die "no address box on screen: run 'tools/emulator.sh launch' first" 1
    type_address "$address" ||
      die "the address box doesn't show $address after $address_tries tries (see: tools/emulator.sh ui)" 1
    # The button, not Enter: the exact label (Nov 7, 2026, find_node's rule).
    xy="$(find_node Connect)"
    [ -n "$xy" ] || die "no Connect button on screen (see: tools/emulator.sh ui)" 1
    a shell input tap $xy
    echo "Connecting to $address..."
    if wait_for "Enter the code" 20; then
      sleep 1
      # The code screen's box is the first EditText on it: tap it before typing,
      # or the code goes nowhere (found on the emulator, Nov 7, 2026).
      xy="$(find_node EditText 1)"
      [ -n "$xy" ] || die "no code box on screen (see: tools/emulator.sh ui)" 1
      a shell input tap $xy
      sleep 1
      a shell input text "$code"
      a shell input keyevent 66
    else
      die "the code screen didn't show after Connect: is the TV app on at $address? (see: tools/emulator.sh ui)" 1
    fi
    # Connected: the controller screen's player badge (P1, P2...) shows.
    for _ in $(seq 1 30); do
      badge="$(nodes | awk -F'|' '$1 ~ /^You are player [0-9]+/ || $1 ~ /^P[0-9]+$/ { print $1; exit }')"
      if [ -n "$badge" ]; then
        echo "Connected ($badge)."
        exit 0
      fi
      sleep 1
    done
    die "not connected after 30 s (wrong code? see: tools/emulator.sh ui)" 1
    ;;
  ui)
    nodes | awk -F'|' '{ printf "%-40s %-16s %5d %5d\n", substr($1, 1, 40), $2, $3, $4 }' ||
      die "couldn't read the screen" 1
    ;;
  tap-name)
    [ -n "${2:-}" ] || die "usage: tap-name <label>"
    xy="$(find_node "$2")"
    [ -n "$xy" ] || die "nothing labelled '$2' on screen (see: tools/emulator.sh ui)" 1
    a shell input tap $xy
    echo "tapped '$2' at $xy"
    ;;
  tap) [ $# -ge 3 ] || die "usage: tap <x> <y>"; a shell input tap "$2" "$3" ;;
  hold) [ $# -ge 4 ] || die "usage: hold <x> <y> <ms>"; a shell input swipe "$2" "$3" "$2" "$3" "$4" ;;
  text) [ -n "${2:-}" ] || die "usage: text <text>"; a shell input text "$2" ;;
  key)
    case "${2:-}" in
      enter) code=66 ;; back) code=4 ;; home) code=3 ;; "") die "usage: key enter|back|home|<keycode>" ;; *) code="$2" ;;
    esac
    a shell input keyevent "$code"
    ;;
  shot)
    [ -n "${2:-}" ] || die "usage: shot <file.png>"
    a exec-out screencap -p > "$2" || die "screenshot failed" 1
    echo "saved $2"
    ;;
  *)
    sed -n '2,24p' "$0" | grep '^#' | sed 's/^# \{0,1\}//'
    [ -z "${1:-}" ] && exit 0 || exit 2
    ;;
esac
