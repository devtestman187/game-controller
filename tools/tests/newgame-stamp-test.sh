#!/usr/bin/env bash
# Tests what the recorded pass of tools/newgame-tests.sh covers: without a Godot program it may skip only while every
# input of the newgame suite's key is as at the last pass, not newgame/ alone.
#
#   bash tools/tests/newgame-stamp-test.sh
#
# The shared setup (the temp copy, the Godot stub, report) is in newgame-check-lib.sh. The script is run on its own,
# without check.sh, to stay well inside the 120 s limit.
set -u

. "$(dirname "$0")/newgame-check-lib.sh"

# step [NAME=value ...]: runs the copy's newgame-tests.sh, storing rc and the output in $out.
step() {
  : > "$STUB_LOG"
  rc=0
  (cd "$repo" && env "$@" bash tools/newgame-tests.sh) > "$out" 2>&1 || rc=$?
}
passed_once() { step GODOT="$tmp/godot"; }
refused() { [ "$rc" = 1 ] && grep -q 'FAIL newgame: .*set GODOT, or CHECK_SKIP=newgame' "$out"; }

passed_once
step GODOT=
if [ "$rc" = 77 ] && grep -q '^skipped: no Godot program$' "$out"; then r=0; else r=1; fi
report "a pass, then nothing changed and no Godot: skipped" "$r"

for f in packages/puzzle_game/puzzles/boat.json tools/newgame-tests.sh pubspec.lock; do
  passed_once
  echo "# change" >> "$repo/$f"
  step GODOT=
  if refused; then r=0; else r=1; fi
  report "a pass, then a changed $f and no Godot: FAIL" "$r"
done

# The list of folders comes from affected.sh: without it there is no hash, so no skip.
passed_once
echo "exit 1" > "$repo/tools/affected.sh"
step GODOT=
if refused; then r=0; else r=1; fi
report "a failing affected.sh and no Godot: FAIL" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
exit 0
