#!/usr/bin/env bash
# Tests tools/godot-phone-night.sh without a device: its --self-test (the verdict, the button centre, the markers and
# the :godot pid on canned text) must pass, and bad use (no pack, a bad hold, a missing pack, a wrong pack sha) must stop
# before any adb or flutter step.
#
#   bash tools/tests/godot-phone-night-test.sh
#
# Output is captured in a fixed file under controller_app/build/godotphone/ (untracked, overwritten each run).
# Prints PASS <case> / FAIL <case> (captured output indented) and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
dir=controller_app/build/godotphone
mkdir -p "$dir"
out="$dir/test-out.txt"
bad=0
verdict() { # <case> <1 if ok>
  if [ "$2" = 1 ]; then
    echo "PASS $1"
  else
    echo "FAIL $1"
    sed 's/^/    /' "$out"
    bad=1
  fi
}

bash tools/godot-phone-night.sh --self-test >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && ! grep -q '^FAIL' "$out" && [ "$(grep -c '^PASS self-test' "$out")" -ge 14 ] && ok=1
verdict self-test "$ok"

bash tools/godot-phone-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 2 ] && grep -q 'usage' "$out" && ok=1
verdict no-pack-is-bad-use "$ok"

GODOT_HOLD_S=abc bash tools/godot-phone-night.sh "$dir/none.pck" >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 2 ] && grep -q 'GODOT_HOLD_S' "$out" && ok=1
verdict bad-hold-is-bad-use "$ok"

bash tools/godot-phone-night.sh "$dir/none.pck" >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL godot phone night: pack missing' "$out" && ok=1
verdict missing-pack-fails "$ok"

printf 'not a pack\n' >"$dir/fake.pck"
bash tools/godot-phone-night.sh "$dir/fake.pck" >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL godot phone night: pack sha256 differs' "$out" && ok=1
verdict wrong-pack-sha-fails "$ok"

exit "$bad"
