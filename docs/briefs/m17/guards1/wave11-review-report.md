## Summary

Verdict: small fixes
Counts: must 2 · should 3 · could 3
Copy check: the four changed files and the new test match docs/briefs/m17/guards1/evidence-g2f/g2f-proto.diff line for line; no departure found.
1. Two new tests pass on the old code (must): run-wave-refusals3-test.sh:81 (case 2) and run-refusals-test.sh:209 (second start). Brief's rule: such a test is a must; Claude decides keep-and-label or drop.
2. run-refusals-test.sh:204 asserts the files are cleared after a stop; that holds only because the test's stop() stub returns (run-refusals.sh:67 falls through to rm at :68). The real stop (run-jobs.sh:168) ends the run, so the files stay.
3. g2f-report.md:33 points the 120-column question at the wrong file: lines 114-115 are in run-refusals-test.sh and are not new.

## Findings

- **must** tools/tests/run-wave-refusals3-test.sh:81 Case 2 passes on the old code: the old refusals_start removes the stop file, so the second start has no stop line, as in the new code. → Keep it only as a named regression guard and say so in the report, or drop it.
- **must** tools/tests/run-refusals-test.sh:209 "refusals_start does not stop a second time" passes on the old code (the old refusals_start also never stops), so the new behaviour it names is not shown by it. → Say in the report it is a regression guard, or drop it; the stop-once check is case 17 at :204.
- **should** tools/tests/run-wave-refusals3-test.sh:2-5 The header describes three behaviours (a review's STOP parks nothing, a debug leftover parks only its job, a leftover in an unallowed file stops the wave) and cites guards1 g2e; the file has only cases 1 and 2 (paused-wave review STOP named once, job STOP not re-stopped). → Rewrite the header to name cases 1 and 2 and g2f.
- **should** tools/tests/run-refusals-test.sh:204 The `! -e` checks on refusal-stops.txt and refusal-told.txt after a stop pass only because the stub at :35 returns and run-refusals.sh:68 runs rm; the real stop exits and keeps both files, so this asserts the mock. → Drop the two `! -e` checks from the stop assertion; assert the cleared files in the no-stop start at :207-209.
- **should** docs/briefs/m17/guards1/g2f-report.md:33 Question 1 says run-wave-refusals3-test.sh lines 114-115 run past 120 columns; the new long lines are run-wave-refusals3-test.sh:14, 31, 62, 65 and run-refusals.sh:63, 71 (lines 114-115 of run-refusals-test.sh are old). → Correct the question to name those lines.
- **could** tools/run-refusals.sh:67 The STOP text is the untold list cut at 600 characters (:76) plus " (noted after the last stop was written)", so it can run to about 640 characters; driver-kit.md:10 says "cut at 600 characters". → Cut after the suffix is added, or say "about 600" in driver-kit.md.
- **could** tools/run-refusals.sh:63 and :71 New comment lines run past 120 columns (shell is not dart-formatted, so style only). → Wrap the comments.
- **could** tools/tests/run-wave-refusals3-test.sh:13 "each case sets its own below" is false: no case sets a RUN_* limit; the cases only set RUN_PAUSE_AFTER_WAVE. → Reword to say the limits are unset for the nested runner.

## Decisions to confirm

- A paused wave's review STOP (case 1) is shown only at the next start; the run then goes on, but REFUSALS.md keeps the STOP row and driver-kit.md:10 says verify-batch fails a STOP row without an `owner:` line. Confirm the owner should answer a review STOP they were never shown at the pause.
- refusal_told marks every line named, including lines past the 600-character cut (run-refusals.sh:76, :79), so those reach only run.log. Confirm that is wanted; driver-kit.md:10 says so.
- Not tested: a job STOP and a paused wave in the same run (rule A3 pair). Confirm whether it is needed now.

## Could not check

- No test was run (review is read-only). The red-first counts and the pass counts (27/27, 2/2, 3/3, 4/4) are the report's claims; run.log has only the "committed g2f" line at 17:16 and no test output.
- The owner-line rule for verify-batch comes from driver-kit.md:10 only; tools/verify-batch.sh was not read.
- Whether run-jobs.sh:168 `stop` exits on every path is taken from its own comment; the function body was not read.
- The existing case at run-refusals-test.sh:136-138 may also pass only through the stub's fall-through; not traced.

## Commit message — a draft

review of guards1 wave11 (g2f): findings only

Read-only review of the g2f job (f80400a5) against its brief, the evidence
diff and the coding and review rules. No code or test changed.
Must: two new tests pass on the old code (run-wave-refusals3-test.sh case 2;
run-refusals-test.sh second start). Should: the run-wave-refusals3 header
describes other cases; a stub-only file check in run-refusals-test.sh:204;
a wrong line reference in g2f-report.md. Could: comment widths, a 600-cut
that can run to about 640 characters, a false comment in the new test.

## Status row

guards1 wave11 review (g2f): done, verdict small fixes (must 2, should 3, could 3); open: those fixes and the two owner decisions in the report.

## Delete

- none
