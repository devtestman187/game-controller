# guards1 g2d2 — report

Verdict: the two evidence hunks are wired exactly as in `evidence-g2-try3/g2-try3.diff` (driver-kit 5-12, run-review 62-77). No departures from the hunk text. Size pin holds (run-review.sh 171 lines, under 250).

## Files changed

- `tools/run-review.sh` (+2 lines, 170 → 171): `declare -F refusals_review > /dev/null && refusals_review "$j" "$LOGS/flash-$j-review.log"` in `flush_reviews`, right after `rm -f "$WORK/run-rev-$j.done"`; `declare -F refusals_review > /dev/null && refusals_review run-review "$LOGS/flash-run-review.log"` in `final_review`, right after `run_review || rc=$?`. Guarded by `declare -F`, so inert until `run-jobs.sh` calls `refusals_start` (g2d1).
- `docs/driver-kit.md` (+1 bullet): "- Refusals (guards1): ..." inserted after the "Two lines at most per machine" bullet (its continuation line "The side line takes in m17 ..."), before "## 5. Waiting". Text copied from the hunk.

Not touched: run-refusals.sh, run-jobs.sh, run-wave.sh, run-wave-lib.sh, verify-batch.sh, or any other file.

## Checks

- `bash tools/tests/run-jobs-split-test.sh 2>&1 | tail -n 20`: PASS, `RESULT: ok: 13 case(s) passed`; sizes line `runner 376 <= 380, wave 228, steps 249 and review 171 < 250`.
- `bash tools/tests/run-refusals-test.sh 2>&1 | tail -n 20`: PASS, `RESULT: ok: 23 case(s) passed`, including `refusals_review writes a finding for a review's STOP and parks nothing` and `refusals_review writes no finding for a review without refusals`.
- `wc -l tools/run-review.sh`: 171 (pin < 250).
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. No Dart file changed, so format and analyze have nothing to check; the shell and markdown edits were checked by the two tests above and the size pin.
- Not run: the other named tests (the runner's combined check runs them); `tools/check.sh` (the script runs `check.sh format` after the job).

## Review

- One verdict for g2d2 against its evidence hunks: PASS, with the departures list empty.
- The run-review hunk has unit cover only (`run-refusals-test`, cases on `refusals_review`) until g2e. Nothing exercises the two call sites in `flush_reviews` and `final_review` end to end.
- Sourced-alone under `set -u`: the two added lines sit inside functions and are guarded by `declare -F`, so an undefined `refusals_review` is skipped, not an error. I did not source the file alone (the brief forbids loading a runner outside a test), so this is by reading, not by run.

## Tests-first

Exempt, no red-first: this hunk has no test of its own here. Its cases (e), (f), (f2) belong to g2e.

## Questions

1. The driver-kit bullet describes the full guard (owner decision, `handcommit`, `owner:` lines, `verify-batch.sh` checks, `REFUSALS.md` rows for every worker run). Parts of that behaviour come from g2d1 and later jobs. Should the bullet state that it applies once `run-jobs.sh` calls `refusals_start`, or wait until g2e?
2. `mine.sh` covers only Dart. The shell edit's only check here is the unit test plus the size pin. Is that enough for g2d2?

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

guards1 g2d2: refusals_review hook in run-review.sh, driver-kit bullet

Call refusals_review from flush_reviews (per review) and final_review (the run's
review), guarded by declare -F so it stays inert until run-jobs.sh calls
refusals_start. Add the "Refusals (guards1)" bullet to docs/driver-kit.md after
the two-lines bullet. Both are the g2-try3 evidence hunks copied as they are;
run-review.sh is 171 lines (pin under 250). Case (e), (f), (f2) tests follow in g2e.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

guards1 g2d2 done: run-review.sh calls refusals_review in flush_reviews and final_review (inert until refusals_start); driver-kit Refusals bullet added. Open: the run-review hunk has unit cover only until g2e (cases e, f, f2); the driver-kit bullet's full behaviour depends on g2d1.

## Delete

- none
