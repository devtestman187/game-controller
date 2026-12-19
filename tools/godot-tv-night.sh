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
# The apk is built first (`flutter build apk --profile`, same defines) and then run with `flutter drive
# --use-application-binary`. The godotTest build adds the .godottest app id suffix only when GODOT_TEST=true; `flutter
# drive` with no binary read the plain id (com.thumbparty.tv), so its install retry uninstalled the real app and its
# launch waited on the wrong package. With the apk, the package comes from the apk, and the script stops if it is the
# plain id.
# GODOT_TV_NIGHT_CAP_SECS is the hard cap for the whole run (default 900). Every adb call has its own 30 s limit. The
# logs live under tv_test_app/build/tvnight/ (untracked, overwritten each run): tvnight.log (the test output) and
# logcat.txt (the device log of the run, captured with its own 30 s limit).
# GODOT_PLAYERS (default 5, 2 to 8) is how many fake phones play the night.
# GODOT_HOLD_S (default 12) is how long each map home is held with Godot in front. During the drive a screenshot is taken
# every 5 s (at most 60) into tv_test_app/build/tvnight/shots/run-<UTC date-time>/shot-NN-<seconds since drive start>.png
# (one folder per run; older runs' folders are kept).
# Prints the `GODOT NIGHT` lines, then PASS godot tv night (<s>s) or FAIL godot tv night: <reason>. The FEED init line's
# touch= (the TV's --touch-ui, 0 or 1) is checked too: touch=1 is a FAIL (the TV drew the phone layout); a missing FEED
# init line, or one without touch=, is a FAIL as well.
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
    # A run whose map homes gave fewer than 3 usable stats reports measured nothing.
    if grep -q 'GODOT NIGHT p95 too few reports' "$f"; then
      echo "FAIL too few stats"
      return 1
    fi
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
  elif grep -q 'Error waiting for a debug connection' "$f" && ! grep -Eq 'GODOT NIGHT done crown .+ visits [0-9]+' "$f"; then
    echo "FAIL app did not start"
  elif ! grep -Eq 'GODOT NIGHT done crown .+ visits [0-9]+' "$f"; then echo "FAIL no done line"
  else echo "FAIL tests failed"
  fi
  return 1
}

# p95_line <logfile>: the `GODOT NIGHT p95 ...` summary line of the run; prints nothing when there is none.
p95_line() {
  grep -E 'GODOT NIGHT p95 ' "$1" | tail -n 1 || true
}

# fw_line <logfile>: the `GODOT NIGHT first-window ...` line of the run; prints nothing when there is none.
fw_line() {
  grep -E 'GODOT NIGHT first-window ' "$1" | tail -n 1 || true
}

# touch_verdict <logfile>: reads the touch= value of the FEED init line. touch=0 prints nothing and returns 0. Anything else
# is a FAIL with its reason and returns 1: touch=1 (the TV drew the phone layout), no FEED init line, or no touch= on it.
touch_verdict() {
  local v
  if ! grep -q 'FEED init' "$1"; then echo 'FAIL no FEED init line (layout not reported)'; return 1; fi
  v="$(grep -E 'FEED init' "$1" | grep -Eo 'touch=[01]' | tail -n 1 || true)"
  case "$v" in
    touch=1) echo 'FAIL the TV drew the phone layout (touch=1)'; return 1 ;;
    touch=0) return 0 ;;
    *) echo 'FAIL layout not reported (no touch= on FEED init)'; return 1 ;;
  esac
}

# layout_result <result> <logfile>: the result after the layout check. A PASS that the layout check fails is a FAIL with
# that reason; any other result is kept as it is.
layout_result() {
  local r="$1" layout
  if layout="$(touch_verdict "$2")"; then
    printf '%s\n' "$r"
  elif [ "$r" = PASS ]; then
    printf '%s\n' "$layout"
  else
    printf '%s\n' "$r"
  fi
}

# layout_step <result> <flutter log> <logcat>: the layout check of a finished run, the same code the run and the self-test use.
# The FEED init line is in the logcat file, so logcat is read; the flutter log is read only when logcat has no FEED init line.
# Sets LAYOUT_RESULT to the result after the check.
layout_step() {
  local src="$3"
  if ! grep -q 'FEED init' "$3" && grep -q 'FEED init' "$2"; then src="$2"; fi
  LAYOUT_RESULT="$(layout_result "$1" "$src")"
  return 0
}

# free_space_line <df text>: one line with the free space on /data from `df /data` text (the Available column, in 1K blocks).
# The mount is the sixth column and may be /data/user/0 on a TV, so match its prefix; the last matching line wins.
free_space_line() {
  printf '%s\n' "$1" | awk 'NF >= 6 && $6 ~ /^\/data/ { free = $4; f = 1 } END { if (f) print "TV free space on /data: " free " KB"; else print "TV free space on /data: unknown" }'
}

# run_shots_dir: this run's screenshot folder, <out_dir>/shots/run-<UTC date-time to the second>. Not created here.
run_shots_dir() {
  printf '%s/shots/run-%s' "$out_dir" "$(date -u +%Y-%m-%d-%H%M%S)"
}

# shot_loop <serial> <dir>: every 5 s one `adb exec-out screencap -p` into <dir>/shot-NN-<seconds since start>.png, at
# most 60 shots, each adb call with its own 10 s limit. Runs until it is killed.
shot_loop() {
  local ser="$1" dir="$2" n=0 t0=$SECONDS f
  while [ "$n" -lt 60 ]; do
    n=$((n + 1))
    f="$(printf '%s/shot-%02d-%d.png' "$dir" "$n" "$((SECONDS - t0))")"
    timeout 10 adb -s "$ser" exec-out screencap -p >"$f" 2>/dev/null || true
    [ -s "$f" ] || rm -f "$f"
    sleep 5
  done
}

# tool_path <path>: the path as the Windows tools (Gradle, Java) read it: cygpath -m when cygpath exists, else unchanged.
tool_path() {
  if command -v cygpath >/dev/null 2>&1; then
    cygpath -m "$1" 2>/dev/null || printf '%s\n' "$1"
  else
    printf '%s\n' "$1"
  fi
}

# uninstall_warn <logfile>: prints the WARN line when the flutter tool uninstalled an app; prints nothing otherwise.
uninstall_warn() {
  if grep -q 'Uninstalling old version' "$1"; then echo 'WARN the flutter tool uninstalled an app'; fi
  return 0
}

# badging_package <text file>: the package name from an aapt `dump badging` text (its `package: name=` line).
badging_package() {
  awk -F"'" '/^package: name=/ { print $2; exit }' "$1"
}

# package_verdict <package>: PASS, or FAIL when the package is the plain app id (installing it would replace the real app).
package_verdict() {
  if [ "$1" = com.thumbparty.tv ]; then
    echo 'FAIL wrong package (would replace the real app)'
    return 1
  fi
  echo PASS
  return 0
}

# apk_package <apk>: prints the apk's package name with aapt2 (or aapt) from PATH or the Android SDK build-tools.
# Returns 1 with no output when no aapt is found.
apk_package() {
  local apk="$1" root bt bin='' cand
  if command -v aapt2 >/dev/null 2>&1; then
    bin=aapt2
  elif command -v aapt >/dev/null 2>&1; then
    bin=aapt
  else
    root="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
    [ -n "$root" ] || return 1
    bt="$(cygpath -u "$root" 2>/dev/null || printf '%s' "$root")/build-tools"
    for cand in "$bt"/*/aapt.exe "$bt"/*/aapt "$bt"/*/aapt2.exe "$bt"/*/aapt2; do
      if [ -f "$cand" ]; then bin="$cand"; fi
    done
    [ -n "$bin" ] || return 1
  fi
  case "$(basename "$bin")" in
    aapt2*) "$bin" dump packagename "$apk" 2>/dev/null | tr -d '\r' | head -n 1 ;;
    *) "$bin" dump badging "$apk" 2>/dev/null | awk -F"'" '/^package: name=/ { print $2; exit }' ;;
  esac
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
  printf '%s\n%s\n' "$ready" 'Error waiting for a debug connection: The log reader stopped unexpectedly' >"$d/notstarted"
  printf '%s\n%s\n%s\n%s\n%s\n' "$ready" 'Uninstalling old version com.thumbparty.tv.godottest' "$visit" "$done3" \
    "$ok" >"$d/uninstalled"
  local sum='GODOT NIGHT p95 worst 24.5 ms over 31 reports (visits 2+)' few='GODOT NIGHT p95 too few reports'
  local fw='GODOT NIGHT first-window worst 33.3 ms (visit 2); rest worst 25.8 ms over 6 reports (visits 2+)'
  printf '%s\n%s\n%s\n%s\n' "$ready" "$sum" "$done3" "$ok" >"$d/pass-sum"
  printf '%s\n%s\n%s\n%s\n%s\n' "$ready" "$sum" "$fw" "$done3" "$ok" >"$d/pass-fw"
  printf '%s\n%s\n%s\n%s\n' "$ready" "$few" "$done3" "$ok" >"$d/few"
  # layout logs: the FEED init line says touch=1 (the TV drew the phone layout), touch=0, or carries no touch= at all.
  printf '%s\n%s\n%s\n%s\n' "$ready" 'FEED init look=night touch=1' "$done3" "$ok" >"$d/layout-touch1"
  printf '%s\n%s\n%s\n%s\n' "$ready" 'FEED init look=night touch=0' "$done3" "$ok" >"$d/layout-touch0"
  printf '%s\n%s\n%s\n%s\n' "$ready" 'FEED init look=night' "$done3" "$ok" >"$d/layout-none"
  printf '%s\n%s\n%s\n' "$ready" "$done3" "$ok" >"$d/layout-absent"
  printf "package: name='com.thumbparty.tv.godottest' versionCode='1' versionName='1.0'\n" >"$d/badging-godot"
  printf "package: name='com.thumbparty.tv' versionCode='1' versionName='1.0'\n" >"$d/badging-plain"
  # case name | log | exit code | expected verdict.
  local c name file code want got
  for c in "pass|pass|0|PASS" "pass-driver-line|pass-driver|0|PASS" "cap-reached|cap|124|FAIL cap reached" \
    "crash-report|crash|1|FAIL flutter tool crash" \
    "skipped|skipped|0|FAIL test skipped (GODOT_HOST was not on)" "no-done-line|nodone|0|FAIL no done line" \
    "no-visit|novisit|0|FAIL no Godot visit" "tests-failed|failed|1|FAIL tests failed" \
    "all-lines-but-exit-1|pass|1|FAIL tests failed" "build-failed|build|1|FAIL build failed" \
    "install-failed|install|1|FAIL install failed (INSTALL_FAILED_INSUFFICIENT_STORAGE)" \
    "app-not-started|notstarted|1|FAIL app did not start" "pass-with-summary|pass-sum|0|PASS" \
    "too-few-stats|few|0|FAIL too few stats" "too-few-stats-but-exit-1|few|1|FAIL tests failed"; do
    IFS='|' read -r name file code want <<<"$c"
    got="$(verdict "$d/$file" "$code" || true)"
    if [ "$got" = "$want" ]; then echo "PASS self-test $name"; else echo "FAIL self-test $name (got: $got)"; bad=1; fi
  done
  # p95 summary passthrough: the summary line is printed after PASS; nothing on a log without one.
  got="$(p95_line "$d/pass-sum" || true)"
  want='GODOT NIGHT p95 worst 24.5 ms over 31 reports (visits 2+)'
  if [ "$got" = "$want" ]; then echo "PASS self-test p95-line-passthrough"; else echo "FAIL self-test p95-line-passthrough (got: $got)"; bad=1; fi
  got="$(p95_line "$d/pass" || true)"
  if [ -z "$got" ]; then echo "PASS self-test p95-line-absent"; else echo "FAIL self-test p95-line-absent (got: $got)"; bad=1; fi
  # first-window passthrough: the line is printed after PASS and after the p95 line.
  got="$(fw_line "$d/pass-fw" || true)"
  want='GODOT NIGHT first-window worst 33.3 ms (visit 2); rest worst 25.8 ms over 6 reports (visits 2+)'
  if [ "$got" = "$want" ]; then echo "PASS self-test first-window-line-passthrough"; else echo "FAIL self-test first-window-line-passthrough (got: $got)"; bad=1; fi
  # one folder per run: two calls a second apart differ, and both sit under <out_dir>/shots/.
  local s1 s2 shots_ok=1
  s1="$(run_shots_dir)"
  sleep 1
  s2="$(run_shots_dir)"
  [ "$s1" != "$s2" ] || shots_ok=0
  case "$s1" in "$out_dir/shots/run-"*) ;; *) shots_ok=0 ;; esac
  case "$s2" in "$out_dir/shots/run-"*) ;; *) shots_ok=0 ;; esac
  if [ "$shots_ok" = 1 ]; then echo "PASS self-test shots-folder-per-run"; else echo "FAIL self-test shots-folder-per-run ($s1 $s2)"; bad=1; fi
  # tool_path: a Git Bash path becomes a Windows mixed path when cygpath exists; without cygpath it is unchanged.
  got="$(tool_path /e/x/y.pck)"
  if command -v cygpath >/dev/null 2>&1; then want=E:/x/y.pck; else want=/e/x/y.pck; fi
  if [ "$got" = "$want" ]; then echo "PASS self-test pack-path-with-cygpath"; else echo "FAIL self-test pack-path-with-cygpath (got: $got)"; bad=1; fi
  got="$(PATH=/nonexistent tool_path /e/x/y.pck)"
  if [ "$got" = /e/x/y.pck ]; then echo "PASS self-test pack-path-no-cygpath"; else echo "FAIL self-test pack-path-no-cygpath (got: $got)"; bad=1; fi
  # uninstall warning: a second line when the flutter tool uninstalled an app; none on a clean log.
  got="$(uninstall_warn "$d/uninstalled" || true)"
  want='WARN the flutter tool uninstalled an app'
  if [ "$got" = "$want" ]; then echo "PASS self-test uninstall-warned"; else echo "FAIL self-test uninstall-warned (got: $got)"; bad=1; fi
  got="$(uninstall_warn "$d/pass" || true)"
  if [ -z "$got" ]; then echo "PASS self-test uninstall-not-warned"; else echo "FAIL self-test uninstall-not-warned (got: $got)"; bad=1; fi
  # package check: the apk package is read from the badging text; the plain app id is refused.
  got="$(badging_package "$d/badging-godot" || true)"
  want=com.thumbparty.tv.godottest
  if [ "$got" = "$want" ]; then echo "PASS self-test badging-package"; else echo "FAIL self-test badging-package (got: $got)"; bad=1; fi
  got="$(package_verdict com.thumbparty.tv || true)"
  want='FAIL wrong package (would replace the real app)'
  if [ "$got" = "$want" ]; then echo "PASS self-test wrong-package-refused"; else echo "FAIL self-test wrong-package-refused (got: $got)"; bad=1; fi
  got="$(package_verdict com.thumbparty.tv.godottest || true)"
  if [ "$got" = PASS ]; then echo "PASS self-test godottest-package-ok"; else echo "FAIL self-test godottest-package-ok (got: $got)"; bad=1; fi
  # layout check: touch=1 on the FEED init line fails a PASS run; touch=0 is quiet; no touch= is one note, never a FAIL.
  got="$(touch_verdict "$d/layout-touch1" || true)"
  want='FAIL the TV drew the phone layout (touch=1)'
  if [ "$got" = "$want" ]; then echo "PASS self-test touch-one-named"; else echo "FAIL self-test touch-one-named (got: $got)"; bad=1; fi
  got="$(touch_verdict "$d/layout-touch0" || true)"
  if [ -z "$got" ]; then echo "PASS self-test touch-zero-quiet"; else echo "FAIL self-test touch-zero-quiet (got: $got)"; bad=1; fi
  got="$(touch_verdict "$d/layout-none" || true)"
  want='FAIL layout not reported (no touch= on FEED init)'
  if [ "$got" = "$want" ]; then echo "PASS self-test no-touch-fails"; else echo "FAIL self-test no-touch-fails (got: $got)"; bad=1; fi
  got="$(touch_verdict "$d/layout-absent" || true)"
  want='FAIL no FEED init line (layout not reported)'
  if [ "$got" = "$want" ]; then echo "PASS self-test no-feed-init-fails"; else echo "FAIL self-test no-feed-init-fails (got: $got)"; bad=1; fi
  got="$(layout_result PASS "$d/layout-touch1" || true)"
  want='FAIL the TV drew the phone layout (touch=1)'
  if [ "$got" = "$want" ]; then echo "PASS self-test touch-one-fails-a-pass"; else echo "FAIL self-test touch-one-fails-a-pass (got: $got)"; bad=1; fi
  got="$(layout_result PASS "$d/layout-touch0" || true)"
  if [ "$got" = PASS ]; then echo "PASS self-test touch-zero-keeps-pass"; else echo "FAIL self-test touch-zero-keeps-pass (got: $got)"; bad=1; fi
  got="$(layout_result PASS "$d/layout-none" || true)"
  want='FAIL layout not reported (no touch= on FEED init)'
  if [ "$got" = "$want" ]; then echo "PASS self-test no-touch-fails-a-pass"; else echo "FAIL self-test no-touch-fails-a-pass (got: $got)"; bad=1; fi
  got="$(layout_result PASS "$d/layout-absent" || true)"
  want='FAIL no FEED init line (layout not reported)'
  if [ "$got" = "$want" ]; then echo "PASS self-test no-feed-init-fails-a-pass"; else echo "FAIL self-test no-feed-init-fails-a-pass (got: $got)"; bad=1; fi
  got="$(layout_result 'FAIL tests failed' "$d/layout-touch1" || true)"
  if [ "$got" = 'FAIL tests failed' ]; then echo "PASS self-test touch-one-keeps-earlier-fail"; else echo "FAIL self-test touch-one-keeps-earlier-fail (got: $got)"; bad=1; fi
  # the real run's layout check (layout_step, the same call as the run): the FEED init line is in the logcat file, and the
  # flutter log has none. A touch=1 in logcat fails a PASS; touch=0 in logcat keeps it; logcat wins over the flutter log.
  printf '%s\n%s\n' "$ready" "$ok" >"$d/flutter-plain"
  LAYOUT_RESULT=''
  layout_step PASS "$d/flutter-plain" "$d/layout-touch1" || true
  got="$LAYOUT_RESULT"
  want='FAIL the TV drew the phone layout (touch=1)'
  if [ "$got" = "$want" ]; then echo "PASS self-test logcat-touch1-fails-a-pass"; else echo "FAIL self-test logcat-touch1-fails-a-pass (got: $got)"; bad=1; fi
  LAYOUT_RESULT=''
  layout_step PASS "$d/flutter-plain" "$d/layout-touch0" || true
  got="$LAYOUT_RESULT"
  if [ "$got" = PASS ]; then echo "PASS self-test logcat-touch0-keeps-pass"; else echo "FAIL self-test logcat-touch0-keeps-pass (got: $got)"; bad=1; fi
  LAYOUT_RESULT=''
  layout_step PASS "$d/layout-touch1" "$d/layout-touch0" || true
  got="$LAYOUT_RESULT"
  if [ "$got" = PASS ]; then echo "PASS self-test logcat-line-wins"; else echo "FAIL self-test logcat-line-wins (got: $got)"; bad=1; fi
  # storage failure: the free space line comes from the df /data text (Available is the fourth column, in 1K blocks).
  got="$(free_space_line 'Filesystem 1K-blocks Used Available Use% Mounted on
/dev/block/dm-4 5000 4000 1000 80% /data' || true)"
  want='TV free space on /data: 1000 KB'
  if [ "$got" = "$want" ]; then echo "PASS self-test free-space-line"; else echo "FAIL self-test free-space-line (got: $got)"; bad=1; fi
  # the TV's real df line: the mount is the last column's neighbour (/data/user/0), not /data.
  got="$(free_space_line 'Filesystem 1K-blocks Used Available Use% Mounted on
/dev/block/mmcblk0p50 4277040 3841872 330372 93% /data/user/0' || true)"
  want='TV free space on /data: 330372 KB'
  if [ "$got" = "$want" ]; then echo "PASS self-test free-space-real-line"; else echo "FAIL self-test free-space-real-line (got: $got)"; bad=1; fi
  got="$(free_space_line '' || true)"
  want='TV free space on /data: unknown'
  if [ "$got" = "$want" ]; then echo "PASS self-test free-space-unknown"; else echo "FAIL self-test free-space-unknown (got: $got)"; bad=1; fi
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
players="${GODOT_PLAYERS:-5}"
case "$players" in
  [2-8]) ;;
  *) echo "GODOT_PLAYERS must be 2 to 8 (got: $players)" >&2; exit 2 ;;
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
apk=tv_test_app/build/app/outputs/flutter-apk/app-profile.apk
hold="${GODOT_HOLD_S:-12}"
case "$hold" in
  '' | *[!0-9]*) echo "GODOT_HOLD_S must be whole seconds (got: $hold)" >&2; exit 2 ;;
esac
defines=(--dart-define=GODOT_TEST=true --dart-define=GODOT_HOST=true "--dart-define=GODOT_LOOK=$look"
  "--dart-define=GODOT_HOLD_S=$hold" "--dart-define=GODOT_PLAYERS=$players")
# Build first, then run the apk: flutter drive without a binary reads the plain app id, not the .godottest one.
set +e
(cd tv_test_app && timeout "$left" flutter build apk --profile --target=integration_test/godot_night_tv_test.dart \
  "${defines[@]}") >"$log" 2>&1
bcode=$?
set -e
if [ "$bcode" != 0 ]; then
  scrub "$log"
  if [ "$bcode" = 124 ]; then fail "cap reached"; fi
  fail "build failed (log $log)"
fi
pkg="$(apk_package "$apk" 2>/dev/null || true)"
if [ -z "$pkg" ]; then
  echo "WARN no aapt found: the apk package was not checked"
else
  pv="$(package_verdict "$pkg" || true)"
  if [ "$pv" != PASS ]; then
    echo "$pv"
    exit 1
  fi
fi
left=$((cap - (SECONDS - start)))
[ "$left" -gt 0 ] || fail "cap reached"
shots="$(run_shots_dir)"
mkdir -p "$shots"
echo "shots: $shots"
set +e
# Screenshots across the drive (the loop is killed when the drive ends, or when this script is interrupted or stopped).
shot_pid=''
stop_shots() { if [ -n "$shot_pid" ]; then kill "$shot_pid" 2>/dev/null || true; fi; }
trap 'stop_shots; exit 130' INT
trap 'stop_shots; exit 143' TERM
shot_loop "$serial" "$shots" &
shot_pid=$!
(cd tv_test_app && timeout "$left" flutter drive --profile \
  --use-application-binary=build/app/outputs/flutter-apk/app-profile.apk \
  --driver=test_driver/integration_test.dart --target=integration_test/godot_night_tv_test.dart -d "$serial" \
  "${defines[@]}") >>"$log" 2>&1
code=$?
stop_shots
wait "$shot_pid" 2>/dev/null
trap - INT TERM
set -e
timeout "$adb_secs" adb -s "$serial" logcat -d >"$logcat" 2>/dev/null || true
scrub "$log"
scrub "$logcat"
grep 'GODOT NIGHT' "$log" || true
result="$(verdict "$log" "$code" || true)"
layout_step "$result" "$log" "$logcat"
result="$LAYOUT_RESULT"
warn="$(uninstall_warn "$log")"
if [ "$result" = PASS ]; then
  echo "PASS godot tv night ($((SECONDS - start))s)"
  p95_line "$log"
  fw_line "$log"
  if [ -n "$warn" ]; then echo "$warn"; fi
  exit 0
fi
echo "FAIL godot tv night: ${result#FAIL } (log $log)"
case "$result" in
  *INSUFFICIENT_STORAGE*)
    # one line with the TV's free space; the df call has its own adb time limit (adb_t).
    free_space_line "$(adb_t -s "$serial" shell df /data 2>/dev/null | tr -d '\r' || true)"
    ;;
esac
if [ -n "$warn" ]; then echo "$warn"; fi
exit 1
