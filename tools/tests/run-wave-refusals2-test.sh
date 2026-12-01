#!/usr/bin/env bash
# Tests the debug-leftover and review-STOP parking of the refusals guard of the runner (tools/run-jobs.sh and
# tools/run-wave.sh with tools/run-refusals.sh, guards1 g2e): a review's STOP parks nothing and ends the run
# STOPPED naming the command; a debug leftover parks only the job whose allow: holds the file, and its sibling
# is committed; a leftover in a file no job allows stops the wave with nothing parked or committed.
#
#   bash tools/tests/run-wave-refusals2-test.sh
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
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-wave-refusals2-test-XXXXXX")" || exit 2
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

# 1. (e) A review's STOP parks nothing: a finding, a row of kind review; the run ends STOPPED naming the command.
fixture refreview
brief runjob
printf 'runjob\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "one brief"
STUB_REVIEW_REFUSE="rm review-file"
export STUB_REVIEW_REFUSE
run_jobs
if [ "$rc" = 1 ] && done_has runjob && ! logged "parked" &&
  row_has "| run-review | review | $tmp/refreview/wlogs/run-review.log | 1 | 0 | 1 |" &&
  grep -qF "rm review-file" "$repo/$batch/run-findings.md" &&
  [ "$(last_line)" = "RESULT: STOPPED: owner decision: refused commands: run-review: rm review-file" ] &&
  stop_text | grep -qF "run-review: rm review-file"; then r=0; else r=1; fi
report "a review's STOP parks nothing, writes a finding and a review row, and the run ends STOPPED naming it (exit 1)" "$r"

# 2. (f) Two jobs, job la's own file holds a `// debug` line: la is parked, lb is committed.
fixture refleft
printf 'allow: src/a.dart · src/la.txt · %s/la-report.md\nreport: %s/la-report.md\nleftover: src/a.dart\n' "$batch" "$batch" > "$repo/$batch/la.md"
brief lb
printf 'la lb\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "two briefs"
run_jobs --no-review
if [ "$rc" = 1 ] && logged "job la parked: debug leftover in src/a.dart" && done_has lb && ! done_has la &&
  logged "committed lb" && [ ! -e "$repo/src/a.dart" ] && ! logged "debug leftovers in the wave's added Dart lines (" &&
  [ "$(last_line | cut -c1-69)" = "RESULT: STOPPED: jobs that failed or passed their limit (parked, not " ]; then r=0; else r=1; fi
report "a debug leftover parks only the job whose allow: holds the file; its sibling is committed (exit 1)" "$r"

# 3. (f2) A leftover in a file no job's allow: holds: the wave stops as before, nothing parked or committed.
fixture refleft2
printf 'allow: src/lc.txt · %s/lc-report.md\nreport: %s/lc-report.md\nleftover: src/x.dart\n' "$batch" "$batch" > "$repo/$batch/lc.md"
brief ld
printf 'lc ld\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "two briefs"
run_jobs --no-review
if [ "$rc" = 1 ] && ! logged "parked: debug leftover" && ! done_has lc && ! done_has ld &&
  [ "$(last_line | cut -c1-60)" = "RESULT: STOPPED: debug leftovers in the wave's added Dart li" ]; then r=0; else r=1; fi
report "a debug leftover in a file no job allows stops the wave, nothing parked or committed (exit 1)" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
