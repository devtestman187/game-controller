# tools6 f1 report: the wave 2 musts

Brief: docs/briefs/m17/tools6/f1.md (owner Dec 1 "C": fix every confirmed must of the wave 2 review, tests first).

## Files changed

- tools/verify-batch.sh: the `unk` awk test (line 154) and the `killed` awk test (line 155) read the kind column (tab field 2, `$2`) instead of the worker-log column (`$3`). The preflight test on line 154 is unchanged (`$2 == "preflight" && $3 == "no log"`). The header (lines 32-33) names no column for `killed`, so it is unchanged.
- tools/tests/verify-batch-test.sh: the killed fixture row (line 194) is now the runner's row shape `| j1 | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |`. The two cases after it are unchanged.
- tools/run-refusals.sh: the counted note (line 45) prints `stop $stops` instead of the literal `stop 0`.
- tools/tests/run-refusals-test.sh: new case 3b after case 3: a log with `rm x` (STOP) and `grep -rn foo lib | head -20` (COUNTED), scanned as job `m`. It expects rc 1 and the note `NOTE: refusals m: counted 1, stop 1`. It also restores refusal-stops.txt after its check (see Departures).
- docs/briefs/m17/tools6/f1-report.md: this report (new file).

## Tests and computed values

Red runs (before the code fix; tests were changed first):

- `bash tools/tests/verify-batch-test.sh 2>&1 | tail -n 30`: `FAIL refusals-killed-no-owner (want: FAIL refusals: killed row(s) with no owner: line in REVIEW.md or REPORT.md: j1)`, and the output shows `FAIL refusals: UNKNOWN row(s) for: j1`. `FAIL refusals-killed-owner (want: OK refusals: 2 row(s), none UNKNOWN, every STOP row has an owner: line)`, same cause. Both are the cause the wave 2 review named: the kind column is read as the worker-log column.
- `bash tools/tests/run-refusals-test.sh 2>&1 | tail -n 30`: `FAIL a STOP and a COUNTED refusal return 1 and the counted note prints the real stop count (rc 1)`, and `RESULT: FAILED: 2 of 28 case(s) failed`. The second failure was `refusal_stop_text`, caused by the new case's `m: rm x` line in refusal-stops.txt (see Departures). It was not in the brief's expectation.

Green runs (after the fixes):

- `bash tools/tests/verify-batch-test.sh 2>&1 | tail -n 30`: all 30 visible lines are PASS, ending `PASS refusals-killed-owner`. The test prints no RESULT line. Its full output is more than 30 lines, so I did not see every line (see Questions).
- `bash tools/tests/run-refusals-test.sh 2>&1 | tail -n 30`: `RESULT: ok: 28 case(s) passed`; case 3b PASS, `refusal_stop_text` PASS.
- `bash tools/tests/run-wave-refusals-test.sh 2>&1 | tail -n 30`: `RESULT: ok: 4 case(s) passed`. Seconds: not measured (the tool shows no duration).
- `tools/mine.sh 2>&1 | tail -n 30`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. mine.sh runs no shell test, so it checks nothing in these shell files.

Values for the expectations:

- Killed fixture: `| j1 | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |`. With the fixed awk, `unk` is empty for j1 (kind is `killed`), `killed` is `j1`, and the owner check gives `nokill` = ` j1` with no owner line, or nothing with the `owner:` line in REPORT.md.
- With the owner line the j2 row `| j2 | job | /w/j2.log | 0 | 0 | 0 |` gives `2 row(s)`.
- Case 3b: `rm x` is a STOP (stop 1), `grep -rn foo lib | head -20` is COUNTED (counted 1); rc 1; note `NOTE: refusals m: counted 1, stop 1`.

## Departures from the brief

- Case 3b restores refusal-stops.txt after its check (`stops_before` / `printf`). Without it case 12 (`refusal_stop_text`) fails, because its expected text is exact. The brief did not mention this; it is needed to keep the existing case passing.
- The new case is labelled `3b`, not renumbered, so the existing case numbers and comments stay as they were.
- The first red run of run-refusals-test.sh had two FAILs, not one (3b, and the case 12 fallout described above). I quoted both.
- Header lines 32-33 of verify-batch.sh were not changed: they name no column for `killed`.
- Not run: `tools/check.sh` (correctly left to the script); dart analyze (no Dart changed).

## Wave 2 musts: status

- verify-batch.sh:154 and :155 (kind column): fixed.
- verify-batch-test.sh:194 (fixture shape): fixed.
- run-refusals.sh note `stop 0`: fixed; case 3b covers it.
- Not in this job (the brief's scope): the wave 2 "should" and "could" items, and the k5 handcommit MISSING gap.

## Review

The brief's `review:` step is for a separate reviewer (against f1.md, this report and the diff). I did not run it.

## Questions

1. verify-batch-test.sh prints no RESULT line and mine.sh does not run it, so the full output (more than 30 lines) was not checked line by line. Should the test end with a RESULT line and a non-zero exit on FAIL, like run-refusals-test.sh?
2. refusal-stops.txt is one shared file for all cases in run-refusals-test.sh. Case 3b restores it by hand. Would a per-case stops file (set `WORK`/the file path per case) be the better fix?
3. Wave 2 decision (k1): `refusals_killed` always writes kind `killed`, also for review jobs. Is the kind column wanted for reviews?

## Suggestions

- run-refusals.sh header (lines 1-8) still says a job is parked for a STOP or UNKNOWN only; it now also writes `killed` rows. One sentence would close the wave 2 "should" (not in f1's scope).
- docs/briefs/m17/tools6/k1-report.md:58-59 claims 4/4 refusals; verify-batch did not accept the killed row until this fix. The status should say so.

## Commit message — a draft

tools6 f1: killed rows by kind column; real stop count in note

verify-batch.sh read the worker-log column (tab field 3) for killed rows, but the runner
writes killed in the kind column, so every killed job FAILed and its owner check never ran.
Both awk tests now read the kind column (field 2). The killed fixture has the runner's row.
run-refusals.sh's counted note printed "stop 0" for every job; it prints the real stop count.
Tests: the killed fixture, and a STOP plus COUNTED case in run-refusals-test.sh.
Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

tools6 f1 done: verify-batch reads the kind column for killed rows and the refusals note prints the real stop count (tests red then green); open: the wave 2 shoulds (run-refusals header, k1 status row), and the MISSING guard still skipping handcommit.

## Delete

- none
