#!/usr/bin/env bash
# Tests tools/emu-night.sh without an emulator: its --self-test (the verdict function on canned logs)
# must pass, and a missing test file must fail with "test file missing" before any adb or emulator step
# (EMU_NIGHT_TEST_FILE points the script at a file that is not there).
#
#   bash tools/tests/emu-night-test.sh
#
# Output is captured in fixed files under tv_test_app/build/emu/ (untracked, overwritten each run).
# Prints PASS <case> / FAIL <case> (captured output indented) and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
dir=tv_test_app/build/emu
mkdir -p "$dir/nobin"
out="$dir/emu-night-test.out"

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

bash tools/emu-night.sh --self-test >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && ! grep -q '^FAIL' "$out" && [ "$(grep -c '^PASS self-test' "$out")" -ge 7 ] && ok=1
verdict self-test "$ok"

# The test file must not exist; the empty nobin folder keeps any adb off the PATH-first lookup.
EMU_NIGHT_TEST_FILE="$dir/no-such-test.dart" PATH="$dir/nobin:$PATH" bash tools/emu-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: test file missing' "$out" && ok=1
verdict test-file-missing "$ok"

# The --phone-host verdict cases on canned logs, then a missing phone-host test file.
bash tools/emu-night.sh --self-test --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && ! grep -q '^FAIL' "$out" && [ "$(grep -c '^PASS self-test' "$out")" -ge 7 ] && ok=1
verdict phone-self-test "$ok"

EMU_NIGHT_TEST_FILE="$dir/no-such-test.dart" PATH="$dir/nobin:$PATH" bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: test file missing' "$out" && ok=1
verdict phone-test-file-missing "$ok"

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

# A failing device test must make the script exit non-zero and print FAIL (phone mode, matching AVD).
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=1 FAKE_FLUTTER_OUT=$'EMU PHONE first stop\n00:30 +1 -1: Some tests failed.' \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: ' "$out" && ok=1
verdict phone-test-failure-exits-nonzero "$ok"

# The same fakes with a good log pass on a matching AVD.
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && grep -q '^PASS emulator night' "$out" && ok=1
verdict phone-matching-avd-passes "$ok"

# A running emulator of another AVD is not used: no match, the (fake) launcher starts nothing, so "no device".
FAKE_AVD=m8_pixel_tablet FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: no device' "$out" && ok=1
verdict wrong-avd-not-used "$ok"

# A launcher that fails with a message: the FAIL line carries the last non-empty line of the start output.
cat >"$fake/emulator-gpu-fail" <<'EOF'
#!/usr/bin/env bash
printf 'emulator: no usable GPU\n\n'
exit 1
EOF
chmod +x "$fake/emulator-gpu-fail"
FAKE_AVD=m8_pixel_tablet FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-gpu-fail" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: no device (emulator start: emulator: no usable GPU)' "$out" && ok=1
verdict start-failure-reason-in-fail-line "$ok"

# A launcher that exits 0 and says "Booted", but no ready emulator of the AVD shows up: the FAIL line says so
# and does not repeat the "Booted" text.
cat >"$fake/emulator-booted-nothing" <<'EOF'
#!/usr/bin/env bash
printf 'Booted: emulator-5554 (1x1)\n'
exit 0
EOF
chmod +x "$fake/emulator-booted-nothing"
echo off >"$fake/state"
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-booted-nothing" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
echo on >"$fake/state"
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: no device (the emulator started, but no ready emulator runs AVD ' "$out" &&
  ! grep -q 'Booted' "$out" && ok=1
verdict start-ok-but-no-device-says-so "$ok"

# EMU_NIGHT_IMPELLER unset behaves as on: no flag, plain PASS line.
: >"$fake/flutter-args"
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && grep -qx 'PASS emulator night ([0-9]*s, emulator-5554)' "$out" &&
  grep -q '^test ' "$fake/flutter-args" && ! grep -q 'no-enable-impeller' "$fake/flutter-args" && ok=1
verdict impeller-unset-behaves-as-on "$ok"

# EMU_NIGHT_IMPELLER (Dec 12): off adds --no-enable-impeller to the flutter test call and marks the PASS line;
# on (the default) leaves the call and the PASS line as they were.
: >"$fake/flutter-args"
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" EMU_NIGHT_IMPELLER=off \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && grep -qx 'PASS emulator night ([0-9]*s, emulator-5554, impeller off)' "$out" &&
  grep -q -- '^test .*--no-enable-impeller' "$fake/flutter-args" && ok=1
verdict impeller-off-adds-flag-and-pass-note "$ok"

: >"$fake/flutter-args"
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" EMU_NIGHT_IMPELLER=on \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && grep -qx 'PASS emulator night ([0-9]*s, emulator-5554)' "$out" &&
  grep -q '^test ' "$fake/flutter-args" && ! grep -q 'no-enable-impeller' "$fake/flutter-args" && ok=1
verdict impeller-on-unchanged "$ok"

# A bad EMU_NIGHT_IMPELLER value exits 2 with one line and never reaches adb (the trap adb records any call).
trapb="$(pwd)/$dir/trapbin"
mkdir -p "$trapb"
cat >"$trapb/adb" <<'EOF'
#!/usr/bin/env bash
echo called >>"$(dirname "$0")/touched"
exit 1
EOF
chmod +x "$trapb/adb"
: >"$trapb/touched"
EMU_NIGHT_IMPELLER=bogus PATH="$trapb:$fake:$PATH" EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" timeout 20 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 2 ] && grep -qx 'EMU_NIGHT_IMPELLER must be on or off (got: bogus)' "$out" && [ ! -s "$trapb/touched" ] && ok=1
verdict impeller-bogus-exits-2-before-adb "$ok"

# A failed app uninstall (adb's device-offline text) fails the run before flutter, with its reason.
FAKE_AVD=m7_android12 FAKE_UNINSTALL_RC=1 FAKE_UNINSTALL_OUT='adb.exe: device offline' FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: app uninstall failed' "$out" && ok=1
verdict phone-uninstall-failure-exits-nonzero "$ok"

# A device that stops answering (adb hangs, as when the emulator vanished on Dec 11) must end in a FAIL line
# that names the serial, within the 2 s adb limit and the 8 s test limit. The fake adb lists the device and
# answers the AVD name, then sleeps on every other call.
hang="$(pwd)/$dir/hangbin"
mkdir -p "$hang"
cat >"$hang/adb" <<'EOF'
#!/usr/bin/env bash
if [ "$1" = devices ]; then printf 'List of devices attached\nemulator-5554\tdevice\n'; exit 0; fi
if [ "$1" = -s ] && [ "$3" = emu ]; then printf 'm8_pixel_tablet\nOK\n'; exit 0; fi
exec sleep 20
EOF
chmod +x "$hang/adb"
EMU_NIGHT_ADB_SECS=2 EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$hang:$PATH" timeout 8 bash tools/emu-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: device emulator-5554 ' "$out" && ok=1
verdict get-state-hang-fails-with-serial "$ok"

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

: >"$fake/calls"
echo on >"$fake/state"
FAKE_AVD=m8_pixel_tablet FAKE_FLUTTER_RC=1 FAKE_FLUTTER_OUT='00:30 +0 -1: Some tests failed.' EMU_NIGHT_TEST_FILE="$dir/reuse-test.dart" \
  EMU_NIGHT_EMULATOR_SH="$rec" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: ' "$out" && ! grep -q '^start' "$fake/calls" && ! grep -q '^stop' "$fake/calls" && ok=1
verdict reused-emulator-not-stopped "$ok"

: >"$fake/calls"
echo off >"$fake/state"
FAKE_AVD=m8_pixel_tablet FAKE_FLUTTER_RC=1 FAKE_FLUTTER_OUT='00:30 +0 -1: Some tests failed.' EMU_NIGHT_TEST_FILE="$dir/reuse-test.dart" \
  EMU_NIGHT_EMULATOR_SH="$rec" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: ' "$out" && grep -qx 'start m8_pixel_tablet none' "$fake/calls" &&
  grep -qx 'stop emulator-5554' "$fake/calls" && ok=1
verdict started-emulator-stopped-by-serial "$ok"

# A same-AVD emulator still booting (4v2): adb lists it as offline, so find_serial misses it and start runs.
# The fake start only brings it to "device" (it starts nothing new). A FAIL must not stop it: this run did not start it.
offdir="$(pwd)/$dir/offbin"
mkdir -p "$offdir"
echo offline >"$offdir/state"
cat >"$offdir/adb" <<'EOF'
#!/usr/bin/env bash
state="$(dirname "$0")/state"
if [ "$1" = devices ]; then
  printf 'List of devices attached\n'
  case "$(cat "$state")" in
    offline) printf 'emulator-5554\toffline\n' ;;
    on) printf 'emulator-5554\tdevice\n' ;;
  esac
  exit 0
fi
if [ "$1" = -s ] && [ "$3" = emu ]; then printf 'm8_pixel_tablet\nOK\n'; exit 0; fi
if [ "$1" = -s ] && [ "$3" = get-state ]; then echo device; exit 0; fi
exit 0
EOF
cat >"$offdir/emulator-rec" <<'EOF'
#!/usr/bin/env bash
echo "$* ${ANDROID_SERIAL:-none}" >>"$(dirname "$0")/calls"
if [ "$1" = start ]; then echo on >"$(dirname "$0")/state"; fi
exit 0
EOF
chmod +x "$offdir/adb" "$offdir/emulator-rec"
: >"$offdir/calls"
FAKE_AVD=m8_pixel_tablet FAKE_FLUTTER_RC=1 FAKE_FLUTTER_OUT='00:30 +0 -1: Some tests failed.' EMU_NIGHT_TEST_FILE="$dir/reuse-test.dart" \
  EMU_NIGHT_EMULATOR_SH="$offdir/emulator-rec" PATH="$offdir:$fake:$PATH" timeout 100 bash tools/emu-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: ' "$out" && grep -qx 'start m8_pixel_tablet none' "$offdir/calls" &&
  ! grep -q '^stop' "$offdir/calls" && ok=1
verdict booting-same-avd-not-stopped "$ok"

[ "$fails" = 0 ] || exit 1
