#!/usr/bin/env bash
# The emulator night: the real TV app boots on the Android emulator, then the systest five-game
# City Rush night is drawn by the Android engine (tv_test_app/integration_test/city_night_emu_test.dart).
# The phones are fake WebSocket clients of a host on the device itself (localhost); no real phones, home
# network or controller app. It leaves the emulator running after a PASS (a FAIL stops only an emulator this run started).
#
# Run it from the Bash tool in the background or from a terminal (the old flutter crash came from temp/AppData
# writes, ended by the app's own temp folder). From a PowerShell terminal:
#   & 'C:\Program Files\Git\bin\bash.exe' tools/emu-night.sh
#
#   tools/emu-night.sh [--avd NAME] [--phone-host] [--self-test]
#
#   --avd NAME    the AVD to start when no emulator is running (default m8_pixel_tablet;
#                 m7_android12 with --phone-host)
#   --phone-host  the phone-host night: controller_app/integration_test (both device files) on the
#                 phone AVD, instead of the TV night. PASS needs exit 0 and the log lines
#                 'EMU PHONE first stop', 'EMU LATCH ok' and 'All tests passed!'.
#   --self-test   read canned logs through the verdict function (no adb, flutter or emulator), then stop
#                 (with --phone-host: the phone-host verdict cases instead)
#
# EMU_NIGHT_CAP_SECS is the hard cap for the whole run: default 420 (twice the measured cold time of
# 210 s) for the TV night; default 600 with --phone-host (measured phone-host runs took 83-113 s with a
# warm Gradle; a build after a clean is not yet timed). EMU_NIGHT_TEST_FILE names the test file (default:
# the real one; the tools test points it elsewhere).
# Every adb call has its own limit, EMU_NIGHT_ADB_SECS (default 30 s; the test points it at 2 s). The steps
# before the test are limited by EMU_NIGHT_OVERALL_SECS (default 570 = 150 s per set + 300 s per emulator +
# 120 s margin), and the test gets what is left of that or of the cap, whichever is less. Before the test set,
# adb get-state must say "device", else FAIL names the serial. A FAIL stops only the emulator this run started
# (ANDROID_SERIAL, 60 s limit).
# Logs and the self-test's canned logs live under tv_test_app/build/emu/ (controller_app/build/emu/ with
# --phone-host; untracked, overwritten each run). EMU_NIGHT_LOG_DIR names another folder (the tools tests use it).
# EMU_NIGHT_IMPELLER=on|off (default on): off runs flutter test with --no-enable-impeller (the older Skia renderer).
# For the emulator's software modes (the fallback, not the default): Impeller on their software graphics killed the
# emulator under the moving City Rush map (Dec 12). Results with it off say nothing about Impeller, which Android
# ships; a real device must run the build.
# Off adds ", impeller off" to the PASS line and " (impeller off)" to FAIL lines. Any other value exits 2.
# Prints PASS emulator night (<s>s, <serial>) or FAIL emulator night: <reason> (log <path>). Never SKIP.
# Exit code: 0 pass, 1 fail, 2 bad use.
set -euo pipefail
export MSYS_NO_PATHCONV=1

cd "$(dirname "$0")/.."
cap="${EMU_NIGHT_CAP_SECS:-420}"
test_file="${EMU_NIGHT_TEST_FILE:-tv_test_app/integration_test/city_night_emu_test.dart}"
emu_dir="${EMU_NIGHT_LOG_DIR:-tv_test_app/build/emu}"
log="$emu_dir/emu-night.log"
adb_secs="${EMU_NIGHT_ADB_SECS:-30}" # one limit per adb call (install and wait-for-device would take 180; none here)
overall="${EMU_NIGHT_OVERALL_SECS:-570}" # 150 s per set + 300 s per emulator + 120 s margin
adb_t() { timeout "$adb_secs" adb "$@"; }
# EMU_NIGHT_IMPELLER (Dec 12): on (default) changes nothing; off adds --no-enable-impeller to flutter test. Checked
# here, before any adb or emulator step, so a bad value exits 2 at once.
impeller="${EMU_NIGHT_IMPELLER:-on}"
case "$impeller" in
  on | off) ;;
  *) echo "EMU_NIGHT_IMPELLER must be on or off (got: $impeller)" >&2; exit 2 ;;
esac
impeller_pass="" impeller_fail=""
if [ "$impeller" = off ]; then impeller_pass=", impeller off"; impeller_fail=" (impeller off)"; fi

# verdict <logfile> <exit code>: prints PASS, or FAIL <first reason that fits>; returns 0 only for PASS.
verdict() {
  local f="$1" code="$2"
  if [ "$phone" = 1 ]; then verdict_phone "$f" "$code"; return; fi
  if [ "$code" = 0 ] && grep -q 'EMU BOOT home screen' "$f" &&
    grep -Eq 'EMU NIGHT crown .+ after 5 games' "$f" && grep -q 'All tests passed!' "$f"; then
    echo PASS
    return 0
  fi
  if [ "$code" = 124 ]; then echo "FAIL cap reached"
  elif grep -q 'A crash report has been written to' "$f"; then echo "FAIL flutter tool crash"
  elif ! grep -q 'EMU BOOT home screen' "$f"; then echo "FAIL no boot line"
  elif ! grep -Eq 'EMU NIGHT crown .+ after 5 games' "$f"; then echo "FAIL no crown line"
  else echo "FAIL tests failed"
  fi
  return 1
}

# verdict_phone <logfile> <exit code>: the --phone-host verdict; same shape as verdict, own lines and reasons.
verdict_phone() {
  local f="$1" code="$2"
  if [ "$code" = 0 ] && grep -q 'EMU PHONE first stop' "$f" && grep -q 'EMU LATCH ok' "$f" &&
    grep -q 'All tests passed!' "$f"; then
    echo PASS
    return 0
  fi
  if [ "$code" = 124 ]; then echo "FAIL cap reached"
  elif grep -q 'A crash report has been written to' "$f"; then echo "FAIL flutter tool crash"
  elif ! grep -q 'EMU PHONE first stop' "$f"; then echo "FAIL no first stop line"
  elif ! grep -q 'EMU LATCH ok' "$f"; then echo "FAIL no latch line"
  else echo "FAIL tests failed"
  fi
  return 1
}

# uninstall_ok <adb uninstall output>: Success, or DELETE_FAILED_INTERNAL_ERROR (the app is absent on this image).
uninstall_ok() {
  case "$1" in
    *Success* | *DELETE_FAILED_INTERNAL_ERROR*) return 0 ;;
    *) return 1 ;;
  esac
}

self_test() {
  local d="$emu_dir/selftest" bad=0
  mkdir -p "$d"
  local boot='EMU BOOT home screen' crown='EMU NIGHT crown seat 2 after 5 games' ok='00:30 +1: All tests passed!'
  printf '%s\n%s\n%s\n' "$boot" "$crown" "$ok" >"$d/pass"
  printf '%s\n%s\n' "$boot" "$crown" >"$d/cap"
  printf '%s\n%s\nA crash report has been written to x\n' "$boot" "$crown" >"$d/crash"
  printf '%s\n%s\n' "$crown" "$ok" >"$d/noboot"
  printf '%s\n%s\n' "$boot" "$ok" >"$d/nocrown"
  printf '%s\n%s\n00:30 +0 -1: Some tests failed.\n' "$boot" "$crown" >"$d/failed"
  # case name | log | exit code | expected verdict. (No device is not a log case: it is checked in the tools test.)
  local c name file code want got
  for c in "pass|pass|0|PASS" "cap-reached|cap|124|FAIL cap reached" "crash-report|crash|1|FAIL flutter tool crash" \
    "no-boot-line|noboot|0|FAIL no boot line" "no-crown-line|nocrown|0|FAIL no crown line" \
    "tests-failed|failed|1|FAIL tests failed" "all-lines-but-exit-1|pass|1|FAIL tests failed"; do
    IFS='|' read -r name file code want <<<"$c"
    got="$(verdict "$d/$file" "$code" || true)"
    if [ "$got" = "$want" ]; then echo "PASS self-test $name"; else echo "FAIL self-test $name (got: $got)"; bad=1; fi
  done
  return "$bad"
}

# self_test_phone: the --phone-host verdict cases on canned logs (same shape as self_test).
self_test_phone() {
  local d="$emu_dir/selftest" bad=0
  mkdir -p "$d"
  local first='EMU PHONE first stop' latch='EMU LATCH ok L1 L2 L3 L4' ok='00:30 +1: All tests passed!'
  printf '%s\n%s\n%s\n' "$first" "$latch" "$ok" >"$d/pass"
  printf '%s\n%s\n' "$first" "$latch" >"$d/cap"
  printf '%s\n%s\nA crash report has been written to x\n' "$first" "$latch" >"$d/crash"
  printf '%s\n%s\n' "$latch" "$ok" >"$d/nofirst"
  printf '%s\n%s\n' "$first" "$ok" >"$d/nolatch"
  printf '%s\n%s\n00:30 +0 -1: Some tests failed.\n' "$first" "$latch" >"$d/failed"
  # case name | log | exit code | expected verdict.
  local c name file code want got
  for c in "pass|pass|0|PASS" "cap-reached|cap|124|FAIL cap reached" "crash-report|crash|1|FAIL flutter tool crash" \
    "no-first-stop-line|nofirst|0|FAIL no first stop line" "no-latch-line|nolatch|0|FAIL no latch line" \
    "tests-failed|failed|1|FAIL tests failed" "all-lines-but-exit-1|pass|1|FAIL tests failed"; do
    IFS='|' read -r name file code want <<<"$c"
    got="$(verdict "$d/$file" "$code" || true)"
    if [ "$got" = "$want" ]; then echo "PASS self-test $name"; else echo "FAIL self-test $name (got: $got)"; bad=1; fi
  done
  # uninstall_ok cases: case name | canned adb output | expected (ok or fail).
  local u uname out want_u got_u
  for u in "uninstall-success|Success|ok" "uninstall-absent-app|Failure [DELETE_FAILED_INTERNAL_ERROR]|ok" \
    "uninstall-device-offline|adb.exe: device offline|fail" "uninstall-empty||fail"; do
    IFS='|' read -r uname out want_u <<<"$u"
    if uninstall_ok "$out"; then got_u=ok; else got_u=fail; fi
    if [ "$got_u" = "$want_u" ]; then echo "PASS self-test $uname"; else echo "FAIL self-test $uname (got: $got_u)"; bad=1; fi
  done
  return "$bad"
}

avd=m8_pixel_tablet
avd_set=0
phone=0
selftest=0
while [ $# -gt 0 ]; do
  case "$1" in
    --avd) [ $# -ge 2 ] || { echo "--avd needs a name" >&2; exit 2; }; avd="$2"; avd_set=1; shift ;;
    --phone-host) phone=1 ;;
    --self-test) selftest=1 ;;
    -h | --help) sed -n '2,28p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
  shift
done
if [ "$phone" = 1 ]; then # the phone-host mode: its own AVD, cap, emu folder, test target and run folder
  [ "$avd_set" = 1 ] || avd=m7_android12
  [ -n "${EMU_NIGHT_CAP_SECS:-}" ] || cap=600
  emu_dir="${EMU_NIGHT_LOG_DIR:-controller_app/build/emu}"
  log="$emu_dir/emu-night.log"
  test_file="${EMU_NIGHT_TEST_FILE:-controller_app/integration_test/}"
  run_dir=controller_app
  run_target="${test_file#controller_app/}"
else
  run_dir=tv_test_app
  run_target="${test_file#tv_test_app/}"
fi
if [ "$selftest" = 1 ]; then
  if [ "$phone" = 1 ]; then self_test_phone; else self_test; fi
  exit $?
fi

# The heavy machine lock (name emu-night), taken before the clock starts so the cap counts only the night (Dec 13: a
# Gradle stop from another line killed a night's build). EMU_NIGHT_LOCK_MAX_S (default 1800) bounds the wait through
# MACHINE_LOCK_MAX_S. machine_lock exports MACHINE_LOCK_OWNER, so a child the night starts does not wait a second time.
if [ -f tools/machine-lock.sh ]; then
  . tools/machine-lock.sh
  lock_max="${EMU_NIGHT_LOCK_MAX_S:-1800}"
  case "$lock_max" in '' | *[!0-9]*) lock_max=1800 ;; esac
  if ! MACHINE_LOCK_MAX_S=$lock_max machine_lock emu-night; then
    echo "FAIL emulator night: waited ${MACHINE_LOCK_WAITED:-?}s for the heavy lock held by ${MACHINE_LOCK_HOLDER_INFO:-unknown}$impeller_fail"
    exit 1
  fi
fi
start=$SECONDS
fail() { echo "FAIL emulator night: $1 (log $log)$impeller_fail"; exit 1; }

# Before any adb or emulator step.
if [ "$phone" = 1 ]; then [ -e "$test_file" ] || fail "test file missing"; else [ -f "$test_file" ] || fail "test file missing"; fi

# Cleanup: a run that does not PASS stops the emulator it started (ANDROID_SERIAL names it; the stop has its own
# limit). An emulator this run reused is left running. started_serial is empty until this run starts one. Set
# after the test-file check so a run that never touched adb or the emulator stops nothing. Signals end the run through exit.
started_serial=""
cleanup() {
  local rc=$?
  if [ "$rc" != 0 ] && [ -n "$started_serial" ]; then
    ANDROID_SERIAL="$started_serial" timeout 90 "${EMU_NIGHT_EMULATOR_SH:-tools/emulator.sh}" stop >/dev/null 2>&1 || true
  fi
  if declare -F machine_lock_release >/dev/null; then machine_lock_release; fi
  exit "$rc"
}
trap cleanup EXIT
trap 'exit 1' INT TERM

over_limit() { [ $((SECONDS - start)) -ge "$overall" ]; }

find_serial() { # the first ready emulator-* serial whose AVD name is the requested one (others are left alone)
  local s name
  for s in $(adb_t devices 2>/dev/null | tr -d '\r' | awk '$1 ~ /^emulator-/ && $2 == "device" { print $1 }'); do
    name="$(adb_t -s "$s" emu avd name 2>/dev/null | tr -d '\r' | head -n 1 || true)"
    if [ "$name" = "$avd" ]; then echo "$s"; return 0; fi
  done
  return 0
}
find_other_avd() { # "<avd>, <serial>" of the first ready emulator-* running a different AVD (never stopped here)
  local s name
  for s in $(adb_t devices 2>/dev/null | tr -d '\r' | awk '$1 ~ /^emulator-/ && $2 == "device" { print $1 }'); do
    name="$(adb_t -s "$s" emu avd name 2>/dev/null | tr -d '\r' | head -n 1 || true)"
    if [ -n "$name" ] && [ "$name" != "$avd" ]; then echo "$name, $s"; return 0; fi
  done
  return 0
}
all_emulator_serials() { # every emulator-* serial adb lists, in any state (offline and booting ones too)
  adb_t devices 2>/dev/null | tr -d '\r' | awk '$1 ~ /^emulator-/ { print $1 }'
}
serial_listed() { # <serial>: true while adb still lists that serial
  adb_t devices 2>/dev/null | tr -d '\r' | awk -v s="$1" '$1 == s { f = 1 } END { exit !f }'
}
started_serial="" # reset: an emulator found here is reused, not started
serial="$(find_serial || true)"
if [ "$phone" = 1 ] && [ -n "$serial" ]; then # phone-host: stop this AVD's emulator first, then boot it fresh
  adb_t -s "$serial" emu kill >/dev/null 2>&1 || true
  for _ in $(seq 1 30); do
    serial_listed "$serial" || break
    over_limit && fail "overall limit reached"
    sleep 2
  done
  serial_listed "$serial" && fail "emulator did not stop"
  serial=""
fi
if [ -z "$serial" ]; then
  before="$(all_emulator_serials || true)" # every emulator-* serial in any state, so a booting one is not taken as new
  mkdir -p "$emu_dir"
  start_log="$emu_dir/emulator-start.log"
  if "${EMU_NIGHT_EMULATOR_SH:-tools/emulator.sh}" start "$avd" >"$start_log" 2>&1; then start_rc=0; else start_rc=$?; fi
  serial="$(find_serial || true)"
  if [ -n "$serial" ] && ! grep -qx "$serial" <<<"$before"; then started_serial="$serial"; fi
fi
if [ -z "$serial" ]; then
  start_why="$(tr -d '\r' <"${start_log:-/dev/null}" 2>/dev/null | awk 'NF { l = $0 } END { print l }')"
  if [ "${start_rc:-1}" != 0 ] && [ -n "$start_why" ]; then fail "no device (emulator start: $start_why)"; fi
  other="$(find_other_avd || true)"
  if [ -n "$other" ]; then fail "no device: another AVD ($other) is running; stop it first (tools/emulator.sh stop)"; fi
  if [ "${start_rc:-1}" = 0 ]; then fail "no device (the emulator started, but no ready emulator runs AVD $avd)"; fi
  fail "no device"
fi

if [ "$phone" = 1 ]; then # phone-host: wait for the boot, then clear the app's data so no old install or asset is left
  booted=0
  for _ in $(seq 1 60); do
    over_limit && fail "overall limit reached"
    if [ "$(adb_t -s "$serial" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' | head -n 1 || true)" = 1 ]; then
      booted=1
      break
    fi
    sleep 2
  done
  [ "$booted" = 1 ] || fail "emulator not booted"
  out="$(adb_t -s "$serial" uninstall com.thumbparty.app 2>&1 || true)"
  uninstall_ok "$out" || fail "app uninstall failed: $(printf '%s\n' "$out" | tr -d '\r' | head -n 1)"
fi
# Before the test set: the device must still answer as "device" (a lost emulator's adb call hangs, so this
# check is the one that names it).
state="$(adb_t -s "$serial" get-state 2>/dev/null | tr -d '\r' | head -n 1 || true)"
[ "$state" = device ] || fail "device $serial not ready before the test set (get-state: ${state:-no answer})"
adb_t -s "$serial" shell wm size reset >/dev/null || fail "wm size reset failed on $serial"
adb_t -s "$serial" shell wm density reset >/dev/null || fail "wm density reset failed on $serial"

over_limit && fail "overall limit reached"
left=$((cap - (SECONDS - start)))
[ "$left" -le $((overall - (SECONDS - start))) ] || left=$((overall - (SECONDS - start)))
[ "$left" -gt 0 ] || fail "cap reached"
mkdir -p "$emu_dir"
flutter_flags=()
if [ "$impeller" = off ]; then flutter_flags+=(--no-enable-impeller); fi
set +e
(cd "$run_dir" && timeout "$left" flutter test "$run_target" -d "$serial" ${flutter_flags[@]+"${flutter_flags[@]}"}) 2>&1 | tee "$log"
code="${PIPESTATUS[0]}"
set -e
result="$(verdict "$log" "$code" || true)"
if [ "$result" = PASS ]; then
  echo "PASS emulator night ($((SECONDS - start))s, $serial$impeller_pass)"
  exit 0
fi
fail "${result#FAIL }"
