#!/usr/bin/env bash
# The phone Godot night: one whole hosted City Rush night on a phone host (an emulator or a device) with the real Godot map
# home attached (controller_app/integration_test/godot_night_phone_test.dart). The script builds the godotTest profile
# apk, runs the test with `flutter drive`, and acts on the device by adb when the test asks for it (a marker line
# `GODOT PHONE ACT <visit> <action>` in the test output):
#   tap   visit 1: one `input tap` at the centre of the `GODOT-BUTTON start` rect read from logcat; the script also checks
#         that a `GODOT-BUTTON leave` line is there (the touch UI is on).
#   back  visit 2: `input keyevent KEYCODE_BACK` while Godot is in front.
#   hold  visit 3: nothing (the visit after a back must be 3D again; the test checks it).
#   kill  visit 4: kill the `:godot` process (am kill, then kill, then run-as kill; the first that works is reported).
# The test itself checks the effects from Dart (the night moved on, the 2D map home in front, no host_away, the fallback).
#
#   [ANDROID_SERIAL=<device>] bash tools/godot-phone-night.sh <pack.pck>
#   bash tools/godot-phone-night.sh --self-test
#
# With no ANDROID_SERIAL the first running emulator-* is used. The pack's sha256 must match GODOT_PHONE_PACK_SHA (default:
# the pack in the job file). The heavy machine lock (name godot-phone-night) is taken as emu-night takes it.
# GODOT_PHONE_NIGHT_CAP_SECS is the hard cap for the whole run (default 900); every adb call has its own 30 s limit and
# `flutter drive` runs under `timeout` (never past 120 s per call of its own: the drive is one run under the cap).
# GODOT_LOOK (default night when unset; a set value wins; empty follows the night per game) is passed as the GODOT_LOOK
# define: night = 2 lights per mesh, headlights off and a feed look of night for every game.
# GODOT_HOLD_S (default 12) is how long a map home is held. The run folder is controller_app/build/godotphone/run-<UTC
# date-time>/ (untracked): drive.log (the test output), logcat.txt, actor.txt (what the script did) and one screenshot per
# visit (visit-N.png). The serial is replaced by <device> in the kept logs.
# The FEED init line's touch= (the phone's layout) must be 1: touch=0, a missing FEED init line or one without touch= is a FAIL.
# The navigation bar (dumpsys window InsetsSource) must be hidden at every visit 1-4 (BARS lines): shown is a FAIL.
# Prints the `GODOT PHONE` lines, then PASS godot phone night (<s>s) or FAIL godot phone night: <reason>.
# Exit code: 0 pass, 1 fail, 2 bad use.
set -euo pipefail
export MSYS_NO_PATHCONV=1

cd "$(dirname "$0")/.."
cap="${GODOT_PHONE_NIGHT_CAP_SECS:-900}"
want_sha="${GODOT_PHONE_PACK_SHA:-35ccd82bd285c2dad828121e27e2fa5903cd157809da09253c16ce0382de962d}"
pkg=com.thumbparty.app.godottest
adb_secs=30
adb_t() { timeout "$adb_secs" adb "$@"; }

# layout_verdict <layout source> <drive log>: the touch= of the FEED init line, read from the layout source (the logcat file)
# or, when that has no FEED init line, from the drive log. touch=1 (the phone drew the phone layout) prints nothing and
# returns 0; anything else prints a FAIL reason and returns 1: touch=0, no FEED init line, or no touch= on it.
layout_verdict() {
  local src="$1" v
  if ! grep -q 'FEED init' "$src" && grep -q 'FEED init' "$2"; then src="$2"; fi
  if ! grep -q 'FEED init' "$src"; then echo 'FAIL no FEED init line (layout not reported)'; return 1; fi
  v="$(grep -E 'FEED init' "$src" | grep -Eo 'touch=[01]' | tail -n 1 || true)"
  case "$v" in
    touch=1) return 0 ;;
    touch=0) echo 'FAIL the phone drew the TV layout (touch=0)'; return 1 ;;
    *) echo 'FAIL layout not reported (no touch= on FEED init)'; return 1 ;;
  esac
}

# bars_state <dumpsys file>: the navigation bar from the InsetsSource lines of `dumpsys window` (not the control or frame
# provider lines): shown if any has visible=true, else hidden if one has visible=false, else unknown.
bars_state() {
  local lines
  lines="$(grep 'InsetsSource id=' "$1" | grep 'type=navigationBars' | grep -v -E 'InsetsSourceControl|InsetsFrameProvider' || true)"
  case "$lines" in
    *visible=true*) echo shown ;;
    *visible=false*) echo hidden ;;
    *) echo unknown ;;
  esac
}

# verdict <drive log> <actor file> <exit code> [logcat file]: prints PASS, or FAIL <first reason that fits>; returns 0 only
# for PASS. The layout check (layout_verdict) runs last, on the logcat file when given, else on the drive log.
verdict() {
  local f="$1" a="$2" code="$3" lay bar_v
  if [ "$code" = 124 ]; then echo "FAIL cap reached"; return 1; fi
  if grep -q 'A crash report has been written to' "$f"; then echo "FAIL flutter tool crash"; return 1; fi
  if grep -q 'GODOT PHONE skipped' "$f"; then echo "FAIL test skipped (GODOT_HOST was not on)"; return 1; fi
  if grep -Eq 'BUILD FAILED|Gradle task .* failed' "$f"; then echo "FAIL build failed"; return 1; fi
  if grep -Eq 'Failure \[INSTALL_FAILED_' "$f"; then echo "FAIL install failed"; return 1; fi
  if ! grep -Eq 'GODOT PHONE done visits [1-9][0-9]* ' "$f"; then echo "FAIL no done line"; return 1; fi
  if [ "$code" != 0 ] || ! grep -Eq 'All tests passed[.!]' "$f"; then echo "FAIL tests failed"; return 1; fi
  if ! grep -Eq 'GODOT PHONE done visits [0-9]+ away 0 ' "$f"; then echo "FAIL host_away was sent"; return 1; fi
  if grep -q '^FAIL ' "$a" 2>/dev/null; then echo "FAIL $(grep '^FAIL ' "$a" | head -n 1 | sed 's/^FAIL //')"; return 1; fi
  for v in 1 2 4; do
    if ! grep -Eq "^ACTED $v (tap|back|kill) ok" "$a" 2>/dev/null; then echo "FAIL no adb action at visit $v"; return 1; fi
  done
  if ! grep -q '^LEAVE-BUTTON ok' "$a" 2>/dev/null; then echo "FAIL no GODOT-BUTTON leave line (touch UI)"; return 1; fi
  bar_v="$(awk '$1 == "BARS" && $3 == "shown" { print $2; exit }' "$a" 2>/dev/null || true)"
  if [ -n "$bar_v" ]; then echo "FAIL the system bar covers the 3D map at visit $bar_v"; return 1; fi
  for v in 1 2 3 4; do
    if ! grep -Eq "^BARS $v hidden" "$a" 2>/dev/null; then echo "FAIL system bar not checked at visit $v"; return 1; fi
  done
  if ! lay="$(layout_verdict "${4:-$f}" "$f")"; then echo "$lay"; return 1; fi
  echo PASS
  return 0
}

# button_center <logcat file> <name>: "x y" of the centre of the last `GODOT-BUTTON <name> x y w h` line; returns 1 with none.
button_center() {
  local line
  line="$(grep -E "GODOT-BUTTON $2 [0-9-]+ [0-9-]+ [0-9]+ [0-9]+" "$1" | tail -n 1 | tr -d '\r' || true)"
  [ -n "$line" ] || return 1
  echo "$line" | awk -v n="$2" '{ for (i = 1; i <= NF; i++) if ($i == "GODOT-BUTTON" && $(i + 1) == n) { x = $(i + 2); y = $(i + 3); w = $(i + 4); h = $(i + 5) } ; printf "%d %d\n", x + w / 2, y + h / 2 }'
}

# act_lines <drive log>: the `<visit> <action>` of every ACT marker, in order.
act_lines() {
  grep -Eo 'GODOT PHONE ACT [0-9]+ [a-z]+' "$1" | awk '{ print $4 " " $5 }' || true
}

# slow_lines <drive log>: the visit length lines flagged SLOW.
slow_lines() {
  grep -E 'GODOT PHONE visit [0-9]+ length [0-9]+ s SLOW' "$1" || true
}

# godot_pid <ps text>: the pid of the process named <pkg>:godot (ps -A output), or nothing.
godot_pid() {
  awk -v p="$pkg:godot" '$NF == p { print $2; exit }' "$1"
}

# look_define: prints the Godot look define for the build. GODOT_LOOK unset means `night` (this script measures the fixed
# night: 2 lights per mesh, headlights off, and a feed look of night for every game); a set GODOT_LOOK wins; an empty one
# passes an empty define, so the look follows the night as the 2D map does (no light switches). Returns 1 on an unknown name.
look_define() {
  local look="${GODOT_LOOK-night}"
  case "$look" in
    '' | night | pools | off | day) printf '%s\n' "--dart-define=GODOT_LOOK=$look" ;;
    *) echo "GODOT_LOOK must be night, pools, off or day (got: $look)" >&2; return 1 ;;
  esac
}

self_test() {
  local d=controller_app/build/godotphone/selftest bad=0 got want
  mkdir -p "$d"
  local done_ok='GODOT PHONE done visits 4 away 0 fallback 1 slow 0' ok='00:30 +1: All tests passed!'
  printf '%s\n%s\n%s\n' "$done_ok" 'FEED init look=night touch=1' "$ok" >"$d/pass.log"
  printf '%s\n%s\n' "$done_ok" "$ok" >"$d/pass-nofeed.log"
  printf '%s\n%s\n%s\n' "$done_ok" 'FEED init look=night touch=0' "$ok" >"$d/pass-touch0.log"
  printf '%s\n%s\n%s\n' "$done_ok" 'FEED init look=night' "$ok" >"$d/pass-notouch.log"
  printf 'FEED init look=night touch=0\n' >"$d/logcat-touch0.txt"
  printf 'FEED init look=night touch=1\n' >"$d/logcat-touch1.txt"
  printf '%s\n%s\n' 'GODOT PHONE done visits 4 away 1 fallback 1 slow 0' "$ok" >"$d/away.log"
  printf '%s\n' "$ok" >"$d/nodone.log"
  printf '%s\n%s\n' "$done_ok" '00:30 +0 -1: Some tests failed.' >"$d/failed.log"
  printf '%s\n' 'GODOT PHONE skipped: GODOT_HOST is not on' >"$d/skipped.log"
  printf 'ACTED 1 tap ok\nACTED 2 back ok\nACTED 4 kill ok (am kill)\nLEAVE-BUTTON ok\nBARS 1 hidden\nBARS 2 hidden\nBARS 3 hidden\nBARS 4 hidden\n' >"$d/actor-ok.txt"
  printf 'ACTED 1 tap ok\nACTED 2 back ok\nACTED 4 kill ok (am kill)\nLEAVE-BUTTON ok\nBARS 1 hidden\nBARS 2 shown\nBARS 3 hidden\nBARS 4 hidden\n' >"$d/actor-bars-shown.txt"
  printf 'ACTED 1 tap ok\nACTED 2 back ok\nACTED 4 kill ok (am kill)\nLEAVE-BUTTON ok\nBARS 1 hidden\nBARS 2 hidden\nBARS 4 hidden\n' >"$d/actor-bars-missing.txt"
  printf 'ACTED 1 tap ok\nACTED 2 back ok\nLEAVE-BUTTON ok\n' >"$d/actor-nokill.txt"
  printf 'ACTED 1 tap ok\nACTED 2 back ok\nACTED 4 kill ok\n' >"$d/actor-noleave.txt"
  printf 'FAIL start button not in logcat\n' >"$d/actor-fail.txt"
  local c name log act code
  for c in "pass|pass.log|actor-ok.txt|0|PASS" "away|away.log|actor-ok.txt|0|FAIL host_away was sent" \
    "no-done|nodone.log|actor-ok.txt|0|FAIL no done line" "tests-failed|failed.log|actor-ok.txt|1|FAIL tests failed" \
    "skipped|skipped.log|actor-ok.txt|0|FAIL test skipped (GODOT_HOST was not on)" \
    "cap|pass.log|actor-ok.txt|124|FAIL cap reached" "no-kill|pass.log|actor-nokill.txt|0|FAIL no adb action at visit 4" \
    "no-leave|pass.log|actor-noleave.txt|0|FAIL no GODOT-BUTTON leave line (touch UI)" \
    "verdict-bars-shown|pass.log|actor-bars-shown.txt|0|FAIL the system bar covers the 3D map at visit 2" \
    "verdict-bars-missing|pass.log|actor-bars-missing.txt|0|FAIL system bar not checked at visit 3" \
    "actor-failed|pass.log|actor-fail.txt|0|FAIL start button not in logcat" \
    "layout-touch0|pass-touch0.log|actor-ok.txt|0|FAIL the phone drew the TV layout (touch=0)" \
    "layout-no-feed-init|pass-nofeed.log|actor-ok.txt|0|FAIL no FEED init line (layout not reported)" \
    "layout-no-touch|pass-notouch.log|actor-ok.txt|0|FAIL layout not reported (no touch= on FEED init)"; do
    IFS='|' read -r name log act code want <<<"$c"
    got="$(verdict "$d/$log" "$d/$act" "$code" || true)"
    if [ "$got" = "$want" ]; then echo "PASS self-test $name"; else echo "FAIL self-test $name (got: $got)"; bad=1; fi
  done
  # the layout comes from the logcat file when it has the FEED init line (the drive log has none here); touch=1 there passes.
  got="$(verdict "$d/pass-nofeed.log" "$d/actor-ok.txt" 0 "$d/logcat-touch1.txt" || true)"
  if [ "$got" = PASS ]; then echo "PASS self-test logcat-touch1-passes"; else echo "FAIL self-test logcat-touch1-passes (got: $got)"; bad=1; fi
  got="$(verdict "$d/pass-nofeed.log" "$d/actor-ok.txt" 0 "$d/logcat-touch0.txt" || true)"
  want='FAIL the phone drew the TV layout (touch=0)'
  if [ "$got" = "$want" ]; then echo "PASS self-test logcat-touch0-fails"; else echo "FAIL self-test logcat-touch0-fails (got: $got)"; bad=1; fi
  got="$(verdict "$d/pass.log" "$d/actor-ok.txt" 0 "$d/logcat-touch0.txt" || true)"
  if [ "$got" = "$want" ]; then echo "PASS self-test logcat-wins-over-log"; else echo "FAIL self-test logcat-wins-over-log (got: $got)"; bad=1; fi
  # the button centre from a logcat line (x 100 y 200 w 50 h 30 -> 125 215), the last line wins, none -> failure.
  printf '%s\n' 'I godot: GODOT-BUTTON start 1 2 3 4' 'I godot: GODOT-BUTTON leave 10 10 40 40' \
    'I godot: GODOT-BUTTON start 100 200 50 30' >"$d/logcat.txt"
  got="$(button_center "$d/logcat.txt" start || true)"
  if [ "$got" = "125 215" ]; then echo "PASS self-test button-centre"; else echo "FAIL self-test button-centre (got: $got)"; bad=1; fi
  got="$(button_center "$d/logcat.txt" leave || true)"
  if [ "$got" = "30 30" ]; then echo "PASS self-test button-centre-leave"; else echo "FAIL self-test button-centre-leave (got: $got)"; bad=1; fi
  got="$(button_center "$d/logcat.txt" vote0 || true)"
  if [ -z "$got" ]; then echo "PASS self-test button-absent"; else echo "FAIL self-test button-absent (got: $got)"; bad=1; fi
  # the ACT markers in order, and the SLOW lines.
  printf '%s\n' 'GODOT PHONE ACT 1 tap' 'noise' 'GODOT PHONE ACT 2 back' 'GODOT PHONE visit 1 length 31 s SLOW' \
    'GODOT PHONE visit 2 length 12 s' >"$d/acts.log"
  got="$(act_lines "$d/acts.log" | tr '\n' ',')"
  if [ "$got" = "1 tap,2 back," ]; then echo "PASS self-test act-markers"; else echo "FAIL self-test act-markers (got: $got)"; bad=1; fi
  got="$(slow_lines "$d/acts.log")"
  if [ "$got" = 'GODOT PHONE visit 1 length 31 s SLOW' ]; then echo "PASS self-test slow-flagged"; else echo "FAIL self-test slow-flagged (got: $got)"; bad=1; fi
  # the :godot pid from ps text.
  printf '%s\n' 'u0_a99 1234 100 1 0 0 0 S com.thumbparty.app.godottest' 'u0_a99 1300 100 1 0 0 0 S com.thumbparty.app.godottest:godot' >"$d/ps.txt"
  got="$(godot_pid "$d/ps.txt")"
  if [ "$got" = 1300 ]; then echo "PASS self-test godot-pid"; else echo "FAIL self-test godot-pid (got: $got)"; bad=1; fi
  # the Godot look define: unset means night, a set value wins, an empty one follows the night; an unknown name is bad use.
  got="$(unset GODOT_LOOK; look_define || true)"
  if [ "$got" = '--dart-define=GODOT_LOOK=night' ]; then echo "PASS self-test look-default-night"; else echo "FAIL self-test look-default-night (got: $got)"; bad=1; fi
  got="$(GODOT_LOOK=day look_define || true)"
  if [ "$got" = '--dart-define=GODOT_LOOK=day' ]; then echo "PASS self-test look-set-wins"; else echo "FAIL self-test look-set-wins (got: $got)"; bad=1; fi
  got="$(GODOT_LOOK= look_define || true)"
  if [ "$got" = '--dart-define=GODOT_LOOK=' ]; then echo "PASS self-test look-empty-follows"; else echo "FAIL self-test look-empty-follows (got: $got)"; bad=1; fi
  if (GODOT_LOOK=dusk look_define) >/dev/null 2>&1; then echo "FAIL self-test look-unknown-rejected"; bad=1; else echo "PASS self-test look-unknown-rejected"; fi
  # the system bar state from a dumpsys file: shown, hidden (the statusBars line is ignored), unknown; a control line alone is unknown.
  printf '%s\n' 'InsetsSource id=56d20001 type=navigationBars frame=[0,1529][2560,1600] visible=true flags=SUPPRESS_SCRIM|ANIMATE_RESIZING sideHint=BOTTOM' >"$d/bars-shown.txt"
  printf '%s\n' 'InsetsSource id=56d20001 type=navigationBars frame=[0,1600][2560,1600] visible=false flags=SUPPRESS_SCRIM' 'InsetsSource id=56d20002 type=statusBars frame=[0,0][2560,80] visible=true' >"$d/bars-hidden.txt"
  printf '%s\n' 'mCurrentFocus=Window{1 u0 com.example}' >"$d/bars-unknown.txt"
  printf '%s\n' 'InsetsSourceControl id=56d20001 type=navigationBars visible=true' >"$d/bars-control.txt"
  for c in "bars-shown|bars-shown.txt|shown" "bars-hidden|bars-hidden.txt|hidden" "bars-unknown|bars-unknown.txt|unknown" \
    "bars-control-only|bars-control.txt|unknown"; do
    IFS='|' read -r name file want <<<"$c"
    got="$(bars_state "$d/$file" || true)"
    if [ "$got" = "$want" ]; then echo "PASS self-test $name"; else echo "FAIL self-test $name (got: $got)"; bad=1; fi
  done
  return "$bad"
}

if [ "${1:-}" = --self-test ]; then
  self_test
  exit $?
fi

# Bad use first (exit 2), before any adb or flutter step.
[ $# -ge 1 ] || { echo "usage: godot-phone-night.sh <pack.pck>" >&2; exit 2; }
case "${GODOT_HOLD_S:-12}" in
  '' | *[!0-9]*) echo "GODOT_HOLD_S must be whole seconds (got: ${GODOT_HOLD_S:-})" >&2; exit 2 ;;
esac
look_arg="$(look_define)" || exit 2
pack="$1"
start=$SECONDS
fail() { echo "FAIL godot phone night: $1"; exit 1; }
[ -f "$pack" ] || fail "pack missing"
got_sha="$(sha256sum "$pack" | awk '{ print $1 }')"
[ "$got_sha" = "$want_sha" ] || fail "pack sha256 differs from the expected one"
pack_abs="$(cd "$(dirname "$pack")" && pwd)/$(basename "$pack")"
if command -v cygpath >/dev/null 2>&1; then pack_abs="$(cygpath -m "$pack_abs")"; fi

# The heavy machine lock, taken as emu-night takes it, before the clock for the cap runs.
if [ -f tools/machine-lock.sh ]; then
  . tools/machine-lock.sh
  lock_max="${GODOT_PHONE_NIGHT_LOCK_MAX_S:-1800}"
  case "$lock_max" in '' | *[!0-9]*) lock_max=1800 ;; esac
  MACHINE_LOCK_MAX_S=$lock_max machine_lock godot-phone-night || fail "heavy lock not free (held by ${MACHINE_LOCK_HOLDER_INFO:-unknown})"
fi
start=$SECONDS

serial="${ANDROID_SERIAL:-}"
if [ -z "$serial" ]; then
  serial="$(adb_t devices 2>/dev/null | tr -d '\r' | awk '$1 ~ /^emulator-/ && $2 == "device" { print $1; exit }' || true)"
fi
[ -n "$serial" ] || fail "no device (no ANDROID_SERIAL and no running emulator)"
state="$(adb_t -s "$serial" get-state 2>/dev/null | tr -d '\r' | head -n 1 || true)"
[ "$state" = device ] || fail "device not ready (get-state: ${state:-no answer})"

run_dir="controller_app/build/godotphone/run-$(date -u +%Y-%m-%d-%H%M%S)"
mkdir -p "$run_dir"
log="$run_dir/drive.log"
logcat="$run_dir/logcat.txt"
actor_out="$run_dir/actor.txt"
: >"$actor_out"
actor_pid=''
cleanup() {
  if [ -n "$actor_pid" ]; then kill "$actor_pid" 2>/dev/null || true; fi
  if declare -F machine_lock_release >/dev/null; then machine_lock_release; fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

scrub() { # <file>: replaces the device serial with <device> in a kept log
  local f="$1"
  [ -f "$f" ] || return 0
  awk -v s="$serial" '{ while ((i = index($0, s)) > 0) $0 = substr($0, 1, i - 1) "<device>" substr($0, i + length(s)); print }' \
    "$f" >"$f.tmp" && mv "$f.tmp" "$f"
}

adb_t -s "$serial" logcat -c >/dev/null 2>&1 || true
left=$((cap - (SECONDS - start)))
[ "$left" -gt 0 ] || fail "cap reached"
export GODOT_TEST=true GODOT_TEST_PCK="$pack_abs"
hold="${GODOT_HOLD_S:-12}"
defines=(--dart-define=GODOT_TEST=true --dart-define=GODOT_HOST=true "--dart-define=GODOT_HOLD_S=$hold" "$look_arg")
target=integration_test/godot_night_phone_test.dart
set +e
(cd controller_app && timeout "$left" flutter build apk --profile --target="$target" "${defines[@]}") >"$log" 2>&1
bcode=$?
set -e
if [ "$bcode" != 0 ]; then
  scrub "$log"
  if [ "$bcode" = 124 ]; then fail "cap reached"; fi
  fail "build failed (log $log)"
fi

# actor: reads the drive log for ACT markers and acts on the device; one result line per action in $actor_out.
actor() {
  local seen=0 n visit action cx cy pid ok
  while true; do
    n="$(act_lines "$log" | wc -l | tr -d ' ')"
    while [ "$seen" -lt "$n" ]; do
      seen=$((seen + 1))
      read -r visit action <<<"$(act_lines "$log" | sed -n "${seen}p")"
      timeout 15 adb -s "$serial" exec-out screencap -p >"$run_dir/visit-$visit.png" 2>/dev/null || true
      [ -s "$run_dir/visit-$visit.png" ] || rm -f "$run_dir/visit-$visit.png"
      adb_t -s "$serial" shell dumpsys window 2>/dev/null | tr -d '\r' | grep 'InsetsSource id=' >"$run_dir/bars-$visit.txt" || true
      echo "BARS $visit $(bars_state "$run_dir/bars-$visit.txt")" >>"$actor_out"
      adb_t -s "$serial" logcat -d >"$logcat" 2>/dev/null || true
      case "$action" in
        tap)
          if grep -q 'GODOT-BUTTON leave ' "$logcat"; then echo 'LEAVE-BUTTON ok' >>"$actor_out"; else echo 'LEAVE-BUTTON missing' >>"$actor_out"; fi
          if read -r cx cy <<<"$(button_center "$logcat" start)" && [ -n "${cx:-}" ]; then
            adb_t -s "$serial" shell input tap "$cx" "$cy" >/dev/null 2>&1 && echo "ACTED $visit tap ok ($cx,$cy)" >>"$actor_out" \
              || echo "FAIL adb tap failed" >>"$actor_out"
          else
            echo "FAIL start button not in logcat" >>"$actor_out"
          fi
          ;;
        back)
          adb_t -s "$serial" shell input keyevent KEYCODE_BACK >/dev/null 2>&1 && echo "ACTED $visit back ok" >>"$actor_out" \
            || echo "FAIL adb back failed" >>"$actor_out"
          ;;
        kill)
          adb_t -s "$serial" shell ps -A 2>/dev/null | tr -d '\r' >"$run_dir/ps.txt" || true
          pid="$(godot_pid "$run_dir/ps.txt")"
          ok=''
          if [ -z "$pid" ]; then
            echo "FAIL no :godot process to kill" >>"$actor_out"
          else
            adb_t -s "$serial" shell kill "$pid" >/dev/null 2>&1 && ok='kill'
            if [ -z "$ok" ]; then adb_t -s "$serial" shell run-as "$pkg" kill "$pid" >/dev/null 2>&1 && ok='run-as kill'; fi
            if [ -z "$ok" ]; then adb_t -s "$serial" shell am kill "$pkg" >/dev/null 2>&1 && ok='am kill'; fi
            if [ -n "$ok" ]; then echo "ACTED $visit kill ok ($ok)" >>"$actor_out"; else echo "FAIL could not kill :godot" >>"$actor_out"; fi
          fi
          ;;
        *) echo "ACTED $visit $action ok" >>"$actor_out" ;;
      esac
    done
    sleep 1
  done
}

left=$((cap - (SECONDS - start)))
[ "$left" -gt 0 ] || fail "cap reached"
actor &
actor_pid=$!
set +e
(cd controller_app && timeout "$left" flutter drive --profile \
  --use-application-binary=build/app/outputs/flutter-apk/app-profile.apk \
  --driver=test_driver/integration_test.dart --target="$target" -d "$serial" "${defines[@]}") >>"$log" 2>&1
code=$?
set -e
sleep 2
kill "$actor_pid" 2>/dev/null || true
actor_pid=''
timeout "$adb_secs" adb -s "$serial" logcat -d >"$logcat" 2>/dev/null || true
scrub "$log"
scrub "$logcat"
scrub "$actor_out"
grep 'GODOT PHONE' "$log" || true
result="$(verdict "$log" "$actor_out" "$code" "$logcat" || true)"
slow="$(slow_lines "$log" | wc -l | tr -d ' ')"
if [ "$result" = PASS ]; then
  echo "PASS godot phone night ($((SECONDS - start))s, run $run_dir, slow visits $slow)"
  exit 0
fi
echo "FAIL godot phone night: ${result#FAIL } (log $log, slow visits $slow)"
exit 1
