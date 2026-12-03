# Wave 4 review (c3, c4, c5), read-only

## Summary

small fixes
Counts: 2 must, 5 should, 3 could.
1. must: tools/tests/run-wire-test.sh:141: case 13 now passes without the removal commit (its own stop's STOP.md commit carries the same subject).
2. must: tools/tests/run-wire-record-test.sh:53 and :63: cases 2 and 3 pass on the old runner, so they do not test the new push switch.
3. should: docs/briefs/m17/rec1/c3-report.md:62: question 1 says commit-record.sh is 100644; git ls-files -s shows 100755.

## Findings

- **must** tools/tests/run-wire-test.sh:141 Case 13 greps the stub's subject `batch records (stub)`, but the stop in the same run (RUN_MAX_MIN=0) commits its own STOP.md with that subject, so the check passes even if the removal is never committed; the old check on `removal of the last stop` was the loosened part → assert the removal instead: the first line of the stub's record-args log names `$batch/STOP.md`, or restore a subject the runner itself writes.
- **must** tools/tests/run-wire-record-test.sh:53 and :63 Cases 2 (RUN_PUSH=1 moves origin) and 3 (NO_PUSH=1 wins) pass on the old runner, which pushed every record and honoured NO_PUSH; c3's report says "by design", which the rule for new tests does not allow → in case 2 also assert that origin holds no `batch records` commit (the old save() pushed each record commit, the new one never does), so the case fails on the old code.
- **should** tools/tests/run-wire-record-test.sh:93 The sed extract copies save_extras but not `pushing()`, so in case 7 `pushing` is undefined and `pushing || return 0` returns through the error path; the push branch of save_extras is never run → add `/^pushing()/p` to the sed range.
- **should** tools/run-jobs.sh:185 and :187 save_extras does not check `git add`, `git commit` or `git push`; a failed commit returns non-zero to the caller at :350, which ignores it, and the run still reports DONE with the extras uncommitted → `|| stop "save_extras could not commit: $*"` on the commit line (swallowed error, guidelines §2).
- **should** docs/briefs/m17/rec1/c3-report.md:62 Question 1 claims tools/commit-record.sh is mode 100644 in the index and that the `[ -x ]` guard refuses every record commit; `git ls-files -s` gives 100755 and `test -x tools/commit-record.sh` passes in this worktree → delete question 1 and its open item from the status row.
- **should** tools/run-jobs.sh:50, :52, :53, :54, :55, :57, :59, :60, :61, :64 (comment lines), :181, :184, :187, :343, :350 These lines are new or changed by wave 4 and are over 120 columns → rewrap them to 120.
- **should** docs/briefs/m17/rec1/c4-report.md:1 The report has no `## Summary` block (run-findings.md flags it); the runner's check looks for it in the first 40 lines → add a Summary block of at most 12 lines.
- **could** tools/run-jobs.sh:170 save() discards its first argument (`shift`), yet every caller still passes a message (run-jobs.sh:268, :319, :353, :376; run-steps.sh:198, :203, :211; run-review.sh:85, :113, :143, :153, :169) → drop the parameter from save() and its callers, or say in the comment why it stays (brief says "$msg unused").
- **could** docs/briefs/m17/rec1/running-thumb-batch-SKILL-draft.md:24 The `:50` block says batch-close's records go through `tools/commit-record.sh`; tools/batch-close.sh:14 says "Commit afterwards with named paths" and commits nothing itself → reword to "the close-out commit goes through `tools/commit-record.sh <named paths>`" after the owner checks the close-out sequence.
- **could** docs/dev-tools.md:464 and docs/flash-digest.md:28 Both still describe the old runner: dev-tools says it "commits and pushes each job", flash-digest starts it with `NO_PUSH=1`. Wave 4 did not touch either file → update them in a docs job, or list them in the next brief.

## Decisions to confirm

- Records are no longer pushed, even with RUN_PUSH=1 (tools/run-jobs.sh:170-180; c3 question 2). The old save() pushed each record commit; confirm this is wanted.
- tools/commit-record.sh accepts only docs/briefs/m17/<batch>/ paths (tools/commit-record.sh:21, :58-60), so a batch in another milestone stops at its first record commit (c3 question 3).
- Case 13's expectation was changed rather than the runner's behaviour kept under test (finding 1); confirm the fix chosen.
- save()'s message argument is kept and dropped (tools/run-jobs.sh:170-173), as the brief asked; see the could finding above.
- docs/driver-kit.md:139 drops the brief's "no spaces" from the rule (c4 question 1); confirm the wording.
- c5's draft leaves `:63` and `:66` unchanged, and extends `:50`, `:64` and `:67` beyond the brief's list (c5 questions 1 and 3).
- A new test file (tools/tests/run-wire-record-test.sh) was used although run-wire-test.sh runs in 58 s; G9 allows a new file for new tests, so this is fine if the owner agrees.
- tools/tests/run-wire-lib.sh:190 now sets NO_PUSH=1 in the fixture rather than in run_jobs and start_jobs; other test files still set it themselves.

## Could not check

- No test was run in this review (the c3 red run, the 42 s and 58 s timings, and the 12 + 7 cases were not re-run); the "fails on the old code" lines in c3-report.md are taken from the report.
- The c3 tests-first order (red before the runner edit) cannot be seen from the commits.
- `git check-ignore -v` was refused ("requires approval"); not read: whether an ignored, untracked always-fine file would be skipped silently by save_extras' plain `git add` (tools/run-jobs.sh:185, where the old code used `-f`). pubspec.lock is tracked (`git ls-files`), so that file is not affected.
- Whether a fresh Windows clone keeps the exec bit of tools/commit-record.sh: `test -x` passes here and core.fileMode is false; a checkout without the bit would make the `[ -x ]` guard refuse every record commit.
- The draft's `:98` line says the runner job commits REPORT.md; not checked against tools/batch-report.sh or the runner.
- docs/coding-guidelines.md was read whole; its §5 (game code), §6 (portability) and §8 (protocol) do not apply to these bash and doc changes.
- docs/review-rules.md was read whole; part B does not apply (no game code).

## Commit message — a draft

review: wave 4 (c3, c4, c5) findings for Claude

Read-only review of the wave 4 diffs against their briefs and the rules.
Two must findings: run-wire-test.sh case 13 no longer proves the removal
commit, and cases 2-3 of run-wire-record-test.sh pass on the old runner.
Also: save_extras swallows git errors, long lines, and a wrong question
in c3-report.md about commit-record.sh's mode.

## Status row

rec1 wave 4 review: 2 must, 5 should, 3 could; the fixes (case 13, cases 2-3, save_extras errors, the c3 mode question, long lines, the c4 Summary) are open for Claude.

## Delete

- none
