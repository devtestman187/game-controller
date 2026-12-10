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

[ "$fails" = 0 ] || exit 1
