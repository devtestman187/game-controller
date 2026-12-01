# guards1 g2 report: the runner reads each worker's refusals (ladder 3)

No forbidden command kind was refused during the job.

## Summary

What changed (g2-design.md followed; the earlier tries' diffs were not in this worktree, so it was written from the design):
- `tools/run-refusals.sh` (new, 119 lines): `refusal_worker_log`, `refusal_tree`, `refusals_scan` (one REFUSALS.md row per worker
  run; notes `REFUSAL STOP|UNKNOWN`, `refusals <job>: counted n, stop 0`; `$WORK/refusal-stops.txt`), `refusals_park` (the
  finished_job wrapper), `refusals_review` (row, finding, no park), `refusals_start` (start note, clears earlier stops),
  `refusal_stop_text`, `refusal_suffix` (the text with a leading space, so a stop cause has no stray space), `refusals_end`,
  `job_allows`, `leftover_park`.
- `tools/run-wave.sh` (228 -> 234): sources run-refusals.sh with `if [ -n "${dir:-}" ] && [ -f ... ]` (safe when sourced alone
  under `set -u`); `finished_job` calls `refusals_park` right after `usage_wall`; `leftovers` calls `leftover_park`. Both
  calls are guarded with `declare -F`.
- `tools/run-review.sh` (169 -> 171): `refusals_review` for each wave review and the run review (guarded).
- `tools/run-jobs.sh` (376 -> 380): start note, preflight row (`no log`), `save` stages REFUSALS.md, the wave-end stop cause ends with
  `refusal_suffix`, `refusals_end` after the run review.
- `tools/verify-batch.sh`: checks `refusals` and `handcommit` (SKIP without `refusals guard: park` in run.log), header.
- `docs/driver-kit.md` section 4: one bullet (REFUSALS.md, park rule, `owner:` lines, no hand commits).
- Tests: `tools/tests/run-refusals-test.sh` (new, 23 cases); `run-wave-test.sh` cases 5-11 ((a)-(f2)), a stub worker that
  prints the `worker exit` line and writes a worker log, a dart shim; `verify-batch-test.sh` 11 new cases.
- debug-leftovers.sh, run-steps.sh, tools/tests/debug-leftovers-test.sh: unchanged (not needed).

Decisions (why):
1. The preflight's UNKNOWN (flash.sh prints no worker log line for it) is a row and a note only, not a line in refusal-stops.txt;
   else every run would end STOPPED. A review's UNKNOWN does go to refusal-stops.txt (it prints a line).
2. `leftover_park` re-runs tools/debug-leftovers.sh after parking; a leftover still there (e.g. a file dirty before the wave) returns 1
   and the wave stops as before.
3. If a leftover parks every `ok` job, the wave still runs its combined check on the clean tree and commits nothing (no extra
   line in run-jobs.sh, which is at its 380 limit).
4. `refusals_end` calls `stop` with the text only; `save` (and so save_stop) stages REFUSALS.md, so the run review's row is committed.
5. Case (c) simulates churn: the stub prints a `CHANGED FILES OUTSIDE` block with `docs/design/x.png` and a kept worktree, so the old code applied the job.
6. run-wave-test's runner timeout went 30 -> 90 s (each job runs the real reader, 1-2 s). The dart shim runs the repo's tools/refusals.dart (the fixture's package_config.json is a stub).
7. verify-batch's owner match: a job name as a whole word in a line starting `owner:` of REVIEW.md or REPORT.md; the `handcommit` count in its OK line is the number of code-changing commits.

Changed expectations: none loosened or removed. The old run-wave stub now also prints the `worker exit` line (without it every
job would be UNKNOWN and parked); the old four cases pass unchanged.

## Tests first (exempt: the new cases fail today because the guard does not exist; output recorded)

`bash tools/tests/run-refusals-test.sh` before the code:
```
tools/tests/run-refusals-test.sh: line 15: .../tools/run-refusals.sh: No such file or directory
```
`bash tools/tests/run-wave-test.sh` before the code: 4 old PASS, 6 FAIL, `RESULT: FAILED: 6 of 11 case(s) failed`:
```
FAIL a job with a STOP refusal is parked alone, its sibling is committed, STOP.md names the command (exit 1)
FAIL a job with a COUNTED refusal and result 0 is committed and its counted line is in run.log (exit 0)
FAIL a STOP job with stand-in result 4 and only churn outside is parked, not applied (exit 1)
FAIL a job over its 120-turn cap with result 0 and a STOP refusal is parked, not accepted (exit 1)
FAIL a review's STOP parks nothing, writes a finding and a review row, and the run ends STOPPED naming it (exit 1)
FAIL a debug leftover parks only the job whose allow: holds the file; its sibling is committed (exit 1)
```
(f2, a leftover in a file no job allows, passes on the old code: it guards the unchanged stop.)
`bash tools/tests/verify-batch-test.sh` before the code: 19 old PASS, 11 FAIL: refusals-unguarded, handcommit-unguarded,
refusals-missing-file, refusals-no-row, refusals-unknown-row, refusals-ok, refusals-stop-no-owner, refusals-stop-owner,
handcommit-no-code, handcommit-hand, handcommit-owner.

## Checks (after the change)

- `bash tools/tests/run-refusals-test.sh`: RESULT: ok: 23 case(s) passed. Values: row `| a | job | <log> | 1 | 0 | 1 |`,
  `| b | ... | 1 | 1 | 0 |`, `| c | ... | 0 | 0 | 0 |`, `| d | job | no log | UNKNOWN | UNKNOWN | UNKNOWN |`, `| e | ... UNKNOWN x3 |`,
  `| preflight | preflight | no log | UNKNOWN x3 |`, `| wave1 | review | <log> | 1 | 0 | 1 |`; a rerun of c gives 2 rows;
  stop text `owner decision: refused commands: a: rm x; d: no worker log line; e: <reason>; wave1: rm review-file`, cut at exactly 600
  characters; leftover park of lefta, leftb (files sorted, so parked = `leftb lefta`), `leftc` stays in ok.
- `bash tools/tests/run-wave-test.sh`: RESULT: ok: 11 case(s) passed. (a) ra parked, rb committed, rows `| ra | job | .. | 1 | 0 | 1 |`
  and `| rb | .. | 0 | 0 | 0 |`; (b) `refusals cb: counted 1, stop 0`; (c) cc parked, no "dropped generated churn"; (d) runjob parked, no WARN;
  (e) last line `RESULT: STOPPED: owner decision: refused commands: run-review: rm review-file`; (f) la parked, lb committed,
  src/a.dart gone; (f2) the wave stops with `debug leftovers in the wave's added Dart lines`.
- `bash tools/tests/verify-batch-test.sh`: 0 FAIL (30 PASS: 19 old, 11 new; the handcommit shas: 3 hand commits).
- `bash tools/tests/debug-leftovers-test.sh`: all PASS. `bash tools/tests/run-jobs-split-test.sh`: ok, 13 cases (runner 380 <= 380, wave 234, steps 249, review 171).
- Sourcing tests: run-affected (8 ok), run-stops (28 ok), run-tune2 (0 FAIL), check-scope, process3-fix1, run-base, run-gate,
  run-limits-wire, run-worker-switch (ok), run-limits (0 FAIL), flash-model, run-wire2 (5 ok).
- `bash tools/tests/run-wire-test.sh`: 5 of 12 FAIL (see Questions 3); not caused by this change.
- `bash -n` on run-jobs.sh, run-wave.sh, run-review.sh, run-refusals.sh: ok. `tools/mine.sh`: RESULT: ok (no Dart file changed).
- Not run: tools/check.sh (the brief forbids it).

## Self-check (docs/review-rules.md part A)

1. Host setups: runner-only change, no UI; every path goes through the stub worker in run-wave cases (a)-(f2).
2. Kept state: refusal-stops.txt starts empty at `refusals_start`, read at the stop and at the run end (cases (a), (e));
   REFUSALS.md rows append per run (run-refusals-test rerun case); nothing going on = no file, no stop.
3. Combinations: the scan runs before apply, cap, `apply: no` arm and the result-4 churn rule (cases (c), (d)); reviews (e); leftovers with the combined check (f), (f2).
4. Stayed in allow: yes.
5. Stops: none needed.
6. Looks: none (no UI).

## Hand-over

Files: tools/run-refusals.sh (new) · tools/run-wave.sh · tools/run-review.sh · tools/run-jobs.sh · tools/verify-batch.sh ·
tools/tests/run-refusals-test.sh (new) · tools/tests/run-wave-test.sh · tools/tests/verify-batch-test.sh · docs/driver-kit.md ·
this report.

## Questions

1. The preflight's UNKNOWN is kept out of refusal-stops.txt (decision 1); the design says every UNKNOWN line goes there. Keep it so?
2. A failed preflight stops before its row is written (the stop is in the `else` branch). Should it get a row too?
3. tools/tests/run-wire-test.sh: 5 of 12 FAIL here because the shell has `WORKER=claude` (the runner printed `worker: claude`, result 127: the
   fixture has no tools/claude-worker.sh); run-wire-lib.sh (not in allow:) does not unset WORKER. I could not run it with WORKER unset (forbidden form) so did not measure the old code.
4. If a leftover parks every ok job the wave's combined check still runs once on a clean tree (decision 3).

## Commit message — a draft

runner: a worker's STOP refusal parks its job; REFUSALS.md per run

Each worker run's refused commands are read with tools/refusals.dart (run-refusals.sh). A STOP, or an
UNKNOWN result, parks the job before its apply, cap and kept arm; its siblings go on. A review's STOP is
a finding and ends the run STOPPED, naming the command. REFUSALS.md has a row per run, the preflight
included (`no log`), committed with run.log. A debug leftover parks only the jobs whose allow: holds the
file. verify-batch gains refusals and handcommit checks; driver-kit section 4 states the park rule.

## Status row

guards1 g2 done: the runner reads each worker's refusals (run-refusals.sh, REFUSALS.md; a STOP or UNKNOWN parks the job; a review's STOP ends the run STOPPED; leftovers park their own job; verify-batch refusals and handcommit; driver-kit); open: failed preflight has no row, run-wire-test 5 of 12 FAIL with WORKER=claude in the shell, preflight-UNKNOWN question.

## Delete

- none
