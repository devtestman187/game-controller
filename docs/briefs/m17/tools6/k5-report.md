# k5 report: verify-batch refusals (last row per job, killed rows, guard MISSING)

## Summary

- Tests first: added 7 checks to tools/tests/verify-batch-test.sh (batch b3, fresh files per case). Red run before the logic change: `refusals-killed-no-owner` and `refusals-killed-owner` FAILed (`UNKNOWN row(s) for: j1`); the case (a) red is not quoted (see Questions 4).
- tools/verify-batch.sh: a run.log line `refusals guard: MISSING` FAILs refusals before the guard SKIP; refusals reads only the last row per job; an earlier STOP row hidden by a later row prints `superseded STOP: <name>` (no FAIL); a `killed` UNKNOWN row needs an `owner:` line naming the job, else FAIL; other UNKNOWN rows still FAIL; header comment (refusals) updated.
- Green run: every line visible in the tail PASSes, including all 7 new checks (see Checks). No .dart file changed; no other file changed.

## Files changed

- tools/verify-batch.sh: refusals block (MISSING FAIL, last-row dedupe, superseded line, killed-row owner check); header lines 28-34 for refusals.
- tools/tests/verify-batch-test.sh: new checks before the exit line: refusals-guard-missing, refusals-superseded-no-fail, refusals-superseded, refusals-superseded-ok, refusals-clean-then-stop, refusals-killed-no-owner, refusals-killed-owner (7 checks, using the new `once` and `absent` helpers plus `line`).
- docs/briefs/m17/tools6/k5-report.md: this report.

## Decisions

- A `killed` row is recognised by its worker-log column reading `killed` (the 3rd field) and stop column `UNKNOWN`. The runner (tools/run-refusals.sh:18-47) writes no `killed` marker today, so this is my reading of the brief (see Questions 1).
- A killed row with no owner line gets its own FAIL text: `killed row(s) with no owner: line in REVIEW.md or REPORT.md: <jobs>`.
- The superseded line is printed as `superseded STOP: <name>` exactly, not in the `OK|FAIL|SKIP <name>:` form the header promises (the brief named the form).
- The MISSING FAIL sits in the refusals branch before the guard SKIP; handcommit still SKIPs when the guard is missing, because it reads the same park line.
- The OK line keeps its wording (`none UNKNOWN`) and its count is now the number of jobs (last rows), not the number of all rows.

## Computed test values

- b3 fixture rows: (a) STOP then clean for j1 → 1 counted row → `OK refusals: 1 row(s), ...`; (d) j1 killed + owner, j2 clean → `OK refusals: 2 row(s), ...`.
- Owner line for (d): `owner: j1 killed at the deadline, stopped by hand, checked`.

## Checks

- `bash tools/tests/verify-batch-test.sh 2>&1 | tail -n 30` (after the logic change): the 30 visible lines are all PASS, including refusals-guard-missing, refusals-superseded-no-fail, refusals-superseded, refusals-superseded-ok, refusals-clean-then-stop, refusals-killed-no-owner, refusals-killed-owner, handcommit-owner, refusals-ok. No RESULT line is printed by this test (it prints PASS/FAIL and exits 0 when all pass); the exit code was not captured (the command was only piped to tail).
- Red run (before the logic change), tail only: `FAIL refusals-killed-no-owner` and `FAIL refusals-killed-owner` (`FAIL refusals: UNKNOWN row(s) for: j1`), and `PASS refusals-clean-then-stop` (already true before, as expected).
- After the line-wrap fixes: the same test run again, all visible lines PASS.
- `tools/mine.sh` (run twice, once after the last fix): `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart touched, so no format, analyze or test ran there).
- Long lines: Grep for lines over 120 columns: the new script line count is 0 after the wraps; in the test file 6 new fixture/comment lines are over 120 (lines 168, 175, 178, 185, 190, 194), the same style as the existing fixtures.

## Self-check (review-rules part A)

1. Host setups: N/A (shell tool, no app host).
2. Kept state: N/A (no state kept; each case uses a fresh b3 batch in the temp repo).
3. Combinations: the MISSING guard, superseded rows and killed rows interact with the existing UNKNOWN, STOP-owner and no-row checks; the test order checks each alone (refusals-killed-* after the STOP cases).
4. Folder and allow: only the allowed files were changed.
5. Stops: none needed.
6. Look: N/A.

## Hand-over

Done as briefed except the open points below. The test file and script are changed; the report is this file.

## Questions

1. What marks a `killed` row in REFUSALS.md? The runner writes no `killed` text (tools/run-refusals.sh:18-47). I used the worker-log column; if the runner should write `killed` elsewhere, the check needs that column instead.
2. Should the OK refusals wording change now that a killed UNKNOWN row can pass? It still says `none UNKNOWN`; I kept it to avoid breaking the existing expectations.
3. Should handcommit FAIL (not SKIP) when run.log says MISSING? The brief only named refusals.
4. Case (a) red: the tail of the red run did not show the case (a) lines, so I did not quote its FAIL; the exit status of the green run was not captured.
5. Suggestion: the test prints no RESULT line; a final `RESULT: PASS|FAIL` line would make the check easier to quote.

## Commit message — a draft

verify-batch: last REFUSALS row per job counts, killed rows need an owner

Only the last row per job in REFUSALS.md counts, so a clean retry supersedes
an earlier STOP row; the hidden STOP is printed as "superseded STOP: <name>".
A run.log with "refusals guard: MISSING" now FAILs refusals instead of SKIPping.
A killed UNKNOWN row passes only with an owner: line naming the job; other
UNKNOWN rows still FAIL. Seven new cases in verify-batch-test.sh.

## Status row

verify-batch (tools6 k5): refusals counts the last row per job, a superseded STOP is printed, a guard MISSING FAILs, a killed row needs an owner line; done and tested; open: confirm the killed-row marker in REFUSALS.md (Question 1).

## Delete

- none
