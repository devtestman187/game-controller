# Review of wave 6 (rec1 f4): case 13 exact compare and REVIEW.md:18 mark

## Summary

- Verdict: **small fixes**.
- Counts: 0 must, 1 should, 1 could.
- Top findings:
  1. **should**: docs/briefs/m17/rec1/f4-report.md:26 claims the no-stop start is covered by other cases; no assertion checks it.
  2. **could**: docs/briefs/m17/rec1/REVIEW.md:18 still points at run-wire-test.sh:141; the assertion is now at :143.
  3. The exact compare itself is correct: lock_take writes nothing to STOP.md, the fixture never creates REFUSALS.md, and B is the relative `docs/briefs/fix`, so `$batch/STOP.md` matches.

## Findings

- **should** docs/briefs/m17/rec1/f4-report.md:26 Self-check A2 says the no-stop start "is covered by the other cases in the same run (all 12 passed)". The only removal assertion is tools/tests/run-wire-test.sh:142 (a positive check); no case asserts that a start with no committed STOP.md records no removal, so the claim is not shown by the file → add a case that starts with no STOP.md and asserts `logged "removed the last stop"` is absent and no record call names STOP.md before the stop, or correct the self-check line to say it is untested.
- **could** docs/briefs/m17/rec1/REVIEW.md:18 The pointer `tools/tests/run-wire-test.sh:141` is stale: the assertion is at run-wire-test.sh:143 and its comment at :140-141 → when Claude next edits REVIEW.md, point it at :143 (the brief limited this job to the mark, so it was left as is).

## Decisions to confirm

- run-wire-test.sh:143 relies on the removal being the first record call of the run. That holds because clear_last_stop runs at run-jobs.sh:260 before any save (refusals_start, run-refusals.sh:72, does not save; the `rm -f "$B/STOP"` at run-jobs.sh:259 records nothing). A future save before :260 makes case 13 fail (a false fail, never a false pass). Confirm this coupling is acceptable.
- The exact compare was kept rather than checking all record lines. A later save in the same start that writes STOP.md first would fail the case; this is intended but worth knowing.

## Could not check

- The RESULT line (`RESULT: ok: 12 case(s) passed`) and the "about 65 s" timing are from the worker's report; I did not run tools/tests/run-wire-test.sh, so they are not reproduced here.
- The old-code proof of case 13 (exact compare fails without the removal) is reasoned from the code, not run: without the removal, line 1 of record-args would be `docs/briefs/fix/run.log docs/briefs/fix/STOP.md` (save_stop, run-steps.sh:198). The driver runs the proof.
- `tools/mine.sh` result ("0 file(s) formatted") is from the worker's report and was not reproduced.

## Checks I made (read-only)

- lock_take (tools/run-steps.sh:235-249): writes only `$WORK/lock` (:248); no STOP.md write. The worker's answer is correct.
- REFUSALS.md: `save` appends it at tools/run-jobs.sh:174; the fixture (tools/tests/run-wire-lib.sh:172-192) writes none, so the exact compare is not broken by it. The worker's answer is correct.
- B is set from the argument (tools/run-jobs.sh:106) and run_jobs passes `docs/briefs/fix` (run-wire-lib.sh:194-199), so `$batch/STOP.md` matches `$B/STOP.md`.
- Diff: only run-wire-test.sh case 13 and REVIEW.md:18 changed; no leftovers (TODO, print, commented-out code); no line over 120 columns in the changed lines.
- Brief items 1-3 are done; item 4's run is reported by the worker and not reproduced (see above).
- Tests-first exemption (test-only change) is stated in the brief; no new behaviour was added to lib or runner code.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
wave6 review (f4): one should, one could; no code change

Read-only review of rec1 f4 (case 13 exact compare, REVIEW.md:18 mark).
The compare is correct: lock_take writes nothing to STOP.md, B is the
relative batch path, and the fixture never creates REFUSALS.md.
Open: f4-report.md:26 claims the no-stop start is covered by other
cases, and no assertion checks it; REVIEW.md:18 points at :141 where
the assertion is now at :143.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

rec1 wave6 review (f4): small fixes; 0 must, 1 should (f4-report self-check A2 claims a no-stop test that does not exist), 1 could (REVIEW.md:18 pointer to :141 is stale). Open: Claude's call on those two; the wire test RESULT and the old-code proof were not re-run here.

## Delete

- none
