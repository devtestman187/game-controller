#!/usr/bin/env bash
# Part 3 of 5 of the run-stops tests (part 1 is run-stops-test.sh; the shared setup is run-stops-lib.sh):
#   hung-job guard (tune4 T2), phase lines (M2), the partial review stub (T5), the worker's stdin (K1)
#
#   bash tools/tests/run-stops-hung-test.sh
. "$(dirname "$0")/run-stops-lib.sh"

# 7. tune4 T2, the hung-job guard: a job whose worktree and log show no change for RUN_JOB_IDLE_MIN minutes is killed and
#    logged "hung" (parked, the sibling is committed). A job that keeps writing files is not hung however long it runs.
fixture hung
mkdir -p "$tmp/wt-hung"
brief hj "stub-sleep: 27" "stub-worktree: $tmp/wt-hung"
brief sib
waves "hj sib"
export RUN_JOB_IDLE_MIN=3 RUN_IDLE_POLL_S=1
run_jobs
if [ "$rc" = 1 ] && logged "job hj hung: no file of its worktree or log changed for 3 min" && logged "committed sib" && ! done_has hj; then r=0; else r=1; fi
report "a job with no file change for RUN_JOB_IDLE_MIN is logged hung and parked; its sibling is committed (exit $rc)" "$r"
fixture busy
mkdir -p "$tmp/wt-busy"
brief bj "stub-sleep: 8" "stub-worktree: $tmp/wt-busy" "stub-touch: $tmp/wt-busy"
waves bj
run_jobs
if [ "$rc" = 0 ] && done_has bj && ! logged "hung"; then r=0; else r=1; fi
report "a job that keeps writing files for longer than RUN_JOB_IDLE_MIN is not hung (exit $rc)" "$r"
unset RUN_JOB_IDLE_MIN RUN_IDLE_POLL_S

# 9. tune4 M2, phase lines: run.log names the phases (preflight is skipped here, worker, check, apply), each closing the last.
fixture phases
brief pj
waves pj
run_jobs
if grep -q "phase: worker" "$repo/$batch/run.log" && grep -q "phase: check (tests-first took " "$repo/$batch/run.log" &&
  grep -q "phase: apply (check took " "$repo/$batch/run.log"; then r=0; else r=1; fi
report "run.log carries phase lines: worker, tests-first, check (tests-first took ...), apply (check took ...)" "$r"

# 10. tune4 T5: a run review that wrote no REVIEW.md leaves a partial stub (a REVIEW.md always exists).
(
  B="$tmp/rev"; LOGS="$tmp/rev"; mkdir -p "$B"; WORK="$tmp/rev"
  note() { :; }; save() { echo "saved $*" >> "$tmp/rev/saves"; }; finding() { echo "finding $*" >> "$tmp/rev/saves"; }
  unchurn() { :; }; run_review() { return 1; }; outside_files() { :; }; CHURN_OUTSIDE=x
  . "$loc/tools/run-review.sh"
  run_review() { return 1; }
  final_review
) > "$out" 2>&1
if grep -q '^## Summary' "$tmp/rev/REVIEW.md" 2> /dev/null && grep -q 'partial' "$tmp/rev/REVIEW.md" && grep -q "stub" "$tmp/rev/saves"; then r=0; else r=1; fi
report "a run review with no REVIEW.md leaves a partial stub that is saved" "$r"

# 11. tune4 K1: the worker is started with </dev/null: a worker that reads stdin sees EOF, not the runner's input.
fixture stdin
printf 'typed\n' > "$tmp/typed"
export STUB_STDIN_OUT="$tmp/stdin-out"; : > "$STUB_STDIN_OUT"
brief sj "stub-stdin: yes"
waves sj
run_jobs < "$tmp/typed"
if [ "$rc" = 0 ] && grep -q "^stdin:EOF" "$STUB_STDIN_OUT"; then r=0; else r=1; fi
report "the runner starts the worker with </dev/null (it read: $(cat "$STUB_STDIN_OUT"))" "$r"

finish
