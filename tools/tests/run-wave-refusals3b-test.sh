#!/usr/bin/env bash
# Tests the second run of the refusals guard of the runner (tools/run-wave.sh with tools/run-refusals.sh): a job STOP
# already named in STOP.md does not stop the next start. (The wave review case is run-wave-refusals3-test.sh; the two
# are separate files so each stays well under the 120 s limit of one test script, even on a busy machine.)
#
#   bash tools/tests/run-wave-refusals3b-test.sh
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
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-wave-refusals3b-test-XXXXXX")" || exit 2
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

# A job STOP is named in the STOP.md of the run that parked it: the next start does not stop on it again.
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
