#!/usr/bin/env bash
# The new game's Godot tests (newgame/tests), the newgame check of tools/check.sh: imports the project, then runs
# tests/run.gd. GODOT names the Godot console program.
#
#   GODOT=<program> bash tools/newgame-tests.sh
#
# Exit 0 only after the runner's "RESULT: PASS" line, 1 on any failure, 77 with a "skipped: <why>" line when there
# is nothing to run it with (check.sh prints that as SKIPPED, never as a pass).
set -u

cd "$(dirname "$0")/.." || exit 2
[ -f newgame/project.godot ] || { echo "skipped: no newgame folder"; exit 77; }
[ -n "${GODOT:-}" ] && [ -f "$GODOT" ] || { echo "skipped: no Godot program"; exit 77; }

# A fresh checkout has no import cache, and the tests need it (class names, fonts).
timeout 120 "$GODOT" --headless --path newgame --import || { echo "FAIL newgame: the import failed"; exit 1; }

log="$(mktemp "${TMPDIR:-${TEMP:-/tmp}}/thumbparty-newgame-XXXXXX")" || exit 2
trap 'rm -f "$log"' EXIT
# The runner has its own 100 s limit; this one is for a Godot that hangs before or after it.
timeout 150 "$GODOT" --headless --path newgame --script res://tests/run.gd 2>&1 | tee "$log"
rc=${PIPESTATUS[0]}

# check.sh counts a suite from the Dart runner's last line, so the Godot result is said that way too.
result="$(tr -d '\r' < "$log" | grep -E '^RESULT: (PASS [0-9]+|FAIL [0-9]+ of [0-9]+)$' | tail -n 1)"
read -r _ verdict first _ total <<< "$result"
if [ "$rc" = 0 ] && [ "$verdict" = PASS ]; then
  echo "+$first: All tests passed!"
  exit 0
fi
if [ "$verdict" = FAIL ]; then
  echo "+$((total - first)) -$first: Some tests failed."
else
  echo "FAIL newgame: no passing result from the test runner (Godot exit $rc)"
fi
exit 1
