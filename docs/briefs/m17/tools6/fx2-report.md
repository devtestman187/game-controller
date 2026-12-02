# tools6 fx2: verify-batch wording and handcommit on a missing guard

## Summary

- Changed `tools/verify-batch.sh`: the refusals OK line now reads "none UNKNOWN (killed rows with an owner: line allowed)"; the handcommit check no longer SKIPs when `run.log` has `refusals guard: MISSING`.
- Changed `tools/tests/verify-batch-test.sh`: one new case `handcommit-missing-guard` (fail-first); four existing OK-wording expectations updated to the new text; the file now ends with a `RESULT:` line (`RESULT: ok: 38 case(s) passed` / `RESULT: FAILED: n of 38 case(s) failed`).
- Red before the fix: `RESULT: FAILED: 5 of 38 case(s) failed` (the new case and the four wording lines).
- Green after the fix: `RESULT: ok: 38 case(s) passed`. Seconds: not measured (no timing taken).
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart changed; nothing to analyze).
- No Dart file changed, so no `dart analyze` or `tools/fmt.sh` was run.

## Files changed

- `tools/verify-batch.sh:168`: OK refusals wording now "none UNKNOWN (killed rows with an owner: line allowed), every STOP row has an owner: line".
- `tools/verify-batch.sh:170`: the handcommit SKIP is skipped when `run.log` has `refusals guard: MISSING`, so the commit check runs and FAILs with the hand commits named (it still SKIPs with no guard line at all).
- `tools/tests/verify-batch-test.sh`: new case at the end (batch b3, range `tip..hand`, expects `FAIL handcommit: commit(s) change code and are not in done.txt: 2662d9ee cc6941f5 c29abf50`); the four OK-refusals expectations (lines 145, 151, 189, 199) take the new wording; `cases=38` and the RESULT lines at the end.
- `docs/briefs/m17/tools6/fx2-report.md`: this report.

## Red and green

- Red (before the fix): `FAIL handcommit-missing-guard (want: FAIL handcommit: commit(s) change code and are not in done.txt: 2662d9ee cc6941f5 c29abf50)` with `SKIP handcommit: no 'refusals guard: park' line`; `RESULT: FAILED: 5 of 38 case(s) failed`.
- Green (after the fix): the same case `PASS handcommit-missing-guard`; `RESULT: ok: 38 case(s) passed`.

## Self-check (review-rules part A)

1. Host setups: not applicable (shell tool only).
2. Kept state: none; the test uses a temp repo removed on exit.
3. Combinations: the guard-MISSING path reuses the existing commit check; the test covers it (`handcommit-missing-guard`).
4. Stayed inside the three allowed files.
5. No stop needed.
6. Look: not applicable.

## Decisions

- The brief says "handcommit FAILs when MISSING". I read it as: with MISSING the commit check runs; it FAILs when hand commits exist and is OK when none do. A batch with MISSING and no hand commits therefore shows `OK handcommit: 0 commit(s)`.
- The OK wording: the parenthetical replaces "none UNKNOWN," rather than being added after it.

## Questions

1. Should MISSING with no hand commits also FAIL the handcommit line, as the literal brief reads? Today the refusals line already FAILs, so I kept the commit check's own result.
2. `cases=38` in the test is a hand-counted number; it must be bumped when a case is added. Counting the helpers' calls at runtime would remove this, but that changes every helper, so I did not.
3. The test's `tree: not churn` FAIL lines in the b1-b3 batches come from the test's own untracked folders; they were already there and are not part of this job.

## Hand-over

Checks run: `bash tools/tests/verify-batch-test.sh 2>&1 | tail -n 30` (red, then green); `tools/mine.sh` (ok, nothing to check). `tools/check.sh format` is left to the script that runs after this job.

## Commit message

verify-batch: handcommit checks when the refusals guard is MISSING

- OK refusals line names the killed-row allowance
- handcommit no longer SKIPs on a MISSING guard run; hand commits FAIL
- tests: new handcommit-missing-guard case; 38 cases, RESULT line added
- four OK-refusals expectations take the new wording

## Status row

fx2 done: verify-batch OK wording and the handcommit check on a MISSING guard, with a fail-first test (38 cases green). Open: whether MISSING with no hand commits should FAIL handcommit (question 1), and the hand-counted case total (question 2).

## Delete

- none
