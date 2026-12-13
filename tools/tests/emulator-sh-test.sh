#!/usr/bin/env bash
# Tests tools/emulator.sh start and stop against a fake Android SDK (ANDROID_HOME): no real emulator or
# adb device is used, and every fake call returns at once.
#
#   bash tools/tests/emulator-sh-test.sh
#
# Cases:
#   start-fails-fast  a launcher that exits 3 at once: exit 1 within 15 s, message has "code 3" and the last log line
#   stop-waits        the serial stays listed for 2 polls after "emu kill", then drops: "Stopped emulator-5554."
#   stop-never-drops  the serial never drops (EMULATOR_STOP_SECS=4): exit 1, "still listed 4 s after emu kill"
#   stop-two-devices  two serials listed, no ANDROID_SERIAL: nonzero exit, both named, no "No emulator", nothing killed
#   stop-serial-chosen  two listed, ANDROID_SERIAL=emulator-5556: that one is killed and "Stopped emulator-5556."
#   stop-serial-flag  the kill carries -s itself (emu_target is written from the -s argument only)
#   stop-physical-only  only a phone listed: "No emulator is running.", exit 0, nothing killed
#   stop-physical-serial  ANDROID_SERIAL names the phone: exit 2, nothing killed
#   boot-with-phone  emulator and phone listed: the boot loop asks the emulator with -s, "Booted: emulator-5554"
#   start-listed-offline  emulator listed offline before start: exit 1, names it and "offline", says to run stop first, no launch
#   start-uses-listed-emulator  a ready emulator and a phone listed: nothing launched, "Booted: emulator-5554"
#   boot-exits-while-booting  the emulator is listed for one poll, then gone, and the launcher exits 3: exit 1 within 20 s, "code 3", no "Booted"
#   start-offline-then-exits  emulator listed offline only after launch, launcher exits 3: exit 1 with "code 3", no "Booted"
# Prints PASS <case> / FAIL <case> (captured output indented) and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
repo="$(pwd)"
work="$(mktemp -d)"
sdk="$work/sdk"
state="$work/state"
mkdir -p "$sdk/platform-tools" "$sdk/emulator" "$state" "$work/tmp"
out="$work/out.txt"

# Fake adb. "up" in the state folder means a device is listed; "killed" (a poll counter) starts at "emu kill"
# and the serial stays in "devices" for FAKE_LISTED_POLLS polls after that.
cat > "$sdk/platform-tools/adb" <<'EOF'
#!/usr/bin/env bash
S="$FAKE_STATE"
target=""
if [ "$1" = "-s" ]; then
  target="$2"
  shift 2
fi
case "$1" in
  devices)
    echo "List of devices attached"
    if [ -f "$S/killed" ]; then
      n=$(cat "$S/killed")
      n=$((n + 1))
      echo "$n" > "$S/killed"
      [ "$n" -le "${FAKE_LISTED_POLLS:-0}" ] && printf 'emulator-5554\tdevice\n'
    elif [ -f "$S/up" ] && [ -n "${FAKE_DROP_AFTER:-}" ]; then
      # FAKE_DROP_AFTER=N: listed for the first N calls once "up" exists, then not at all. Counted in "drops".
      n=$(cat "$S/drops" 2> /dev/null || echo 0)
      n=$((n + 1))
      echo "$n" > "$S/drops"
      [ "$n" -le "$FAKE_DROP_AFTER" ] && printf 'emulator-5554\tdevice\n'
    elif [ -f "$S/up" ]; then
      if [ -n "${FAKE_ONLY_PHONE:-}" ]; then
        printf 'R58TEST01\tdevice\n'
      elif [ -n "${FAKE_OFFLINE:-}" ]; then
        printf 'emulator-5554\toffline\n'
      else
        printf 'emulator-5554\tdevice\n'
        [ -n "${FAKE_EXTRA:-}" ] && printf 'emulator-5556\tdevice\n'
        [ -n "${FAKE_PHONE:-}" ] && printf 'R58TEST01\tdevice\n'
      fi
    fi
    exit 0 ;;
  get-state)
    # Like real adb: with two devices and no serial chosen, get-state fails.
    [ -n "${FAKE_EXTRA:-}" ] && [ -z "$target" ] && [ -z "${ANDROID_SERIAL:-}" ] && exit 1
    [ -n "${FAKE_PHONE:-}" ] && [ -z "$target" ] && [ -z "${ANDROID_SERIAL:-}" ] && exit 1
    [ -n "${FAKE_OFFLINE:-}" ] && exit 1
    [ -f "$S/up" ] && [ ! -f "$S/killed" ] && { echo device; exit 0; }; exit 1 ;;
  get-serialno) echo emulator-5554 ;;
  emu) echo "${target:-${ANDROID_SERIAL:-}}" > "$S/emu_serial"; echo "$target" > "$S/emu_target"; echo 0 > "$S/killed" ;;
  shell)
    case "$2" in
      getprop)
        # FAKE_BOOT_NEEDS_S: only a call aimed at the emulator with -s sees the boot finish.
        if [ -n "${FAKE_BOOT_NEEDS_S:-}" ] && [ "$target" != emulator-5554 ]; then exit 1; fi
        # FAKE_NEVER_BOOTS: the boot never finishes.
        if [ -n "${FAKE_NEVER_BOOTS:-}" ]; then echo 0; else echo 1; fi ;;
      wm) echo "Physical size: 1x1" ;;
    esac ;;
  wait-for-device) exit 0 ;;
esac
exit 0
EOF
# Fake emulator: prints a line and exits 3 at once. FAKE_LAUNCH_UP=1 touches "up" first (listed only after launch);
# with FAKE_DROP_AFTER it exits only once an adb poll has seen the emulator (the "drops" counter file exists).
cat > "$sdk/emulator/emulator" <<'EOF'
#!/usr/bin/env bash
if [ -n "${FAKE_LAUNCH_UP:-}" ]; then touch "$FAKE_STATE/up"; fi
if [ -n "${FAKE_DROP_AFTER:-}" ]; then
  for _ in $(seq 1 100); do [ -f "$FAKE_STATE/drops" ] && break; sleep 0.1; done
fi
echo "first line"
echo "emulator: no usable GPU"
exit 3
EOF
chmod +x "$sdk/platform-tools/adb" "$sdk/emulator/emulator"

fails=0
verdict() { # <case> <ok 0/1>
  if [ "$2" = 1 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1 (exit $rc)"
    sed 's/^/    out: /' "$out"
    fails=$((fails + 1))
  fi
}
run() { # <args...>: emulator.sh with the fake SDK, bounded
  ANDROID_HOME="$sdk" FAKE_STATE="$state" TMPDIR="$work/tmp" timeout "${RUN_TIMEOUT:-100}" bash "$repo/tools/emulator.sh" "$@" > "$out" 2>&1
  rc=$?
}

# start: the launcher dies at once, no device is ever listed.
SECONDS=0
run start
took=$SECONDS
ok=0
[ "$rc" = 1 ] && [ "$took" -le 15 ] && grep -q 'code 3' "$out" && grep -q 'emulator: no usable GPU' "$out" && ok=1
verdict start-fails-fast "$ok"

# stop: the serial is listed for 2 polls after "emu kill", then gone.
touch "$state/up"
FAKE_LISTED_POLLS=2 run stop
ok=0
[ "$rc" = 0 ] && grep -q '^Stopped emulator-5554\.$' "$out" && ok=1
verdict stop-waits "$ok"

# stop: the serial never drops.
rm -f "$state/killed"
FAKE_LISTED_POLLS=999 EMULATOR_STOP_SECS=4 run stop
ok=0
[ "$rc" = 1 ] && grep -q 'emulator-5554 still listed 4 s after emu kill' "$out" && ok=1
verdict stop-never-drops "$ok"

# stop: two devices listed, no ANDROID_SERIAL: fail, name them, kill nothing.
rm -f "$state/killed" "$state/emu_serial"
FAKE_EXTRA=1 run stop
ok=0
[ "$rc" != 0 ] && ! grep -q 'No emulator' "$out" && grep -q 'emulator-5554' "$out" && grep -q 'emulator-5556' "$out" &&
  grep -q 'ANDROID_SERIAL' "$out" && [ ! -f "$state/killed" ] && ok=1
verdict stop-two-devices "$ok"

# stop: two devices listed, ANDROID_SERIAL picks the second: it is the one killed.
rm -f "$state/killed" "$state/emu_serial"
ANDROID_SERIAL=emulator-5556 FAKE_EXTRA=1 run stop
ok=0
[ "$rc" = 0 ] && grep -q '^Stopped emulator-5556\.$' "$out" && [ "$(cat "$state/emu_serial" 2> /dev/null)" = emulator-5556 ] && ok=1
verdict stop-serial-chosen "$ok"

# stop: the kill line must carry -s itself (emu_target is written from the -s argument only).
[ "$(cat "$state/emu_target" 2> /dev/null)" = emulator-5556 ] && ok=1 || ok=0
rc=0
verdict stop-serial-flag "$ok"

# stop: only a phone is listed: nothing to stop, nothing killed, quick.
rm -f "$state/killed" "$state/emu_serial" "$state/emu_target"
SECONDS=0
FAKE_ONLY_PHONE=1 run stop
took=$SECONDS
ok=0
[ "$rc" = 0 ] && grep -q '^No emulator is running\.$' "$out" && [ ! -f "$state/emu_target" ] && [ ! -f "$state/killed" ] && [ "$took" -le 5 ] && ok=1
verdict stop-physical-only "$ok"

# stop: ANDROID_SERIAL names the phone: bad use (exit 2), nothing killed.
rm -f "$state/killed" "$state/emu_serial" "$state/emu_target"
ANDROID_SERIAL=R58TEST01 FAKE_ONLY_PHONE=1 run stop
ok=0
[ "$rc" = 2 ] && grep -q 'only stops emulators' "$out" && [ ! -f "$state/emu_target" ] && [ ! -f "$state/killed" ] && ok=1
verdict stop-physical-serial "$ok"

# start: an emulator and a phone are listed; only a call with -s emulator-5554 sees the boot finish.
rm -f "$state/killed" "$state/emu_serial" "$state/emu_target"
FAKE_PHONE=1 FAKE_BOOT_NEEDS_S=1 RUN_TIMEOUT=20 run start
ok=0
[ "$rc" = 0 ] && grep -q '^Booted: emulator-5554' "$out" && ok=1
verdict boot-with-phone "$ok"

# start: an emulator is listed offline before start: nothing launched, exit 1 and say to stop first.
rm -f "$state/killed" "$state/drops" "$work/tmp/thumbparty-emulator.log" "$work/tmp/thumbparty-emulator.log.rc"
touch "$state/up"
FAKE_OFFLINE=1 RUN_TIMEOUT=60 run start
ok=0
[ "$rc" = 1 ] && grep -q 'emulator-5554 offline' "$out" && grep -q 'run tools/emulator.sh stop first' "$out" &&
  ! grep -q 'code 3' "$out" && [ ! -f "$work/tmp/thumbparty-emulator.log" ] && ok=1
verdict start-listed-offline "$ok"

# start: a ready emulator and a phone are listed: the listed emulator is booted, nothing is launched.
rm -f "$state/killed" "$state/drops" "$work/tmp/thumbparty-emulator.log" "$work/tmp/thumbparty-emulator.log.rc"
touch "$state/up"
FAKE_PHONE=1 FAKE_BOOT_NEEDS_S=1 RUN_TIMEOUT=20 run start
ok=0
[ "$rc" = 0 ] && grep -q '^Booted: emulator-5554' "$out" && [ ! -f "$work/tmp/thumbparty-emulator.log" ] && ok=1
verdict start-uses-listed-emulator "$ok"

# start: the emulator is listed for one poll after the launch, then gone, and the launcher exits 3 while the
# boot never finishes: the boot loop stops at once (not at the 30 s timeout).
rm -f "$state/up" "$state/killed" "$state/drops" "$work/tmp/thumbparty-emulator.log" "$work/tmp/thumbparty-emulator.log.rc"
SECONDS=0
FAKE_LAUNCH_UP=1 FAKE_DROP_AFTER=1 FAKE_NEVER_BOOTS=1 RUN_TIMEOUT=30 run start
took=$SECONDS
ok=0
[ "$rc" = 1 ] && [ "$took" -le 20 ] && grep -q 'code 3' "$out" && ! grep -q 'Booted' "$out" && ok=1
verdict boot-exits-while-booting "$ok"

# start: the emulator shows offline only after the launch, and the launcher exits 3: exit 1 with the code, no "Booted".
rm -f "$state/up" "$state/killed" "$state/drops" "$work/tmp/thumbparty-emulator.log" "$work/tmp/thumbparty-emulator.log.rc"
FAKE_LAUNCH_UP=1 FAKE_OFFLINE=1 RUN_TIMEOUT=60 run start
ok=0
[ "$rc" = 1 ] && grep -q 'code 3' "$out" && ! grep -q 'Booted' "$out" && ok=1
verdict start-offline-then-exits "$ok"

rm -rf "$work"
[ "$fails" = 0 ] && echo "All emulator.sh cases passed." && exit 0
exit 1
