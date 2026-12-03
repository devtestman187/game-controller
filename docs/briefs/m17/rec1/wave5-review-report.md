# rec1 wave5 review: f3 (the five must findings)

## Summary

- Verdict: **small fixes**
- Counts: must 1, should 0, could 1
- 1. Must 1 (run-wire-test.sh:143) still passes when the removal is never committed: the stop's own record also names `$batch/STOP.md`, so the first-line grep cannot tell the two apart.
- 2. Must 2, 3, 4 and 5 read as correct against the code and the diff; their old-code failure is not verified (see Could not check).
- 3. The f3 report's commit-message draft says case 13 checks "the removal is the first record call", which the fixed line does not check.

## Findings

- **must** tools/tests/run-wire-test.sh:143 `head -n 1 "$STUB_RECORD_ARGS" | grep -qF -- "$batch/STOP.md"` still passes without the removal, because `save_stop` (tools/run-steps.sh:194-199) records `run.log` and `STOP.md` at the end of every stop, so the first record line contains `$batch/STOP.md` either way → compare the line exactly, `[ "$(head -n 1 "$STUB_RECORD_ARGS")" = "$batch/STOP.md" ]`, since the removal's save passes `STOP.md` alone (tools/run-steps.sh:211) and the stop's save passes `run.log` first; and correct the claim at docs/briefs/m17/rec1/f3-report.md:69-70.
- **could** tools/tests/commit-record-paths-test.sh:134 the comment cites `commit-record.sh:64`, a line number that goes stale on the next edit to commit-record.sh → cite the rule by name ("the batch check at the end of the path loop") instead.

## Decisions to confirm

- tools/tests/run-wire-test.sh:143: the fixed check depends on the removal being the first record call, which holds only because `clear_last_stop` runs at start (tools/run-jobs.sh:260) before any save; owner should confirm that ordering is meant to be fixed.
- tools/tests/commit-record-paths-test.sh:153-155: the new never-tracked refusal repeats the message of the existing case at :116 in another repo; the worker kept both on purpose, owner may drop one.

## Could not check

- Old-code failure of the new assertions for must 2, 4 and 5: not run; needs the pre-f3 runner or the c1 core, which I did not check out.
- Must 1 mutation (removal skipped): not run; the finding above comes from reading tools/run-steps.sh:194-211 and tools/run-jobs.sh:260.
- Comment claim "the c1 core accepted it too" at tools/tests/commit-record-paths-test.sh:147-148: not verified.
- Seconds for the four test runs: not in the diff and not re-run by me; I ran no tests.
- docs/briefs/m17/rec1/run-findings.md: searched for f3, must, "old code", removal and code-health; no entry matched; not read whole.
- docs/coding-guidelines.md and docs/review-rules.md: checked against the worker extract and the review-rules headings only; not read in full.

## Commit message — a draft

review: wave5 f3 test fixes, one must still open

Read-only review of the f3 must fixes (4 test scripts, REVIEW.md marks).
Must 1 (run-wire-test.sh:143) still passes when the removal is not committed,
because the stop's own record also names STOP.md; it needs an exact first-line
match. Verdict: small fixes. No code changed by this review.

## Status row

rec1 wave5 review (f3): verdict small fixes; open: must 1 (run-wire-test.sh:143 exact first-line match), could 1 (commit-record-paths-test.sh:134 line-number comment); old-code red runs for must 2, 4, 5 not verified.

## Delete

- none
