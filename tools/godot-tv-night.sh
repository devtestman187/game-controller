#!/usr/bin/env bash
# The TV Godot night: one whole City Rush night with five fake phones on a real device, with the real Godot map home
# attached (tv_test_app/integration_test/godot_night_tv_test.dart). The device is named only by ANDROID_SERIAL; the
# serial is never printed or kept (it is replaced by <device> in the kept logs).
#
#   ANDROID_SERIAL=<device> bash tools/godot-tv-night.sh <pack.pck> [night|pools|off|day]
#   bash tools/godot-tv-night.sh --self-test
#
#   <pack.pck>  the Godot test pack (becomes GODOT_TEST_PCK for the Gradle build)
#   look        the Godot look (GODOT_LOOK; default night): night = 2 lights per mesh and headlights off, pools = lamp
#               pools, off = lights off, day = the day board
#   --self-test reads canned logs through the verdict function (no adb, flutter or device), then stops
#
# The night runs as a profile build (`flutter drive --profile`, driver tv_test_app/test_driver/integration_test.dart): a
# debug build is about 225 MB with a 96 MB kernel blob, which fails INSTALL_FAILED_INSUFFICIENT_STORAGE on the TV, and
# its Flutter timings are wrong. The Godot library is the same Maven artifact in every build mode.
# The godotTest build is 32-bit only (the app's gradle block drops the other ABIs). `flutter drive` has no ABI switch of
# its own: it builds for the device's primary ABI, so the device must report armeabi-v7a, which this script checks first.
# GODOT_TV_NIGHT_CAP_SECS is the hard cap for the whole run (default 900). Every adb call has its own 30 s limit. The
# logs live under tv_test_app/build/tvnight/ (untracked, overwritten each run): tvnight.log (the test output) and
# logcat.txt (the device log of the run, captured with its own 30 s limit).
# Prints the `GODOT NIGHT` lines, then PASS godot tv night (<s>s) or FAIL godot tv night: <reason>.
# Exit code: 0 pass, 1 fail, 2 bad use.
set -euo pipefail
export MSYS_NO_PATHCONV=1

cd "$(dirname "$0")/.."
cap="${GODOT_TV_NIGHT_CAP_SECS:-900}"
out_dir=tv_test_app/build/tvnight
log="$out_dir/tvnight.log"
logcat="$out_dir/logcat.txt"
test_file=integration_test/godot_night_tv_test.dart
adb_secs=30
adb_t() { timeout "$adb_secs" adb "$@"; }

# verdict <logfile> <exit code>: prints PASS, or FAIL <first reason that fits>; returns 0 only for PASS.
verdict() {
  local f="$1" code="$2"
  if [ "$code" = 0 ] && grep -Eq 'GODOT NIGHT done crown .+ visits [1-9][0-9]*' "$f" && grep -Eq 'All tests passed[.!]' "$f"; then
    echo PASS
    return 0
  fi
  if [ "$code" = 124 ]; then echo "FAIL cap reached"
  elif grep -q 'A crash report has been written to' "$f"; then echo "FAIL flutter tool crash"
  elif grep -q 'GODOT NIGHT skipped' "$f"; then echo "FAIL test skipped (GODOT_HOST was not on)"
  elif grep -Eq 'GODOT NIGHT done crown .+ visits 0' "$f"; then echo "FAIL no Godot visit"
  elif grep -Eq 'BUILD FAILED|Gradle task .* failed' "$f"; then echo "FAIL build failed"
  elif grep -Eq 'Failure \[INSTALL_FAILED_' "$f"; then
    local word
    word="$(grep -Eo 'Failure \[INSTALL_FAILED_[A-Z_]+' "$f" | head -n 1)"
    echo "FAIL install failed (${word#Failure [})"
  elif ! grep -Eq 'GODOT NIGHT done crown .+ visits [0-9]+' "$f"; then echo "FAIL no done line"
  else echo "FAIL tests failed"
  fi
  return 1
}

# tool_path <path>: the path as the Windows tools (Gradle, Java) read it: cygpath -m when cygpath exists, else unchanged.
tool_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -m "$1" 2>/dev/null || printf '%s\n' "$1"
  else
    printf '%s\n' "$1"
  fi
}

self_test() {
  local d="$out_dir/selftest" bad=0
  mkdir -p "$d"
  local ready='GODOT NIGHT ready 2300 ms after launch' visit='GODOT NIGHT visit 1 switch 410 ms godot 380 ms'
  local done3='GODOT NIGHT done crown seat 2 visits 5' done0='GODOT NIGHT done crown seat 2 visits 0'
  local ok='00:30 +1: All tests passed!'
  printf '%s\n%s\n%s\n%s\n' "$ready" "$visit" "$done3" "$ok" >"$d/pass"
  printf '%s\n%s\n%s\n%s\n' "$ready" "$visit" "$done3" '00:30 +1: All tests passed.' >"$d/pass-driver"
  printf '%s\n%s\n' "$ready" 'Failure [INSTALL_FAILED_INSUFFICIENT_STORAGE]' >"$d/install"
  printf '%s\n%s\n%s\n' "$ready" "$visit" "$done3" >"$d/cap"
  printf '%s\n%s\nA crash report has been written to x\n' "$ready" "$done3" >"$d/crash"
  printf '%s\n%s\n' 'GODOT NIGHT skipped: GODOT_HOST is not on' "$ok" >"$d/skipped"
  printf '%s\n%s\n%s\n' "$ready" "$visit" "$ok" >"$d/nodone"
  printf '%s\n%s\n%s\n%s\n' "$ready" 'Execution failed for task '"'"':godot_host:checkGodotPack'"'"'.' \
    'Gradle task assembleDebug failed' 'BUILD FAILED in 12s' >"$d/build"
  printf '%s\n%s\n%s\n' "$ready" "$done0" "$ok" >"$d/novisit"
  printf '%s\n%s\n00:30 +0 -1: Some tests failed.\n' "$ready" "$done3" >"$d/failed"
  # case name | log | exit code | expected verdict.
  local c name file code want got
  for c in "pass|pass|0|PASS" "pass-driver-line|pass-driver|0|PASS" "cap-reached|cap|124|FAIL cap reached" \
    "crash-report|crash|1|FAIL flutter tool crash" \
    "skipped|skipped|0|FAIL test skipped (GODOT_HOST was not on)" "no-done-line|nodone|0|FAIL no done line" \
    "no-visit|novisit|0|FAIL no Godot visit" "tests-failed|failed|1|FAIL tests failed" \
    "all-lines-but-exit-1|pass|1|FAIL tests failed" "build-failed|build|1|FAIL build failed" \
    "install-failed|install|1|FAIL install failed (INSTALL_FAILED_INSUFFICIENT_STORAGE)"; do
    IFS='|' read -r name file code want <<<"$c"
    got="$(verdict "$d/$file" "$code" || true)"
    if [ "$got" = "$want" ]; then echo "PASS self-test $name"; else echo "FAIL self-test $name (got: $got)"; bad=1; fi
  done
  # tool_path: a Git Bash path becomes a Windows mixed path when cygpath exists; without cygpath it is unchanged.
  got="$(tool_path /e/x/y.pck)"
  if command -v cygpath >/dev/null 2>&1; then want=E:/x/y.pck; else want=/e/x/y.pck; fi
  if [ "$got" = "$want" ]; then echo "PASS self-test pack-path-with-cygpath"; else echo "FAIL self-test pack-path-with-cygpath (got: $got)"; bad=1; fi
  got="$(PATH=/nonexistent tool_path /e/x/y.pck)"
  if [ "$got" = /e/x/y.pck ]; then echo "PASS self-test pack-path-no-cygpath"; else echo "FAIL self-test pack-path-no-cygpath (got: $got)"; bad=1; fi
  return "$bad"
}

if [ "${1:-}" = --self-test ]; then
  self_test
  exit $?
fi

# Bad use first (exit 2), before any adb or flutter step.
[ -n "${ANDROID_SERIAL:-}" ] || { echo "ANDROID_SERIAL must name the device" >&2; exit 2; }
[ $# -ge 1 ] || { echo "usage: godot-tv-night.sh <pack.pck> [night|pools|off|day]" >&2; exit 2; }
pack="$1"
look="${2:-night}"
case "$look" in
  night | pools | off | day) ;;
  *) echo "look must be night, pools, off or day (got: $look)" >&2; exit 2 ;;
esac

start=$SECONDS
fail() { echo "FAIL godot tv night: $1"; exit 1; }
[ -f "$pack" ] || fail "pack missing"
pack_abs="$(tool_path "$(cd "$(dirname "$pack")" && pwd)/$(basename "$pack")")"
serial="$ANDROID_SERIAL"
mkdir -p "$out_dir"

scrub() { # <file>: replaces the device serial with <device> in a kept log
  local f="$1"
  awk -v s="$serial" '{ while ((i = index($0, s)) > 0) $0 = substr($0, 1, i - 1) "<device>" substr($0, i + length(s)); print }' \
    "$f" >"$f.tmp" && mv "$f.tmp" "$f"
}

state="$(adb_t -s "$serial" get-state 2>/dev/null | tr -d '\r' | head -n 1 || true)"
[ "$state" = device ] || fail "device not ready (get-state: ${state:-no answer})"
abi="$(adb_t -s "$serial" shell getprop ro.product.cpu.abi 2>/dev/null | tr -d '\r' | head -n 1 || true)"
case "$abi" in
  armeabi*) ;;
  *) fail "device is not 32-bit (primary ABI: ${abi:-unknown}); the godotTest build is android-arm only" ;;
esac
adb_t -s "$serial" logcat -c >/dev/null 2>&1 || true

left=$((cap - (SECONDS - start)))
[ "$left" -gt 0 ] || fail "cap reached"
export GODOT_TEST=true GODOT_TEST_PCK="$pack_abs"
set +e
(cd tv_test_app && timeout "$left" flutter drive --profile --driver=test_driver/integration_test.dart \
  --target=integration_test/godot_night_tv_test.dart -d "$serial" \
  --dart-define=GODOT_TEST=true --dart-define=GODOT_HOST=true "--dart-define=GODOT_LOOK=$look") >"$log" 2>&1
code=$?
set -e
timeout "$adb_secs" adb -s "$serial" logcat -d >"$logcat" 2>/dev/null || true
scrub "$log"
scrub "$logcat"
grep 'GODOT NIGHT' "$log" || true
result="$(verdict "$log" "$code" || true)"
if [ "$result" = PASS ]; then
  echo "PASS godot tv night ($((SECONDS - start))s)"
  exit 0
fi
fail "${result#FAIL } (log $log)"
