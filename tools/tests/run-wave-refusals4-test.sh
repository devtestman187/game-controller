#!/usr/bin/env bash
# Tests the fail-closed check of the refusals guard of the runner (tools6 k4; tools/run-wave.sh wave_wait): a repo
# that tracks tools/run-refusals.sh (HEAD:tools/run-refusals.sh) but has no copy next to the runner stops the run,
# naming the guard and logging `refusals guard: MISSING run-refusals.sh`; a repo that never tracked the file runs as
# before (DONE, no guard line).
#
#   bash tools/tests/run-wave-refusals4-test.sh
#
# It uses the fixture of run-wave-test.sh (tools/tests/run-wave-lib.sh) and the same stubs as run-wave-refusals3-test.sh.
# Cases 3 and 4 (tools6 k1): a job killed by its limit or by idleness gets a REFUSALS.md row of kind killed.
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u
# The caller's limit and poll settings must not reach the runner: each case sets its own below.
# The runner is started with WORKER=claude MAX_JOBS=n (tools/run-jobs.sh header); the stub worker FLASH_CMD must run as flash, so
# those settings must not reach the nested runner.
unset RUN_CHECK_MAX_MIN RUN_REVIEW_MAX_MIN RUN_POLL_S RUN_LIMIT_UNIT_S RUN_JOB_FACTOR_PCT \
  RUN_EXPECT_DEFAULT_MIN RUN_TURN_CAP RUN_BASE_CHECK_MAX_MIN BRIEF_CHECK_SKIP
unset WORKER MAX_JOBS RUN_JOB_IDLE_MIN RUN_IDLE_POLL_S
cd "$(dirname "$0")/../.." || exit 2
loc=$(pwd)
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-wave-refusals4-test-XXXXXX")" || exit 2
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

# 1. The repo tracks tools/run-refusals.sh, but the runner's folder lacks it (the file was deleted from the tree): the run
#    stops before the job is judged, names the guard, and logs the note (run-wave.sh wave_wait, tools6 k4).
fixture refmiss
brief ka
printf 'ka\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "one brief" || exit 2
rm -f "$repo/tools/run-refusals.sh"
run_jobs --no-review
first=$(last_line)
if [ "$rc" = 1 ] && [[ $first = "RESULT: STOPPED: refusals guard: MISSING run-refusals.sh"* ]] &&
  logged "refusals guard: MISSING run-refusals.sh" && ! done_has ka; then r=0; else r=1; fi
report "a tracked run-refusals.sh missing next to the runner stops the run, naming the guard (exit 1)" "$r" \
  "($first / rc $rc)"

# 2. The repo never tracked tools/run-refusals.sh and the runner's folder has no copy: the guard is skipped, the run is DONE.
fixture refnone
brief kb
printf 'kb\n' > "$repo/$batch/waves.txt"
git -C "$repo" rm -q tools/run-refusals.sh && git -C "$repo" add -A && git -C "$repo" commit -q -m "no guard" || exit 2
run_jobs --no-review
first=$(last_line)
if [ "$rc" = 0 ] && done_has kb && ! logged "refusals guard"; then r=0; else r=1; fi
report "a repo where run-refusals.sh is not tracked at HEAD runs as before: DONE, no guard line" "$r" "($first / rc $rc)"

# 3. tools6 k1: a job past its own limit (expected-min: 2 x1.5 = 3 "minutes" of 1 s, the stub sleeps 30 s) is killed and
#    parked; its REFUSALS.md row is kind killed with UNKNOWN counts, refusal-stops.txt has no line for it, the sibling is
#    committed, and the run ends STOPPED naming the parked job.
fixture killlimit
brief ka "expected-min: 2" "stub-sleep: 30"
brief kc
printf 'ka kc\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "two briefs" || exit 2
run_jobs --no-review
last=$(last_line)
if [ "$rc" = 1 ] && [[ $last = "RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): ka ("* ]] &&
  logged "committed kc" && done_has kc && ! done_has ka &&
  grep -qxF "| ka | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |" "$repo/$batch/REFUSALS.md" 2> /dev/null &&
  ! grep -q "^ka:" "$work/refusal-stops.txt" 2> /dev/null; then r=0; else r=1; fi
report "a job past its limit is parked with a killed REFUSALS.md row, no refusal-stops line; the sibling is committed (exit $rc)" \
  "$r" "($last / rc $rc)"

# 4. tools6 k1: a job idle for RUN_JOB_IDLE_MIN (2 x 1 s; no file of the log changes while the stub sleeps 30 s) is killed
#    and parked, with the same killed row and no refusal-stops line; the sibling is committed and the run ends STOPPED.
fixture killidle
brief ka "expected-min: 60" "stub-sleep: 30"
brief kc
printf 'ka kc\n' > "$repo/$batch/waves.txt"
cp "$loc/tools/run-guard.sh" "$repo/tools/" || exit 2
git -C "$repo" add -A && git -C "$repo" commit -q -m "two briefs, the idle guard" || exit 2
export RUN_JOB_IDLE_MIN=2 RUN_IDLE_POLL_S=1
run_jobs --no-review
unset RUN_JOB_IDLE_MIN RUN_IDLE_POLL_S
last=$(last_line)
if [ "$rc" = 1 ] && [[ $last = "RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): ka ("* ]] &&
  logged "job ka hung: no file of its worktree or log changed for 2 min" && logged "committed kc" && done_has kc &&
  ! done_has ka && grep -qxF "| ka | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |" "$repo/$batch/REFUSALS.md" 2> /dev/null &&
  ! grep -q "^ka:" "$work/refusal-stops.txt" 2> /dev/null; then r=0; else r=1; fi
report "a job idle for RUN_JOB_IDLE_MIN is parked with a killed REFUSALS.md row, no refusal-stops line (exit $rc)" "$r" \
  "($last / rc $rc)"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
