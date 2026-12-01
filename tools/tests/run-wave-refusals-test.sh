#!/usr/bin/env bash
# Tests the refusals guard of the runner (guards1 g2d: tools/run-jobs.sh, tools/run-review.sh and tools/run-wave.sh
# call tools/run-refusals.sh): a job whose worker was refused a STOP command is parked alone and its sibling is
# committed; a counted refusal with result 0 is committed; a STOP job with churn outside is still parked; a job over
# its turn cap with a STOP refusal is parked, not accepted. The fixture and stubs are those of run-wave-test.sh
# (tools/tests/run-wave-lib.sh), so no worker, test suite or check runs.
#
#   bash tools/tests/run-wave-refusals-test.sh
#
# Prints PASS <case> / FAIL <case> and exits 1 if any case failed.
set -u
# The caller's limit and poll settings must not reach the runner: each case sets its own below.
# The runner is started with WORKER=claude MAX_JOBS=n (tools/run-jobs.sh header); the stub worker FLASH_CMD must run as flash, so
# those settings must not reach the nested runner (board3c s0: run-wave/run-wire2 failed in every runner check).
unset RUN_CHECK_MAX_MIN RUN_REVIEW_MAX_MIN RUN_POLL_S RUN_LIMIT_UNIT_S RUN_JOB_FACTOR_PCT \
  RUN_EXPECT_DEFAULT_MIN RUN_TURN_CAP RUN_BASE_CHECK_MAX_MIN BRIEF_CHECK_SKIP
unset WORKER MAX_JOBS
cd "$(dirname "$0")/../.." || exit 2
loc=$(pwd)
tmp="$(mktemp -d "${TMPDIR:-${TEMP:-/tmp}}/run-wave-refusals-test-XXXXXX")" || exit 2
trap 'rm -rf "$tmp"' EXIT

source "$loc/tools/tests/run-wave-lib.sh"
wave_init
build_template || exit 2

# The stub worker prints the `---- flash: worker exit` line and writes a worker log holding the brief's `refuse:`
# command; the real tools/refusals.dart reads it.
brief() { # brief <job> [extra line]...: a job brief that allows its own file and its report
  local j=$1
  shift
  printf 'allow: src/%s.txt · %s/%s-report.md\nreport: %s/%s-report.md\n' "$j" "$batch" "$j" "$batch" "$j" > "$repo/$batch/$j.md"
  [ $# -eq 0 ] || printf '%s\n' "$@" >> "$repo/$batch/$j.md"
}
stop_text() { cat "$repo/$batch/STOP.md" 2>/dev/null; }
row_has() { grep -qxF -- "$1" "$repo/$batch/REFUSALS.md" 2>/dev/null; } # row_has <exact row>

# 1. (a) A job refused `rm x` (STOP) is parked alone; its clean sibling is committed; REFUSALS.md has both rows and
#    STOP.md names the job, the command and "owner decision".
fixture refstop
brief ra 'refuse: rm x'
brief rb
printf 'ra rb\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "two briefs"
run_jobs --no-review
if [ "$rc" = 1 ] && logged "job ra parked: refused commands (owner decision)" && logged "REFUSAL STOP ra: rm x" &&
  done_has rb && ! done_has ra && logged "committed rb" && ! logged "committed ra" &&
  row_has "| ra | job | $tmp/refstop/wlogs/ra.log | 1 | 0 | 1 |" && row_has "| rb | job | $tmp/refstop/wlogs/rb.log | 0 | 0 | 0 |" &&
  stop_text | grep -qF "ra: rm x" && stop_text | grep -qF "owner decision" &&
  git -C "$repo" cat-file -e "HEAD:$batch/REFUSALS.md" && logged "refusals guard: park (guards1)"; then r=0; else r=1; fi
report "a job with a STOP refusal is parked alone, its sibling is committed, STOP.md names the command (exit 1)" "$r"

# 2. (b) A COUNTED refusal with result 0 is committed; run.log has the counted line and the row.
fixture refcounted
brief cb 'refuse: grep -rn foo lib | head -20'
printf 'cb\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "one brief"
run_jobs --no-review
if [ "$rc" = 0 ] && logged "refusals cb: counted 1, stop 0" && done_has cb && logged "committed cb" &&
  row_has "| cb | job | $tmp/refcounted/wlogs/cb.log | 1 | 1 | 0 |"; then r=0; else r=1; fi
report "a job with a COUNTED refusal and result 0 is committed and its counted line is in run.log (exit 0)" "$r"

# 3. (c) A STOP job whose stand-in result is 4 with only generated churn outside is still parked (the churn apply is not tried).
fixture refchurn
brief cc 'stub-rc: 4' 'churn-outside: docs/design/x.png' 'refuse: rm x'
printf 'cc\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "one brief"
run_jobs --no-review
if [ "$rc" = 1 ] && logged "job cc parked: refused commands (owner decision)" && ! logged "dropped generated churn" &&
  ! done_has cc && ! logged "committed cc"; then r=0; else r=1; fi
report "a STOP job with stand-in result 4 and only churn outside is parked, not applied (exit 1)" "$r"

# 4. (d) Over the 120-turn cap with result 0 and a report, but a STOP refusal: parked, no WARN, not accepted.
fixture refcap
brief runjob 'refuse: rm x'
printf 'runjob\n' > "$repo/$batch/waves.txt"
git -C "$repo" add -A && git -C "$repo" commit -q -m "one brief"
usage_row 130 20
run_jobs --no-review
if [ "$rc" = 1 ] && logged "job runjob parked: refused commands (owner decision)" && ! logged "WARN: job runjob used 130" &&
  ! done_has runjob; then r=0; else r=1; fi
report "a job over its 120-turn cap with result 0 and a STOP refusal is parked, not accepted (exit 1)" "$r"

if [ "$fails" -gt 0 ]; then
  echo "RESULT: FAILED: $fails of $cases case(s) failed"
  exit 1
fi
echo "RESULT: ok: $cases case(s) passed"
