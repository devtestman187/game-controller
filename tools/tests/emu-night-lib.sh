# The shared setup of the emu-night tests (emu-night-test.sh, emu-night-lock-test.sh): sourced, never run on its own.
# It is not named *-test.sh, so tools/selftest.sh does not run it.
#
# The caller cds to the repo root and sets dir (its build folder) before sourcing this file.
# A caller gets: fails, verdict, out, rc, fake (the fake adb, flutter and launcher folder), phone_ok, trapb (a
# folder whose adb records any call), rec (a launcher that records its calls) and $dir/reuse-test.dart.
mkdir -p "$dir/nobin"
out="$dir/emu-night-test.out"
# The night takes the machine-wide heavy lock; the tests use their own folder under $dir, never the real one.
export MACHINE_LOCK_DIR="$(pwd)/$dir/lockroot/heavy"
unset MACHINE_LOCK_OWNER MACHINE_LOCK_SKIP
# Each test's nights log in its own folder: the two tests run side by side, and one shared log let one empty it
# while the other read its verdict (Dec 19: a rare "no first stop line" in emu-night-test.sh).
export EMU_NIGHT_LOG_DIR="$dir/night"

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

# Fake adb, flutter and emulator launcher: no real device is needed. FAKE_AVD is the AVD name the one
# running "emulator-5554" reports; FAKE_FLUTTER_RC is the exit code and FAKE_FLUTTER_OUT the log text of flutter.
# The fake device is on while $fake/state says on: the launcher turns it on, "emu kill" turns it off.
# "getprop sys.boot_completed" prints 1; "uninstall" prints FAKE_UNINSTALL_OUT (default Success), exit FAKE_UNINSTALL_RC (default 0).
fake="$(pwd)/$dir/fakebin"
mkdir -p "$fake"
echo on >"$fake/state"
cat >"$fake/adb" <<'EOF'
#!/usr/bin/env bash
state="$(dirname "$0")/state"
if [ "$1" = devices ]; then
  printf 'List of devices attached\n'
  if [ "$(cat "$state")" = on ]; then printf 'emulator-5554\tdevice\n'; fi
  exit 0
fi
if [ "$1" = -s ] && [ "$3" = emu ] && [ "$4" = kill ]; then echo off >"$state"; exit 0; fi
if [ "$1" = -s ] && [ "$3" = emu ]; then printf '%s\nOK\n' "$FAKE_AVD"; exit 0; fi
if [ "$1" = -s ] && [ "$3" = shell ] && [ "$4" = getprop ]; then echo 1; exit 0; fi
if [ "$1" = -s ] && [ "$3" = get-state ]; then if [ "$(cat "$state")" = on ]; then echo device; exit 0; fi; echo "error: device offline"; exit 1; fi
if [ "$1" = -s ] && [ "$3" = uninstall ]; then printf '%s\n' "${FAKE_UNINSTALL_OUT:-Success}"; exit "${FAKE_UNINSTALL_RC:-0}"; fi
exit 0
EOF
cat >"$fake/flutter" <<'EOF'
#!/usr/bin/env bash
echo "$*" >>"$(dirname "$0")/flutter-args"
if [ -d "$MACHINE_LOCK_DIR" ]; then echo held >>"$(dirname "$0")/lock-seen"; else echo free >>"$(dirname "$0")/lock-seen"; fi
printf '%s\n' "$FAKE_FLUTTER_OUT"
exit "${FAKE_FLUTTER_RC:-0}"
EOF
cat >"$fake/emulator-launcher" <<'EOF'
#!/usr/bin/env bash
echo on >"$(dirname "$0")/state"
exit 0
EOF
chmod +x "$fake/adb" "$fake/flutter" "$fake/emulator-launcher"
phone_ok=$'EMU PHONE first stop\nEMU LATCH ok L1 L2 L3 L4\n00:30 +2: All tests passed!'

# The trap adb: any call to it is recorded in $trapb/touched (the caller clears that file).
trapb="$(pwd)/$dir/trapbin"
mkdir -p "$trapb"
cat >"$trapb/adb" <<'EOF'
#!/usr/bin/env bash
echo called >>"$(dirname "$0")/touched"
exit 1
EOF
chmod +x "$trapb/adb"

# Reuse and cleanup (4v1): a FAIL stops only an emulator this run started. The recording launcher appends
# "<args> <ANDROID_SERIAL or none>" to calls on each call. Reuse: a ready emulator with the AVD is used, so
# no start and no stop. Started: no emulator, so start, and the cleanup stop names the started serial.
rec="$fake/emulator-rec"
cat >"$rec" <<'EOF'
#!/usr/bin/env bash
echo "$* ${ANDROID_SERIAL:-none}" >>"$(dirname "$0")/calls"
if [ "$1" = start ]; then echo on >"$(dirname "$0")/state"; fi
exit 0
EOF
chmod +x "$rec"
: >"$dir/reuse-test.dart"
