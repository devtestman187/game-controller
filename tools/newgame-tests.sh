#!/usr/bin/env bash
# The new game's Godot tests (newgame/tests), the newgame check of tools/check.sh: imports the project, then runs
# tests/run.gd once per group of test files. The groups are made here, from the files that are there: each file goes
# into the first group that has room for the time it took when TIMES was written, the longest files first, so every
# file, a new one too, is in exactly one group. AT_ONCE groups run at a time (a free place is filled by the next group
# at once). Files that hold a cost to a limit in ms (they call case.gd's smallest()) come last, in timed groups of
# their own that run one by one, so that they measure the game and not the other groups.
# tools/tests/newgame-groups-test.sh checks that each real file is in exactly one group and no group is overfull.
# GODOT names the Godot console program.
#
#   GODOT=<program> bash tools/newgame-tests.sh
#   bash tools/newgame-tests.sh --groups        prints the groups, "<label>|<files>" a line, and runs nothing
#   bash tools/newgame-tests.sh --times <log>   writes TIMES anew from the TIME lines of a run's output; a file without
#                                               one keeps its time
#
# Each group's output is kept whole in its own temp file and printed, with the time the group took, in the order of
# the groups, as soon as it and every group before it are done. Before the last line stand how many tests could not
# look (SKIPPED), the groups over SLOW_S and the ten slowest test files, of a failed run too. Exit 0 only when every
# group prints "RESULT: PASS <n>" with n at least 1 and exit 0; a pass records a hash
# of the suite's inputs (newgame/ and all else its cache key covers) in .dart_tool/newgame-pass. 1 on any failure.
# With GODOT unset: 77 with a "skipped: <why>" line (check.sh prints that as SKIPPED, never as a pass) when those
# inputs are as at the recorded pass, else 1.
set -u

cd "$(dirname "$0")/.." || exit 2
[ -f newgame/project.godot ] || { echo "skipped: no newgame folder"; exit 77; }

# How long each test file took in ms with one run at a time: "<ms> <file>" a line. Written from a whole check, where
# AT_ONCE runs share the PC, they are about a third longer, and the groups get smaller than they need to be.
TIMES=newgame/tests/file_times.txt
# A group is full at this much, which is about 60 s beside the other groups: half the runner's own stop at 115 s, as
# another program may be at work too. A file that takes more is a group by itself.
FULL_MS=45000
# What a file that TIMES does not know counts as.
NEW_MS=5000
# How many groups run at once. Whole runs on a quiet PC with 16 threads: 711 s with 4, 512 s with 6, 419 s with 8. 6
# leaves room for other work on it.
AT_ONCE=6
# The runner stops itself at 115 s of tests; this is for a Godot that hangs, or a test that never gives a picture.
KILL_S=150
# A group that takes longer is near the runner's stop: said at the end, so that TIMES is written anew before one is
# stopped.
SLOW_S=90

# fill_groups <label>: reads test file names and prints the groups they make, "<label> <number>|<file>,<file>..." a line.
fill_groups() {
  awk -v times="$TIMES" -v unknown="$NEW_MS" '
    BEGIN { while ((getline line < times) > 0) { split(line, part, " "); ms[part[2]] = part[1] } }
    { print ($1 in ms ? ms[$1] : unknown), $1 }' |
    LC_ALL=C sort -k1,1nr -k2,2 |
    awk -v full="$FULL_MS" -v label="$1" '
      {
        for (i = 1; i <= count; i++) if (sum[i] + $1 <= full) break
        if (i > count) count = i
        sum[i] += $1
        files[i] = files[i] (files[i] == "" ? "" : ",") $2
      }
      END { for (i = 1; i <= count; i++) print label " " i "|" files[i] }'
}

# The groups that run side by side, then the timed ones.
side_by_side() { (cd newgame/tests && grep -L 'smallest(' test_*.gd) | fill_groups group; }
timed_groups() { (cd newgame/tests && grep -l 'smallest(' test_*.gd) | fill_groups "timed group"; }

case "${1:-}" in
  --groups)
    side_by_side
    timed_groups
    exit 0
    ;;
  --times)
    [ -f "${2:-}" ] || { echo "usage: newgame-tests.sh --times <log>" >&2; exit 2; }
    grep -qE '^TIME test_[^ ]+ [0-9]+' "$2" || { echo "FAIL newgame: no TIME line of a test file in that log" >&2; exit 1; }
    # A file the log does not name, as after a run that was stopped, keeps the time it had.
    rows="$({ awk '{ print "TIME", $2, $1 }' "$TIMES"; tr -d '\r' < "$2"; } |
      awk '$1 == "TIME" && NF == 3 { ms[$2] = $3 } END { for (file in ms) print ms[file], file }' | LC_ALL=C sort -k2,2 |
      while read -r ms file; do [ -f "newgame/tests/$file" ] && echo "$ms $file"; done)"
    printf '%s\n' "$rows" > "$TIMES"
    exit 0
    ;;
esac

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

# Every group's log, in one folder, removed on exit. A process costs much on Windows, so the work per group is done with
# the shell's own commands where it can be.
logs="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/thumbparty-newgame-XXXXXX")" || exit 2
job_label=() # one entry per group, in the order they start
job_files=() # its test files, comma-separated
job_log=()   # this and the ones below are set as the group starts and ends
job_pid=()
job_start=()
job_secs=()
job_rc=()
passed=0
failed=0

# Stopping the script (or any exit) kills the runs still going by their process ids and removes the logs.
cleanup() {
  local pid
  local -a left=()
  mapfile -t left < <(jobs -rp)
  for pid in "${left[@]}"; do kill "$pid" 2>/dev/null; done
  for pid in "${left[@]}"; do wait "$pid" 2>/dev/null; done
  rm -rf "$logs"
}
trap cleanup EXIT
trap 'exit 130' INT TERM

# start_group <index>: starts that group in the background, into its own temp log.
start_group() {
  local i="$1" log="$logs/$1"
  timeout "$KILL_S" "$GODOT" --headless --path newgame --script res://tests/run.gd -- "--only=${job_files[i]}" > "$log" 2>&1 &
  job_pid[i]=$!
  job_log[i]="$log"
  job_start[i]=$SECONDS
}

# finish_group <label> <log> <Godot exit code>: prints the whole output of one group, then counts it. A group that
# gives no passing result counts as one failure.
finish_group() {
  local label="$1" log="$2" rc="$3" line result="" verdict first total
  local said='^RESULT: (PASS [0-9]+|FAIL [0-9]+ of [0-9]+)'$'\r''?$'
  local -a lines=()
  mapfile -t lines < "$log"
  [ ${#lines[@]} -eq 0 ] || printf '%s\n' "${lines[@]}"
  # check.sh counts a suite from the last line, so the Godot result is said that way too.
  for line in "${lines[@]}"; do
    [[ $line =~ $said ]] && result="${line%$'\r'}"
  done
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

# run_groups <at once>: reads groups as fill_groups prints them, runs them, that many at a time, and prints and counts
# each in its order.
run_groups() {
  local at_once="$1" next=${#job_label[@]} shown=${#job_label[@]} running=0 total done_pid rc i label files
  while IFS='|' read -r label files; do
    job_label+=("$label")
    job_files+=("$files")
  done
  total=${#job_label[@]}
  while [ "$shown" -lt "$total" ]; do
    while [ "$next" -lt "$total" ] && [ "$running" -lt "$at_once" ]; do
      start_group "$next"
      next=$((next + 1))
      running=$((running + 1))
    done
    wait -n -p done_pid
    rc=$?
    for ((i = shown; i < next; i++)); do
      [ "${job_pid[i]}" = "$done_pid" ] && [ -z "${job_rc[i]:-}" ] || continue
      job_rc[i]=$rc
      job_secs[i]=$((SECONDS - job_start[i]))
      running=$((running - 1))
    done
    while [ "$shown" -lt "$total" ] && [ -n "${job_rc[shown]:-}" ]; do
      finish_group "${job_label[shown]}" "${job_log[shown]}" "${job_rc[shown]}"
      echo "newgame: the ${job_label[shown]} took ${job_secs[shown]} s"
      shown=$((shown + 1))
    done
  done
}

# summary: the tests that could not look, by the runner's SKIPPED lines, the slow groups, and the ten test files that
# took longest, by its TIME lines.
summary() {
  local i
  cat "${job_log[@]}" | tr -d '\r' |
    awk '$1 == "SKIPPED" && NF == 2 { n += $2 } END { if (n) print "newgame: SKIPPED " n " tests that could not look" }'
  for i in "${!job_secs[@]}"; do
    [ "${job_secs[i]}" -le "$SLOW_S" ] ||
      echo "WARNING newgame: the ${job_label[i]} took ${job_secs[i]} s, and the runner stops itself at 115 s: write $TIMES anew (--times)"
  done
  echo "newgame: the ten slowest test files:"
  cat "${job_log[@]}" | tr -d '\r' | awk '$1 == "TIME" && NF == 3 { print $3 " ms " $2 }' | sort -rn | head -n 10
}

run_groups "$AT_ONCE" < <(side_by_side)
run_groups 1 < <(timed_groups)
[ ${#job_label[@]} -gt 0 ] || { echo "FAIL newgame: no test file in newgame/tests"; exit 1; }
summary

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
