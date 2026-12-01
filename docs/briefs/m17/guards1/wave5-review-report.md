# guards1 wave 5 review (g2a, x1, g2b)

## Summary

Verdict: **small fixes**. Counts: must 0, should 3, could 8.
Top three:
1. tools/run-refusals.sh:80 `refusals_end` ends the run STOPPED on any stop line, including a job's STOP (line 42), which contradicts the file header (lines 4-6: a job STOP only parks the job).
2. tools/run-refusals.sh:80 `refusals_end` has no test in tools/tests/run-refusals-test.sh.
3. tools/run-refusals.sh:14 `refusal_tree` default branch (FLASH_WORKTREES unset, the path a real run takes) is never tested; the test sets FLASH_WORKTREES for the whole file.

Copies: tools/run-refusals.sh, tools/tests/run-refusals-test.sh and the verify-batch hunks match the evidence (only CRLF differs). x1 (tools/refusals.dart:262-266) is correct; 2 of its 3 cases fail on the old code, the COUNTED guard passes on both, as the x1 report says.

## Findings

- **should** tools/run-refusals.sh:80 `refusals_end` stops the run whenever refusal-stops.txt is non-empty, and job STOPs and UNKNOWNs are written there too (lines 38, 42), so a parked job ends the run STOPPED; the header (lines 4-6) and the comment at line 80 say only a review's STOP does → make the end rule read review entries only (own file or a kind prefix), or change the header if a job STOP ending the run is intended.
- **should** tools/run-refusals.sh:80 `refusals_end` has no test (grep finds no `refusals_end` in tools/tests/run-refusals-test.sh) → add cases: a review STOP ends STOPPED, a clean run and a job-only STOP do not (per the decision above).
- **should** tools/run-refusals.sh:14 `refusal_tree` default branch `$(dirname "$PWD")/...-jobs` is never run by a test (run-refusals-test.sh:27-28 sets FLASH_WORKTREES for the whole file) → add a case run with FLASH_WORKTREES unset that expects `<parent>/<repo>-jobs/flash-...`; the rule itself matches tools/flash.sh:81 and :481-482.
- **could** tools/run-refusals.sh:71 `600` is a bare number in `${t:0:600}` (also named in the comment at line 67) → a named constant at the top of the file with its unit in the name, e.g. `refusal_text_max_chars=600`.
- **could** tools/run-refusals.sh:74 `refusal_suffix` has no caller in these files and no test (the g2a report says so) → leave it out of this job or move it to the job that wires the runner (no dead code in the wave).
- **could** tools/tests/run-refusals-test.sh:123 the expected text takes the `e:` part from refusal-stops.txt itself, so that line is not checked against a fixed string → write the literal `e: <reason>` text.
- **could** tools/tests/run-refusals-test.sh:158 the "parks nothing" check uses `${#parked[@]} = 1`, which depends on the array left by test 14 → reset `parked=()` before line 157.
- **could** tools/verify-batch.sh:158 `git diff-tree` without `--root` prints nothing for a root commit, so a root commit with code is never counted (unreachable with `base..tip`) → add `--root`.
- **could** tools/verify-batch.sh:161 `grep -qF "$s8" done.txt` is a substring match, so any 8 characters in done.txt pass → match the sha at the start of a line or as a whole word (`grep -qw`).
- **could** tools/verify-batch.sh:139 `$2 != "job"` drops a job named `job` from the rows; it then shows as "no row" (a FAIL, not a silent pass) → compare against the header row by line number instead.
- **could** lines over 120 columns, all new: tools/run-refusals.sh:9,17,42,55,59,67,97; tools/tests/run-refusals-test.sh:8,91,113,114,123,125,143,144,158,185; tools/tests/verify-batch-test.sh:140,143,146,156,158; tools/verify-batch.sh:139,142,155,158 → wrap, or keep as copied (the copies are exact, see Decisions).

## Decisions to confirm

- tools/run-refusals.sh:80: whether a job's STOP should end the run STOPPED (the code does; the header says it should not). This decides finding 1.
- tools/run-refusals.sh (whole file) and tools/tests/run-refusals-test.sh: LF line endings where the evidence `.txt` files are CRLF. Departure from "copy exactly"; the report of g2a says LF matches the other tools/*.sh. Accept or convert.
- g2b report, Refusals item 1: the refused compound command (it held `$?`) was split into its separate plain commands. The rule says a refused command is never reworded unless it was a plain read; the split is a reword. Confirm it is acceptable.
- x1 report: the brief says "71 existing cases"; the run shows 75 PASS including the 3 new ones, i.e. 72 existing. The brief's count was off by one; the case count was not re-measured by x1.
- tools/refusals.dart:263: a nested `xargs` recurses and returns without a separate check of the outer `xargs`; this is the owner's spec (x1 brief), and `xargs xargs` with no inner command is still STOP (line 260).

## Could not check

- Test runs: I ran no test suite (the review changes nothing); the red and green outputs and timings (24 s, 41 s) come from the workers' reports. The g2b red tail shows only 2 of the 11 new cases; the other 9 red results are not in any report.
- Hunk fidelity: every `+` line of the evidence hunks (g2-try3.diff 295-352 and 353-413) is present in the repo file (grep -vxF); the reverse direction (lines added in the repo but not in the evidence) rests on the diff stat (44 and 49 added lines), not on a line-by-line count.
- tools/run-wave.sh (the runner that will source run-refusals.sh) is not in this range; refusals_park, refusals_review and refusals_end can only be judged as functions, not in a live run.
- Guidelines and review rules: I used the worker extract in the brief, not the full docs/coding-guidelines.md and docs/review-rules.md. Part A host and kept-state lines are N/A for shell tools, as each report says; I accepted that.
- docs/briefs/m17/guards1/run-findings.md contains only a note about g3; it has no entry about these three jobs.

## Commit message — a draft

review: guards1 wave 5 (g2a x1 g2b): small fixes needed

Second-pair review of the run-refusals, nested xargs and verify-batch
refusals/handcommit jobs. The copies match the evidence and the x1 fix
is right. Open: refusals_end stops the run on job STOPs (header says
review only) and has no test; refusal_tree's default path and the
600-character limit have no test and no name. Five could-level notes
on test order, expectations and long lines.

## Status row

guards1 wave5 review: done — verdict small fixes (0 must, 3 should, 8 could); open: refusals_end ends the run on job STOPs (decide), its missing test, the refusal_tree default-path test, the report's decisions to confirm.

## Delete

- none
