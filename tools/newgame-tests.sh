#!/usr/bin/env bash
# The new game's Godot tests (newgame/tests), the newgame check of tools/check.sh: imports the project, then runs
# tests/run.gd six times, one group after the other, because a group is killed after 150 s. The groups split
# the test files by name: one --only= run for each prefix in GROUPS_BY_PREFIX, then one --skip= run with all of them, so
# every file, a new one too, is in exactly one group (no prefix may start another). The test_race_ files take two
# runs: the TV's (SPLIT_OFF) and the others. GODOT names the Godot console program.
#
#   GODOT=<program> bash tools/newgame-tests.sh
#
# Exit 0 only when every group prints "RESULT: PASS <n>" with n at least 1 and exit 0. 1 on any failure, 77 with a
# "skipped: <why>" line when GODOT is unset (check.sh prints that as SKIPPED, never as a pass).
set -u

cd "$(dirname "$0")/.." || exit 2
[ -f newgame/project.godot ] || { echo "skipped: no newgame folder"; exit 77; }
[ -n "${GODOT:-}" ] || { echo "skipped: no Godot program"; exit 77; }
[ -f "$GODOT" ] || { echo "FAIL newgame: GODOT is set but there is no such program"; exit 1; }

# A fresh checkout has no import cache, and the tests need it (class names, fonts).
timeout 120 "$GODOT" --headless --path newgame --import || { echo "FAIL newgame: the import failed"; exit 1; }

tmp_log="$(mktemp "${TMPDIR:-${TEMP:-/tmp}}/thumbparty-newgame-XXXXXX")" || exit 2
trap 'rm -f "$tmp_log"' EXIT
passed=0
failed=0

# run_group <label> <filter>...: one run of the runner with these filters. Adds its counts to passed and failed; a group
# that gives no passing result counts as one failure. The runner has its own 100 s limit; this one is for a Godot
# that hangs before or after it.
run_group() {
  timeout 150 "$GODOT" --headless --path newgame --script res://tests/run.gd -- "${@:2}" 2>&1 | tee "$tmp_log"
  rc=${PIPESTATUS[0]}
  # check.sh counts a suite from the last line, so the Godot result is said that way too.
  result="$(tr -d '\r' < "$tmp_log" | grep -E '^RESULT: (PASS [0-9]+|FAIL [0-9]+ of [0-9]+)$' | tail -n 1)"
  read -r _ verdict first _ total <<< "$result"
  if [ "$verdict" = FAIL ]; then
    passed=$((passed + total - first))
    failed=$((failed + (first > 0 ? first : 1)))
    echo "FAIL newgame: the $1 gave failing tests"
  elif [ "$verdict" = PASS ] && [ "$rc" = 0 ] && [ "$first" -ge 1 ]; then
    passed=$((passed + first))
  else
    [ "$verdict" = PASS ] && passed=$((passed + first))
    failed=$((failed + 1))
    echo "FAIL newgame: the $1 gave no passing result from the test runner (Godot exit $rc)"
  fi
}

GROUPS_BY_PREFIX=(test_join_ test_rally_ test_shape_ test_race_)
SPLIT=test_race_
SPLIT_OFF=test_race_party_
for prefix in "${GROUPS_BY_PREFIX[@]}"; do
  if [ "$prefix" = "$SPLIT" ]; then
    run_group "$SPLIT_OFF tests" "--only=$SPLIT_OFF"
    run_group "$prefix tests without $SPLIT_OFF" "--only=$prefix" "--skip=$SPLIT_OFF"
  else
    run_group "$prefix tests" "--only=$prefix"
  fi
done
rest="$(IFS=,; echo "${GROUPS_BY_PREFIX[*]}")"
run_group "tests without $rest" "--skip=$rest"

if [ "$failed" = 0 ]; then
  echo "+$passed: All tests passed!"
  exit 0
fi
echo "+$passed -$failed: Some tests failed."
exit 1
