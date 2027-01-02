#!/usr/bin/env bash
# Tests the heavy-lock cases of tools/emu-night.sh without an emulator (S5): the night holds the machine lock while
# its test runs and releases it on pass and on fail; a held lock makes the night wait, and a holder past the limit
# gives the "waited" FAIL; a child the night starts re-enters the lock; another AVD is named in the no-device FAIL.
# Split from emu-night-test.sh (Dec 14) so each script stays well under the 120 s limit; the shared setup is in
# tools/tests/emu-night-lib.sh.
#
#   bash tools/tests/emu-night-lock-test.sh
#
# Output is captured in fixed files under tv_test_app/build/emu-lock/ (untracked, overwritten each run).
# Prints PASS <case> / FAIL <case> (captured output indented) and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
dir=tv_test_app/build/emu-lock
. tools/tests/emu-night-lib.sh

# The heavy lock (S5). The fake flutter records whether the lock dir exists while the test runs.
: >"$fake/lock-seen"
echo on >"$fake/state"
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && grep -q '^PASS emulator night' "$out" && grep -qx held "$fake/lock-seen" && [ ! -d "$MACHINE_LOCK_DIR" ] && ok=1
verdict lock-held-during-night-and-gone-after-pass "$ok"

# That night logged in this test's own folder, not in one the other emu-night test writes too.
ok=0
grep -q 'EMU LATCH ok' "$dir/night/emu-night.log" 2>/dev/null && grep -q 'EMU LATCH ok' "$out" && ok=1
verdict night-log-is-this-tests-own "$ok"

: >"$fake/lock-seen"
FAKE_AVD=m8_pixel_tablet FAKE_FLUTTER_RC=1 FAKE_FLUTTER_OUT='00:30 +0 -1: Some tests failed.' EMU_NIGHT_TEST_FILE="$dir/reuse-test.dart" \
  EMU_NIGHT_EMULATOR_SH="$rec" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: ' "$out" && grep -qx held "$fake/lock-seen" && [ ! -d "$MACHINE_LOCK_DIR" ] && ok=1
verdict lock-gone-after-fail-exit "$ok"
# emu-night-test.sh runs beside this one: a shared log mixes their lines and fails either of them by chance.
ok=0
grep -qF "(log $dir/night/emu-night.log)" "$out" && ok=1
verdict log-in-the-tests-own-folder "$ok"

# A lock held by a live process (this test's own pid) makes the night wait; the cap clock starts after the wait.
# The releaser holds the lock 15 s. The 100 s cap never trips. N < 15 needs the night's own work under 15 s
# (about 2 s when idle). The night's own seconds N come from its PASS line: a clock started before the lock
# gives N >= 15 (the wait is inside it); a clock started after the lock gives the night alone, so N < 15.
hold_lock() { mkdir -p "$MACHINE_LOCK_DIR"; echo "$$" >"$MACHINE_LOCK_DIR/pid"; echo "held-by-test since 00:00:00 in /x" >"$MACHINE_LOCK_DIR/info"; }
hold_lock
(sleep 15; rm -rf "$MACHINE_LOCK_DIR") &
releaser=$!
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" MACHINE_LOCK_POLL_S=1 EMU_NIGHT_CAP_SECS=100 \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 60 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
wait "$releaser"
n="$(sed -n 's/^PASS emulator night (\([0-9][0-9]*\)s,.*/\1/p' "$out")"
echo "held-lock night seconds N=${n:-none}"
ok=0
[ "$rc" = 0 ] && grep -q 'waits for the heavy step' "$out" && [ -n "$n" ] && [ "$n" -lt 15 ] && [ ! -d "$MACHINE_LOCK_DIR" ] && ok=1
verdict held-lock-waits-and-cap-clock-starts-after "$ok"

# Held past EMU_NIGHT_LOCK_MAX_S: the waited line, exit 1, no adb call, and the holder's lock stays.
: >"$trapb/touched"
hold_lock
EMU_NIGHT_LOCK_MAX_S=2 MACHINE_LOCK_POLL_S=1 PATH="$trapb:$fake:$PATH" EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" \
  timeout 60 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: waited [0-9]*s for the heavy lock held by held-by-test since 00:00:00 in /x' "$out" &&
  [ ! -s "$trapb/touched" ] && [ "$(cat "$MACHINE_LOCK_DIR/pid")" = "$$" ] && ok=1
verdict held-past-limit-gives-waited-line "$ok"
rm -rf "$MACHINE_LOCK_DIR"

# Re-entrancy: a child the night starts (the stub launcher) sources machine-lock.sh and calls machine_lock. It must
# return at once (timeout 20 would end a deadlock), and see the night's own pid as the owner.
cat >"$fake/emulator-child-lock" <<'EOF'
#!/usr/bin/env bash
. "$(dirname "$0")/../../../../tools/machine-lock.sh"
MACHINE_LOCK_POLL_S=1 MACHINE_LOCK_MAX_S=3 machine_lock child || { echo "child-gave-up" >>"$(dirname "$0")/child-seen"; exit 1; }
echo "child-ok owner=${MACHINE_LOCK_OWNER:-none} pid=$(cat "$MACHINE_LOCK_DIR/pid" 2>/dev/null) self=$$" >>"$(dirname "$0")/child-seen"
if [ "$1" = start ]; then echo on >"$(dirname "$0")/state"; fi
exit 0
EOF
chmod +x "$fake/emulator-child-lock"
: >"$fake/child-seen"
echo off >"$fake/state"
FAKE_AVD=m7_android12 FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-child-lock" PATH="$fake:$PATH" timeout 20 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
c_owner="$(sed -n 's/^child-ok owner=\([0-9]*\) pid=.*/\1/p' "$fake/child-seen")"
c_pid="$(sed -n 's/^child-ok owner=[0-9]* pid=\([0-9]*\) self=.*/\1/p' "$fake/child-seen")"
c_self="$(sed -n 's/.* self=\([0-9]*\)$/\1/p' "$fake/child-seen")"
[ "$rc" = 0 ] && [ -n "$c_owner" ] && [ "$c_owner" = "$c_pid" ] && [ "$c_owner" != "$c_self" ] &&
  ! grep -q 'child-gave-up' "$fake/child-seen" && ok=1
verdict child-machine-lock-returns-at-once "$ok"
echo on >"$fake/state"

# Another AVD is ready (the fake device runs m8_pixel_tablet, the phone night wants m7_android12): the FAIL line
# names it, and the run never stops it (no emu kill: the device state stays on).
echo on >"$fake/state"
FAKE_AVD=m8_pixel_tablet FAKE_FLUTTER_RC=0 FAKE_FLUTTER_OUT="$phone_ok" \
  EMU_NIGHT_EMULATOR_SH="$fake/emulator-launcher" PATH="$fake:$PATH" timeout 100 bash tools/emu-night.sh --phone-host >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL emulator night: no device: another AVD (m8_pixel_tablet, emulator-5554) is running; stop it first (tools/emulator.sh stop)' "$out" &&
  [ "$(cat "$fake/state")" = on ] && ok=1
verdict other-avd-named-in-no-device-fail "$ok"

[ "$fails" = 0 ] || exit 1
