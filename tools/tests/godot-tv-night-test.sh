#!/usr/bin/env bash
# Tests tools/godot-tv-night.sh without a device: its --self-test (the verdict function on canned logs) must pass,
# and bad use (no ANDROID_SERIAL, no pack, an unknown look) must exit 2 before any adb or flutter step.
#
#   bash tools/tests/godot-tv-night-test.sh
#
# Output is captured in a fixed file under tv_test_app/build/tvnight/ (untracked, overwritten each run).
# Prints PASS <case> / FAIL <case> (captured output indented) and exits 1 if any case failed.
set -u

cd "$(dirname "$0")/../.." || exit 2
dir=tv_test_app/build/tvnight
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

bash tools/godot-tv-night.sh --self-test >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 0 ] && ! grep -q '^FAIL' "$out" && [ "$(grep -c '^PASS self-test' "$out")" -ge 19 ] && ok=1
verdict self-test "$ok"

env -u ANDROID_SERIAL bash tools/godot-tv-night.sh "$dir/none.pck" >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 2 ] && grep -q 'ANDROID_SERIAL' "$out" && ok=1
verdict no-serial-is-bad-use "$ok"

for n in 1 9 x; do
  ANDROID_SERIAL=none GODOT_PLAYERS=$n bash tools/godot-tv-night.sh "$dir/none.pck" >"$out" 2>&1
  rc=$?
  ok=0
  [ "$rc" = 2 ] && grep -q 'GODOT_PLAYERS' "$out" && ok=1
  verdict "players-$n-is-bad-use" "$ok"
done

ANDROID_SERIAL=none bash tools/godot-tv-night.sh >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 2 ] && grep -q 'pack' "$out" && ok=1
verdict no-pack-is-bad-use "$ok"

ANDROID_SERIAL=none bash tools/godot-tv-night.sh "$dir/none.pck" dusk >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 2 ] && grep -q 'look' "$out" && ok=1
verdict unknown-look-is-bad-use "$ok"

ANDROID_SERIAL=none bash tools/godot-tv-night.sh "$dir/none.pck" night >"$out" 2>&1
rc=$?
ok=0
[ "$rc" = 1 ] && grep -q '^FAIL godot tv night: pack missing' "$out" && ok=1
verdict missing-pack-fails "$ok"

exit "$bad"
