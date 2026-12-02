# Review of wave2 (tools6 k6, k1, k5)

## Summary

Verdict: **needs Claude**. Counts: 2 must, 3 should, 3 could.

Top three:
1. **must** `tools/verify-batch.sh:154-155`: the killed-row checks read the worker-log column ($3) as the kind. k1 writes `| ka | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |` (`tools/run-refusals.sh:67`), so a limit- or idle-killed job makes verify-batch print `FAIL refusals: UNKNOWN row(s) for: ka` even with an `owner:` line.
2. **must** `tools/tests/verify-batch-test.sh:194`: the killed fixture (`| j1 | job | killed |`) has the wrong column layout, so the killed cases pass on the buggy code and never see a real k1 row.
3. **should** `tools/run-stop.sh:9-14`: the header still describes the STOP.md contents without the new FAIL/TIMEOUT repair quotes.

Cause of 1 and 2: k5 (20:20:54 start) and k1 (20:20:01 start) ran in parallel; k5 committed after k1 and did not pick up k1's row shape (`docs/briefs/m17/tools6/run.log:98-99`).

k6: no must. Its test-first red and the quote logic check out by reading.

## Findings

- **must** tools/verify-batch.sh:154 the UNKNOWN rule tests `$3 != "killed"`, but $3 is the worker-log column; the kind is $2 (refusals_scan and k1 write it there) → change to `$2 != "killed"`; then a killed row with no owner line gets the killed FAIL, and one with an owner passes.
- **must** tools/verify-batch.sh:155 the killed list tests `$3 == "killed"`, which never matches a real row, so the owner check at :157 never runs on a real killed row → change to `$2 == "killed"`.
- **must** tools/tests/verify-batch-test.sh:194 the fixture `| j1 | job | killed | UNKNOWN | UNKNOWN | UNKNOWN |` puts "killed" in the log column; the cases at :196 and :199 pass against the buggy code and would not catch a real row → use `| j1 | killed | no log | UNKNOWN | UNKNOWN | UNKNOWN |` (what `refusals_killed` writes); with that row the current code gives `FAIL refusals: UNKNOWN row(s) for: j1` (by reading; not run), so the case becomes fail-first for the fix at :154-155.
- **should** tools/run-stop.sh:9-14 the header says the file holds "the failing test names and error lines from run-check.log"; it does not say the repair note now quotes every FAIL and TIMEOUT line (k6 question 1) → add one sentence there.
- **should** tools/tests/run-stop-test.sh:248 the assertion `[ "$n" -le 40 ]` hard-codes the default STOP_MAX_LINES, and the comment at :241 says "20 lines here"; no case reaches the `(+N more)` cut or the tail cap, so the "STOP.md within STOP_MAX_LINES" part of the k6 brief is not exercised → add a case with more FAIL lines than STOP_MAX_LINES - 10 and assert the marker and the total ≤ STOP_MAX_LINES.
- **should** tools/tests/run-stop-test.sh:241 (same case) "20 lines here" is the count the worker reported, but the test never checks it → assert the exact count, or drop the comment's number.
- **could** docs/briefs/m17/tools6/k5-report.md:68 the brief (step 3) asked for case (a)'s red to be quoted; the report says it was not. Test-first evidence for that case is missing → re-run the red and quote the FAIL line.
- **could** tools/run-refusals.sh:2-4 the header describes one row per job from the worker log; it does not say `refusals_killed` writes a `killed` row with no log → add one sentence.
- **could** tools/run-stop.sh:94 `STOP_MAX_LINES - 10` (and :100 `- 9`, :162 `- 7`) are bare offsets; the existing lines use them too, so this is style debt → name them if this file is touched again.
- **could** docs/dev-tools.md:464 (not touched by the wave) says STOP.md "keep[s] selftest's FAIL lines" and does not mention TIMEOUT or the repair-note quotes → update when docs are next touched.

## Decisions to confirm

- k5: the killed-row marker is read from the wrong column (see the two musts); the intended design (kind `killed`, UNKNOWN counts, owner line required) should be confirmed once the fix lands.
- k5: a killed row passes with any `owner:` line naming the job; no check that the job's work was reviewed. Confirm this is the owner policy.
- k5: the OK line still says `none UNKNOWN` while killed UNKNOWN rows can pass (k5 question 2); the wording is now misleading.
- k5: `refusals guard: MISSING` now FAILs refusals but handcommit still SKIPs (k5 question 3); confirm.
- k6: quoted lines take room from the run.log tail, and at STOP_MAX_LINES=10 the quoted block is empty (k6 question 2); the quoted FAIL lines repeat the errors section; confirm both.
- k1: a killed job's worker log is never read, so its refusals are unknown; the row says `no log`, and verify-batch now needs an owner line for it. Confirm that is wanted.
- k1: the idle case copies run-guard.sh into its own fixture only (k1 question 1); other fixtures do not get the idle guard.

## Could not check

- No test or check was run; this review is by reading only. The red/green claims in the three reports are not confirmed by me. The verify-batch result for the corrected fixture is computed by reading the awk, not run.
- The timing of the new k1 cases (30 s stub sleeps, 120 s script limit) was not measured.
- `docs/briefs/m17/tools6/run-findings.md:1` notes that k1's report has no Summary block; the k1 brief does not require one, so I did not count it.
- `docs/coding-guidelines.md` is written for Dart; for the shell files I applied the size, leftover, magic-number and naming rules by reading. No TODO, BISECT, FIXME, or debug print was found in the changed files.
- The k5 "superseded" and killed-row logic was checked by reading only; the awk on the real `REFUSALS.md` format was not run on a real file.

## Commit message — a draft

Not applicable: this review changes no code and commits nothing. The report is the only change.

## Status row

wave2 review (tools6 k6 k1 k5): verdict needs Claude; done: k1 producer and k6 have no must (k6 has no open must); open (k5): 2 must in verify-batch (killed row read from the log column, fixture with the wrong layout), 2 should (run-stop header and the cut/limit case).

## Delete

- none
