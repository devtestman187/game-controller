job: guards1 g2b — verify-batch.sh: the `refusals` and `handcommit` checks and their cases, from try 3's evidence
stop: no change beyond these two checks and the cases; no change to an existing check or case; no wiring into the runner
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/guards1/evidence-g2-try3/g2-try3.diff:295-413 (the verify-batch-test.sh hunk at 295-352 and the verify-batch.sh hunks at 353-413: copy exactly) · tools/verify-batch.sh:20-35 and 105-125 (where the hunks go) · tools/tests/verify-batch-test.sh:100-119 (where the cases go) · owner Dec 1: "1A, 2A 3A"
changes: tools/verify-batch.sh (checks `refusals` and `handcommit`; header comment lines) · tools/tests/verify-batch-test.sh (11 new cases: refusals-unguarded, handcommit-unguarded, refusals-missing-file, refusals-no-row, refusals-unknown-row, refusals-ok, refusals-stop-no-owner, refusals-stop-owner, handcommit-no-code, handcommit-hand, handcommit-owner)
model: haiku
turns: 35
expected-min: 25
tests-first: exempt the new cases fail before the checks exist (record the failing output in the report)
do:
1 Change files only with Edit (or Write for a new file). Run tests only as plain `bash tools/tests/<name>.sh` or with `2>&1 | tail -n 30`. Never: `> file`, /tmp, NAME=value, unset, export, env, for loops, `time`, `command -v`, `$(...)`, `$?`. A refused command is never reworded unless it was a plain read; write each refused command into your report. A refused write, delete, move, git write, redirect, outside path or settings command: STOP at once and say so in the report. Test that can break: tools/tests/verify-batch-test.sh (its old cases stay green; the whole script under 90 s: put its seconds in the report).
2 Tests first: apply the verify-batch-test.sh hunk (diff lines 295-352) to tools/tests/verify-batch-test.sh with Edit: the new lines go after the `expect bad-use` line and before the last line `[ "$fails" = 0 ] || exit 1`. Run `bash tools/tests/verify-batch-test.sh 2>&1 | tail -n 30` BEFORE the script change and put the red lines in the report.
3 Apply the two verify-batch.sh hunks (diff lines 353-413) with Edit: the header comment lines and the new block before the final `if [ "$fail" = 0 ]`. Copy exactly.
4 Run `bash -n tools/verify-batch.sh` and `bash tools/tests/verify-batch-test.sh 2>&1 | tail -n 30`: all PASS. Report: red output, green last lines, every refused command, "no departure" or each changed line and why.
allow: tools/verify-batch.sh · tools/tests/verify-batch-test.sh · docs/briefs/m17/guards1/g2b-report.md
check: format
review: for the wave review give one verdict for g2b; compare both files with the evidence hunks (g2-try3.diff lines 295-413) and list every departure; judge the logic on its own too: the evidence code was never reviewed.
report: docs/briefs/m17/guards1/g2b-report.md
