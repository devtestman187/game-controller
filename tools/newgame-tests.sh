#!/usr/bin/env bash
# The new game's Godot tests (newgame/tests), the newgame check of tools/check.sh: imports the project, then runs
# tests/run.gd twenty times, in ten pairs (two runs at a time, each pair finished before the next starts), because
# the runner stops a group at 100 s. Each group takes at most 60 s alone. The groups split the test files by name into
# the families of GROUPS_BY_PREFIX, the race families (the TV's party files, PARTY, and the other test_race_ files), and
# the rest. A family's later runs are named by their prefixes (the *_2, *_3 ... lists) and its first run is everything
# else of the family, so every file, a new one too, is in exactly one group (no listed prefix may start another).
# Runs per family: join 2, the party's files 5, rally 2, shape 2, race 4, the TV's party files 3, the rest 2.
# tools/tests/newgame-groups-test.sh checks that each real file is in exactly one of them.
# GODOT names the Godot console program.
#
#   GODOT=<program> bash tools/newgame-tests.sh
#
# Each group's output is kept whole in its own temp file and printed when its pair is done, in the same order as
# before. Exit 0 only when every group prints "RESULT: PASS <n>" with n at least 1 and exit 0; a pass records a hash
# of the suite's inputs (newgame/ and all else its cache key covers) in .dart_tool/newgame-pass. 1 on any failure.
# With GODOT unset: 77 with a "skipped: <why>" line (check.sh prints that as SKIPPED, never as a pass) when those
# inputs are as at the recorded pass, else 1.
set -u

cd "$(dirname "$0")/.." || exit 2
[ -f newgame/project.godot ] || { echo "skipped: no newgame folder"; exit 77; }

# newgame_hash: one hash over the path and content of every input file of the newgame suite that git lists (tracked
# and new untracked ones; a deleted file is left out): the folders of `affected.sh --deps newgame` and the files of
# every cache key (check-cache.sh). It prints nothing outside a git work tree, or when git or affected.sh fails.
newgame_hash() {
  local f folders root="$PWD"
  local -a spec=() files=()
  set -o pipefail # called in $( ), so this and the sourced file stay in that subshell
  git rev-parse --is-inside-work-tree > /dev/null 2>&1 || return 1
  . tools/check-cache.sh || return 1
  folders="$(bash tools/affected.sh --deps newgame)" && [ -n "$folders" ] || return 1
  while IFS= read -r f; do spec+=("$f"); done <<< "$folders"
  while IFS= read -r -d '' f; do
    [ -f "$f" ] && files+=("$f")
  done < <(git ls-files -z -co --exclude-standard -- "${spec[@]}" "${key_files[@]}")
  [ ${#files[@]} -gt 0 ] || return 1
  printf '%s\n' "${files[@]}" | git hash-object --no-filters --stdin-paths |
    paste -d ' ' - <(printf '%s\n' "${files[@]}") | git hash-object --stdin
}

# The hash of the inputs at the last full pass. Without Godot the check may skip only while they still have it.
STAMP=.dart_tool/newgame-pass
before="$(newgame_hash)" || before=""
if [ -z "${GODOT:-}" ]; then
  if [ -n "$before" ] && [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$before" ]; then
    echo "skipped: no Godot program"
    exit 77
  fi
  echo "FAIL newgame: newgame/ differs from the last pass (or none is recorded), or another input of its tests does: set GODOT, or CHECK_SKIP=newgame"
  exit 1
fi
[ -f "$GODOT" ] || { echo "FAIL newgame: GODOT is set but there is no such program"; exit 1; }

# A fresh checkout has no import cache, and the tests need it (class names, fonts).
timeout 120 "$GODOT" --headless --path newgame --import || { echo "FAIL newgame: the import failed"; exit 1; }

all_logs=()   # every temp log, removed on exit
job_pid=()    # the two runs of the current pair, by their own process ids
job_label=()
job_log=()
passed=0
failed=0

# Stopping the script (or any exit) kills the runs of the current pair by their process ids and removes the logs.
cleanup() {
  local pid log
  for pid in "${job_pid[@]}"; do kill "$pid" 2>/dev/null; done
  for pid in "${job_pid[@]}"; do wait "$pid" 2>/dev/null; done
  for log in "${all_logs[@]}"; do rm -f "$log"; done
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# start_group <label> <filter>...: starts one run of the runner in the background, into its own temp log. The runner
# has its own 100 s limit; the timeout is for a Godot that hangs before or after it.
start_group() {
  local label="$1" log
  shift
  log="$(mktemp "${TMPDIR:-${TEMP:-/tmp}}/thumbparty-newgame-XXXXXX")" || exit 2
  all_logs+=("$log")
  timeout 150 "$GODOT" --headless --path newgame --script res://tests/run.gd -- "$@" > "$log" 2>&1 &
  job_pid+=("$!")
  job_label+=("$label")
  job_log+=("$log")
}

# finish_group <label> <log> <Godot exit code>: prints the whole output of one group, then counts it. A group that
# gives no passing result counts as one failure.
finish_group() {
  local label="$1" log="$2" rc="$3" result verdict first total
  cat "$log"
  # check.sh counts a suite from the last line, so the Godot result is said that way too.
  result="$(tr -d '\r' < "$log" | grep -E '^RESULT: (PASS [0-9]+|FAIL [0-9]+ of [0-9]+)$' | tail -n 1)"
  read -r _ verdict first _ total <<< "$result"
  if [ "$verdict" = FAIL ]; then
    passed=$((passed + total - first))
    failed=$((failed + (first > 0 ? first : 1)))
    echo "FAIL newgame: the $label gave failing tests"
  elif [ "$verdict" = PASS ] && [ "$rc" = 0 ] && [ "$first" -ge 1 ]; then
    passed=$((passed + first))
  else
    [ "$verdict" = PASS ] && passed=$((passed + first))
    failed=$((failed + 1))
    echo "FAIL newgame: the $label gave no passing result from the test runner (Godot exit $rc)"
  fi
}

# run_pair: waits for the two runs started since the last call, then prints and counts them in order.
run_pair() {
  local i rc
  for i in 0 1; do
    wait "${job_pid[i]}"
    rc=$?
    finish_group "${job_label[i]}" "${job_log[i]}" "$rc"
  done
  job_pid=()
  job_label=()
  job_log=()
}

GROUPS_BY_PREFIX=(test_join_ test_party_ test_rally_ test_shape_ test_race_)
RACE=test_race_
PARTY=test_race_party_
PARTY_2=test_race_party_c,test_race_party_h
PARTY_3=test_race_party_f,test_race_party_w
RACE_2=test_race_ed
RACE_3=test_race_cu,test_race_ra
RACE_4=test_race_l,test_race_s,test_race_w
JOIN=test_join_
JOIN_2=test_join_client,test_join_codec,test_join_counts,test_join_host,test_join_la,test_join_pa,test_join_pl,test_join_seats,test_join_server,test_join_sweep
FILES=test_party_
FILES_2=test_party_phone_pa,test_party_phone_s,test_party_phones,test_party_board_end
FILES_3=test_party_race_page,test_party_random,test_party_remote,test_party_roster,test_party_row
FILES_4=test_party_link_,test_party_phone_g,test_party_rally
FILES_5=test_party_alone,test_party_layout,test_party_pause,test_party_whole
RALLY=test_rally_
RALLY_2=test_rally_d,test_rally_l
SHAPE=test_shape_
SHAPE_2=test_shape_f,test_shape_l,test_shape_s
REST_2=test_runner,test_speed_
rest="$(IFS=,; echo "${GROUPS_BY_PREFIX[*]}")"

# Pairs, balanced by the measured time of each group: a long one beside a short one.
start_group "first $RACE tests" "--only=$RACE" "--skip=$PARTY,$RACE_2,$RACE_3,$RACE_4"
start_group "first $FILES tests" "--only=$FILES" "--skip=$FILES_2,$FILES_3,$FILES_4,$FILES_5"
run_pair
start_group "first $JOIN tests" "--only=$JOIN" "--skip=$JOIN_2"
start_group "second $JOIN tests" "--only=$JOIN_2"
run_pair
start_group "first tests without $rest" "--skip=$rest,$REST_2"
start_group "first $PARTY tests" "--only=$PARTY" "--skip=$PARTY_2,$PARTY_3"
run_pair
start_group "second $RACE tests" "--only=$RACE_2"
start_group "first $SHAPE tests" "--only=$SHAPE" "--skip=$SHAPE_2"
run_pair
start_group "first $RALLY tests" "--only=$RALLY" "--skip=$RALLY_2"
start_group "second $PARTY tests" "--only=$PARTY_2"
run_pair
start_group "second $FILES tests" "--only=$FILES_2"
start_group "third $RACE tests" "--only=$RACE_3"
run_pair
start_group "third $FILES tests" "--only=$FILES_3"
start_group "second $RALLY tests" "--only=$RALLY_2"
run_pair
start_group "fourth $FILES tests" "--only=$FILES_4"
start_group "second $SHAPE tests" "--only=$SHAPE_2"
run_pair
start_group "fifth $FILES tests" "--only=$FILES_5"
start_group "fourth $RACE tests" "--only=$RACE_4"
run_pair
start_group "third $PARTY tests" "--only=$PARTY_3"
start_group "second tests without $rest" "--only=$REST_2"
run_pair

if [ "$failed" = 0 ]; then
  # Recorded only when the inputs did not change during the run. A failed or stopped run never gets here.
  if [ -n "$before" ] && [ "$(newgame_hash)" = "$before" ]; then
    mkdir -p .dart_tool && printf '%s\n' "$before" > "$STAMP" ||
      echo "newgame: could not record the pass (the tests still passed)"
  fi
  echo "+$passed: All tests passed!"
  exit 0
fi
echo "+$passed -$failed: Some tests failed."
exit 1
