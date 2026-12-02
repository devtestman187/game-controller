# k10b report: run-refusals tests, tree default, comments

## Summary

- Status: done. All four allowed files changed; no behaviour change in any tools/*.sh (the one temporary edit to tools/run-refusals.sh was reverted, see Decisions).
- Tests run once each, quoted below: run-refusals-test.sh RESULT: ok: 30 case(s) passed; run-wave-refusals3-test.sh RESULT: ok: 2 case(s) passed; run-wave-refusals4-test.sh RESULT: ok: 4 case(s) passed. tools/mine.sh: RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested (it covers no .sh test).
- No .dart file changed, so no dart analyze or tools/fmt.sh was run.
- Red: the new case 17 cannot fail on the current guard, because the guard is right; a regression guard is the honest label. To show red, I made a temporary mutant (removed the `echo ... >> refusal-stops.txt` in refusals_scan, run-refusals.sh:43), ran the test once, and restored the line exactly. Result: `RESULT: FAILED: 6 of 30 case(s) failed`. Four FAIL lines were visible: "a review's STOP has a row of kind review and a line in refusal-stops.txt", "refusal_stop_text lists job and command of every stop line ...", "a real stop of each job leaves its line in refusal-stops.txt", "refusals_start stops on the lines no stop has named yet ...". The sixth FAIL was above the `tail -n 30` window and I did not see it.
- Changes are below under Files; each case's expected values are in its report line.

## Files

- tools/tests/run-refusals-test.sh: case 17 rewritten to use real stops (refusals_scan writes s1 and s2 through the real reader, the stop lines are checked in refusal-stops.txt, then refusals_start names only s2); new case: refusal_tree default with FLASH_WORKTREES set to "" (the file's own assignment; empty counts as unset); case 3b uses its own WORK (`$tmp/work-3b`) with its own refusal-stops.txt instead of saving and restoring the shared file by hand.
- tools/run-refusals.sh: comments only. Header gets one sentence: killed rows are written with no log and no refusal-stops line. The refusals_end header now states what it does: a stop line no stop has named yet ends the run STOPPED, naming all stop lines. (Temporary mutant at :43 was applied and reverted; the file is back to its original logic.)
- tools/tests/run-wave-refusals3-test.sh: header rewritten to say what the file tests now: two runs (a paused wave's review STOP named once by the next start; a job STOP already in STOP.md does not stop the next start).
- tools/tests/run-wave-refusals4-test.sh: case name at :57 now says "a repo where run-refusals.sh is not tracked at HEAD runs as before: DONE, no guard line".

## Checks

- Red (temporary mutant, run once): `RESULT: FAILED: 6 of 30 case(s) failed`; see Summary for the four lines shown.
- Green, run-refusals-test.sh (after the fixes): `RESULT: ok: 30 case(s) passed`. The new tree case reads `PASS refusal_tree with FLASH_WORKTREES unset is the -jobs folder next to the repository`.
- Computed values for the tree case: with FLASH_WORKTREES empty, refusal_tree gave `/e/AI/game-controller-m17-jobs/flash-20261201-223115-3168469-jobs/a`; the expectation is `$(dirname "$PWD")/$(basename "$PWD")-jobs/a`, the same as the file's default rule.
- run-wave-refusals3-test.sh: `RESULT: ok: 2 case(s) passed` (both PASS lines seen).
- run-wave-refusals4-test.sh: `RESULT: ok: 4 case(s) passed` (the renamed case's PASS line was above the tail window; the RESULT line covers it).
- Seconds: not timed, since the brief did not ask for it and none of the runs was near the 30 s or 120 s limit.
- My first green run failed on the tree case because the expectation used `pwd` (E:/ form) while the file reads `$PWD` (/e/ form). I changed the expectation to `$PWD`; that is a test bug, not a guard bug.

## Decisions

- Case 17 keeps the old assertions (the STOP text, one STOP line, both files gone) and adds one: after a real stop, refusal-stops.txt holds its line. Each stop is written by refusals_scan, not by hand.
- The "old guard" red was not available without a mutant, because no guard logic was changed. I used a temporary mutant, reverted it by Edit, and labelled the case a regression guard in this report.
- refusal_tree's default is checked with `FLASH_WORKTREES=""`, the file's own assignment; no `unset` and no `NAME=value` in a Bash command.
- Case 3b has its own WORK directory, so its stop line never reaches the shared file.

## Questions

1. The brief's "show the red against the old guard" cannot be done literally: there is no old guard in this job. I used the temporary mutant described above. Is that acceptable, or do you want the red from the git history of run-refusals.sh (a read-only `git show`, which I did not run)?
2. The loop at run-refusals-test.sh:219-230 still writes refusal-stops.txt by hand (printf). It is outside :204-214 and :209, so I left it. Should it also use real stops?
3. The case at :215-218 ("does not stop a second time") is now true almost by construction, since case 17 clears the files. Keep it or drop it?
4. run-wave-refusals3-test.sh no longer covers debug leftovers (its header said it did). Are those cases tested in another file now? If not, the owner should decide where they go.

## Suggestions

- Move the hand-written stop fixtures in the loop at :219-230 to real stops, as case 17 now does.
- Give tools/mine.sh a way to run the .sh refusal tests, so the three tests are not run by hand.

## Hand-over

- Files changed: the four files under Files above; nothing else.
- Temporary mutant: applied to tools/run-refusals.sh:43 and reverted in the same job; the final file has the original line.
- Not run: tools/check.sh (the job says the script runs it), no dart files changed.

## Commit message — a draft

run-refusals tests: real stops, tree default, per-case stops file

- Case 17 writes its stops through refusals_scan, so a lost stop line fails it.
- New case: refusal_tree's default (FLASH_WORKTREES empty) is the -jobs folder.
- Case 3b uses its own WORK and refusal-stops.txt instead of restoring the shared file.
- Comments: killed rows carry no log; refusals_end states its current behaviour.
- run-wave-refusals3 header says what it tests now; run-wave-refusals4 case name says "not tracked at HEAD".
- No behaviour change in tools/*.sh.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

tools6 k10b: run-refusals tests use real stops and a tree-default case, comments fixed; 30/30, 2/2, 4/4 green; open: the red check is a temporary mutant, not the old guard, and the debug-leftover cases of run-wave-refusals3 need a home (question 4).

## Delete

- none
