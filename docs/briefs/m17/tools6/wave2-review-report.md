# wave2 review (k6, k1, k5): findings

## Summary

- Verdict: small fixes
- Counts: must 2 · should 3 · could 3
- 1. tools/verify-batch.sh:154-155: a real `killed` row from run-refusals.sh:67 never reaches the killed check, so every killed job FAILs as "UNKNOWN row(s)" even with an `owner:` line. The check reads the worker-log column; the runner writes `killed` in the kind column.
- 2. tools/tests/verify-batch-test.sh:194-199: the killed fixture uses the layout `| j1 | job | killed |`, which the runner never writes, so both killed cases pass for a shape that does not occur.
- 3. docs/briefs/m17/tools6/k5-report.md:30-31: the green claim rests on the last 30 lines of output and no exit code; the brief's red for case (a) and case (e) is not quoted.
- k6 and k1 match their briefs: every changed file is in its allow: list, the TIMEOUT pattern matches tools/selftest.sh:194-195, run-wave.sh is 241 lines and run-refusals.sh is 137 lines.

## Findings

- **must** tools/verify-batch.sh:154 `unk` excludes rows with `$3 != "killed"`, but tab field 3 is the worker-log column ("no log" for a runner killed row), so a killed row is counted as UNKNOWN → test `$2 == "killed"` (the kind column, tab field 2) here and in line 155.
- **must** tools/verify-batch.sh:155 `killed` is `$3 == "killed"`, which is never true for `| ka | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |` (run-refusals.sh:67), so the owner check (lines 156-157, 165-166) can never run → use `$2 == "killed"` as the fix for line 154 also.
- **must** tools/tests/verify-batch-test.sh:194 the fixture `| j1 | job | killed | UNKNOWN |` puts `killed` in the worker-log column, the one shape the runner never writes; the cases at lines 196-199 pass only because of it → rebuild the fixture as `| j1 | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |`; with the runner's row the owner case fails on the current code (the k5 red showed `UNKNOWN row(s) for: j1` for the same reason).
- **should** docs/briefs/m17/tools6/k5-report.md:30-31 the green run was read through `tail -n 30` with no exit code, and the test prints no RESULT line; 30 lines cannot show all cases → re-run with `; echo rc=$?` after the test and quote the exit code and the case count of the file, and quote the red for case (a) and case (e), which the brief asked for and the report leaves out (k5-report.md:31 and :54).
- **should** tools/run-refusals.sh:1-8 the header still says a job is parked for a STOP or UNKNOWN only; it now also writes `killed` rows (lines 63-69), which verify-batch treats differently → add one sentence on the killed row and that it is not parked here (the caller parks).
- **should** docs/briefs/m17/tools6/k1-report.md:58-59 the status row says "4/4 refusals4 cases" but the k1 change does not touch verify-batch, which fails the same killed rows (see the first two findings); say that the row shape is not yet accepted by verify-batch.
- **could** tools/tests/run-stop-test.sh:248 `[ "$n" -le 40 ]` hard-codes the default STOP_MAX_LINES; a caller's knob would not be tested → compare with `${STOP_MAX_LINES:-40}` or set the knob in the fixture.
- **could** tools/run-guard.sh:46 the default `10` for RUN_JOB_IDLE_MIN is now written in three places (lines 30, 44, 46) → one named default at the top of the file.
- **could** tools/run-stop.sh:9-14 the header says STOP.md holds "the failing test names and error lines"; the repair note now also quotes every FAIL and TIMEOUT line (lines 138-147) → add that sentence; k6-report.md:39 already asks for it.

## Decisions to confirm

- k1: the killed row uses kind `killed` and worker log `no log` (run-refusals.sh:67); k5 read the worker-log column instead. The runner's row is the one that exists, so the first two findings follow it.
- k1: `refusals_killed` always writes kind `killed`, also when a review job is the one killed; confirm the kind column is wanted for reviews.
- k1: the limit reason is "passed its limit" with no minutes (run-wave.sh:95); the minutes are already in limit_stop's note.
- k5: the OK line now counts jobs (last rows) and not all rows; the wording still says "none UNKNOWN" (tools/verify-batch.sh, the `say OK refusals` line).
- k5: handcommit still SKIPs when run.log says MISSING (k5-report.md:53); a MISSING guard can hide a hand commit.
- k6: quotes are not de-duplicated, and at STOP_MAX_LINES=10 there are no quotes (k6-report.md:40).

## Could not check

- tools/tests/run-wave-lib.sh (the `run_jobs` helper) is not in the review's read list; case 3 in run-wave-refusals4-test.sh sets no RUN_LIMIT_UNIT_S itself (the file's unset line removes it), so I could not confirm the 1 s unit k1 reports.
- docs/flash-digest.md ("Repair a stop") and the REFUSALS.md format description were not in the read list; the docs check is not done.
- No test was run by me (read-only review); the red and green results are taken from the reports and not confirmed.
- tools/selftest.sh:194-195 and :249-250 were read with Grep only; the `TIMEOUT` line forms match the k6 pattern.

## Commit message — a draft

review: wave2 (k6 k1 k5) findings, no code change

Review of the three wave2 jobs against their briefs, the coding guidelines
and the review rules. Two must findings: verify-batch.sh reads the
worker-log column for killed rows, but the runner writes killed in the
kind column, so a killed job always FAILs; its fixture hides this.
Findings only; no code or test was changed.

## Status row

wave2 review (tools6): done, verdict small fixes; open: verify-batch killed-row column and its fixture (must x2), k5 green evidence (tail only), run-refusals header.

## Delete

- none
