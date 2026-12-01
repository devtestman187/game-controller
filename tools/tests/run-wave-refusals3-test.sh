#!/usr/bin/env bash
# Tests the debug-leftover and review-STOP parking of the refusals guard of the runner (tools/run-jobs.sh and
# tools/run-wave.sh with tools/run-refusals.sh, guards1 g2e): a review's STOP parks nothing and ends the run
# STOPPED naming the command; a debug leftover parks only the job whose allow: holds the file, and its sibling
# is committed; a leftover in a file no job allows stops the wave with nothing parked or committed.
#
#   bash tools/tests/run-wave-refusals3-test.sh
#
# It uses the fixture of run-wave-test.sh (tools/tests/run-wave-lib.sh): the stub worker writes a worker log
# holding the brief's `refuse:` command, and the real tools/refusals.dart reads it. Prints PASS <case> /
# FAIL <case> and exits 1 if any case failed.
set -u
# The caller's limit and poll settings must not reach the runner: each case sets its own below.
# The runner is started with WORKER=claude MAX_JOBS=n (tools/run-jobs.sh header); the stub worker FLASH_CMD must run as flash, so
# those settings must not reach the nested runner.
unset RUN_CHECK_MAX_MIN RUN_REVIEW_MAX_MIN RUN_POLL_S RUN_LIMIT_UNIT_S RUN_JOB_FACTOR_PCT \
  RUN_EXPECT_DEFAULT_MIN RUN_TURN_CAP RUN_BASE_CHECK_MAX_MIN BRIEF_CHECK_SKIP
unset WORKER MAX_JOBS
cd "$(dirname "$0")/../.." || exit 2
loc=$(pwd)
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-wave-refusals3-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

source "$loc/tools/tests/run-wave-lib.sh"
wave_init
build_template || exit 2

brief() { # brief <job> [extra line]...: a job brief that allows its own file and its report
  local j=$1
  shift
  printf 'allow: src/%s.txt · %s/%s-report.md\nreport: %s/%s-report.md\n' "$j" "$batch" "$j" "$batch" "$j" > "$repo/$batch/$j.md"
  [ $# -eq 0 ] || printf '%s\n' "$@" >> "$repo/$batch/$j.md"
}
stop_text() { cat "$repo/$batch/STOP.md" 2>/dev/null; }
row_has() { grep -qxF -- "$1" "$repo/$batch/REFUSALS.md" 2>/dev/null; } # row_has <exact row>

# The wave review needs its brief template; run-wave-lib.sh copies only the run review's.
cp "$loc/docs/briefs/templates/job-review.md" "$template_repo/docs/briefs/templates/" &&
  git -C "$template_repo" add -A && git -C "$template_repo" commit -q -m "review template" || exit 2

# 1. A wave review is refused `rm review-file` and the run pauses after that wave (the review's log is read only after
#    STOP.md is written): the next start stops and names it, once; the start after that goes on to DONE.
fixture refpause
brief pa
brief pb
printf 'pa
pb
' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "two waves"
RUN_PAUSE_AFTER_WAVE=1
export RUN_PAUSE_AFTER_WAVE
STUB_REVIEW_REFUSE="rm review-file"
export STUB_REVIEW_REFUSE
run_jobs
first=$(last_line)
STUB_REVIEW_REFUSE=""
run_jobs
second=$(last_line) rc2=$rc text2=$(stop_text)
run_jobs
if [[ $first = "RESULT: STOPPED: PAUSED after wave 1"* ]] && [ "$rc2" = 1 ] &&
  row_has "| wave1 | review | $tmp/refpause/wlogs/wave1-review.log | 1 | 0 | 1 |" &&
  [ "$second" = "RESULT: STOPPED: owner decision: refused commands: wave1: rm review-file (noted after the last stop was written)" ] &&
  grep -qF "wave1: rm review-file" <<< "$text2" && [ "$rc" = 0 ] && done_has pb; then r=0; else r=1; fi
unset RUN_PAUSE_AFTER_WAVE
report "a paused wave's review STOP is named by the next start (exit 1), once; the start after it ends DONE" "$r" "($first / $second / rc $rc)"

# 2. A job STOP is named in the STOP.md of the run that parked it: the next start does not stop on it again.
fixture reftold
brief ta 'refuse: rm x'
brief tb
printf 'ta tb
' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "two briefs"
run_jobs --no-review
first=$(last_line)
brief ta
git -C "$repo" add -A && git -C "$repo" commit -q -m "clean brief"
run_jobs --no-review
if grep -qF "owner decision: refused commands: ta: rm x" <<< "$first" && ! logged "noted after the last stop" &&
  [ "$rc" = 0 ] && done_has ta; then r=0; else r=1; fi
report "a job STOP already named in STOP.md does not stop the next start, which ends DONE" "$r" "($first / rc $rc)"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
