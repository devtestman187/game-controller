# guards1 g2d: wire the refusals guard into the runner

## Summary

Done: the new test file (cases (a) to (d), renumbered 1 to 4) was written and run red first, then the wiring was applied from the evidence hunks. All four cases pass after the wiring; the must-pass suites pass except the five known `run-wire-test` failures.

### Files changed

- `tools/tests/run-wave-refusals-test.sh` (new): header, the unsets, `cd`, `loc`, `tmp`, trap, `source` of `tools/tests/run-wave-lib.sh`, `wave_init`, `build_template || exit 2`, the helpers `brief`, `stop_text`, `row_has` (diff 199-206), cases 1 to 4 (diff 208-253 as (a) to (d)), and the final RESULT block as in `run-wave-test.sh`.
- `tools/run-jobs.sh` (+4, now 380 lines): the five hunks at about 188, 258, 282, 359 and 368: `REFUSALS.md` added to `save`, `refusals_start` after the worker note, `refusals_scan preflight` after the preflight, `refusal_suffix` on the parked stop line, `refusals_end` after `final_review`.
- `tools/run-review.sh` (+2, now 171): `refusals_review` in `flush_reviews` and in `final_review`.
- `tools/run-wave.sh` (+6, now 234): the guarded source line with its two comment lines, `refusals_park` in `finished_job` (after `usage_wall`), `leftover_park` in `leftovers`.
- `docs/driver-kit.md` (+1 bullet, "Refusals (guards1)").

### Tests, red first

`bash tools/tests/run-wave-refusals-test.sh` before the wiring: `RESULT: FAILED: 4 of 4 case(s) failed`. Every case failed red. The `tail -n 20` I used only showed the last FAIL line, which is case (d) (job over the 120-turn cap with result 0 and a STOP refusal: `WARN ... (its own checks passed; accepted)`, committed). The names of (a) to (c) were not in the tail, so I cannot name their individual red output; the count is what the runner printed.

### Tests, green after the wiring (each run once, plain `tail -n 20`)

- run-wave-refusals-test: `RESULT: ok: 4 case(s) passed`
- run-wave-test: `RESULT: ok: 5 case(s) passed`
- run-affected-test: `RESULT: ok: 8 case(s) passed`
- run-jobs-split-test: `RESULT: ok: 13 case(s) passed` (includes "the sizes hold (runner 380 <= 380, wave 234, steps 249 and review 171 < 250)" and "bash -n accepts the runner and its three sourced files")
- run-stops-test: `RESULT: ok: 28 case(s) passed` (about 4 minutes, within the 600000 ms timeout)
- run-wire-test: `RESULT: FAILED: 5 of 12 case(s) failed`, run twice with the same five names, all with `worker: claude` in the log. The five are exactly the known ones: "a failed check writes STOP.md with the cause and commits it (exit 1)"; "the STOP file writes STOP.md with its cause and commits it (exit 1)"; "result 4 with only generated churn (site/shots, the test's *-results.json) is applied (exit 0)"; "result 4 with only churn outside and a patch that does not apply copies the job's own paths (exit 0)"; "result 4 with only churn outside and an empty patch copies the job's own paths (exit 0)". No name outside these five failed.

### Size pins (`wc -l`)

- `tools/run-jobs.sh` 380 (limit 380)
- `tools/run-wave.sh` 234, `tools/run-steps.sh` 249, `tools/run-review.sh` 171 (each under 250)

### Departures from the evidence hunks

1. The driver-kit bullet sits after the two-line continuation of the "Two lines at most" bullet, before "Exit codes", as the hunk places it (the brief's "after the Two-lines bullet" is the same position, read with the hunk).
2. The test file header is my own wording, not a copy of the diff (the diff has no header); the case labels are "# 1. (a)" to "# 4. (d)"; the comment "Cases 5-11 (guards1 g2)" of the diff became a plain comment, and the case-(a) comment is shortened to the header's own description.
3. No other departures: the runner hunks and the driver-kit bullet are copied as they are.

### Self-check (review-rules part A)

1. Host setups: the new cases run the TV-less runner path (job runner with stub worker); the review and preflight rows are covered by the same functions, not by a separate case.
2. Kept state: `REFUSALS.md` starts with the run and is committed by `save`; no kept state is added.
3. Combination with the pause menu, away, "Get ready", dropped link, results, leaving: not applicable (shell runner); the refusal park runs before the apply, cap and kept arms (comment in `run-wave.sh`).
4. Stayed inside `allow:`; `verify-batch.sh` and its test untouched (`git status` shows neither changed).
5. Stop: none needed.
6. Look: not applicable (no UI).

### Not verified

- The brief asks that every top-level line of `run-wave.sh`, `run-steps.sh` and `run-review.sh` works when sourced alone under `set -u`. I could not run that check: the permission layer refused the `bash -c '...; . file && echo ok'` form (a compound command). The new `run-wave.sh` line is guarded by `${dir:-}`, and `bash -n` passes in `run-jobs-split-test`, but the sourced-alone run itself is not verified.
- `tools/mine.sh` reported `0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`: it covers Dart only, so the shell files and the new test were checked by the tests above, not by a format or analyze pass.

## Questions

1. Is the `run-wire-test` failure set (five cases with `WORKER=claude`) to be fixed in its own job? I did not touch it.
2. Should the sourced-alone check become a test case in `run-jobs-split-test` so it runs in the gate?

## Suggestions

- Add the "sourced alone under set -u" check as a case in `run-jobs-split-test.sh`, which is outside this job's allow list.

## Commit message — a draft

runner: wire the refusals guard into run-jobs, run-review and run-wave

Each worker run's refused commands are read by tools/run-refusals.sh and written to
REFUSALS.md. run-jobs.sh starts the guard, scans the preflight and parks a job with a
STOP refusal (its siblings go on); run-review.sh records a review row; run-wave.sh
parks before any apply and parks a leftover only for the job whose allow: holds it.
driver-kit.md gets one bullet. Four cases in run-wave-refusals-test.sh: 4 red before
the wiring, 4 green after. run-wire-test keeps its 5 known WORKER=claude failures.

## Status row

guards1 g2d: refusals guard wired into run-jobs, run-review and run-wave, driver-kit bullet, 4 cases in run-wave-refusals-test (red before, green after). Open: the 5 known run-wire-test failures (WORKER=claude), and the sourced-alone check of the runner files was not run.

## Delete

- none
