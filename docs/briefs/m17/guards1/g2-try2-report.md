# guards1 g2 report: the runner reads each worker's refusals (ladder 2, second try)

## Summary

What changed (the design in g2-design.md, followed; the first try's diff was not in this worktree, so the code was written again from the design):
- `tools/run-refusals.sh` (new): `refusal_worker_log`, `refusal_tree`, `refusals_scan` (one REFUSALS.md row per worker run,
  `REFUSAL STOP <job>: <cmd>` and `REFUSAL UNKNOWN <job>: <reason>` notes, `refusals <job>: counted n, stop 0`, the
  `$WORK/refusal-stops.txt` lines), `refusals_park` (the finished_job wrapper), `refusals_start` (the
  `refusals guard: park (guards1)` start note), `refusal_stop_text`, `job_allows`, `ok_drop`, `leftover_park`.
- `tools/run-wave.sh` (228 -> 236 lines): sources run-refusals.sh; `finished_job` calls `refusals_park` right after
  `usage_wall`, before the apply, the cap and the kept arm; `leftovers()` parks only the ok jobs whose own `allow:` holds
  the leftover's file, and stops the wave as before when a leftover file no ok job allows.
- `tools/run-review.sh` (169 -> 171): `flush_reviews` and `final_review` scan each review: a row, and a finding for a STOP
  or UNKNOWN; nothing is parked.
- `tools/run-jobs.sh` (376 -> 379, limit 380): `refusals_start` after lock_take; the preflight row (`no log`); `save`
  stages REFUSALS.md when it exists; the wave-end stop cause ends with `refusal_stop_text`; `checks` is skipped when a
  leftover parked every job of the wave; the run ends STOPPED (after its commits) when the stop text is not empty.
- `tools/verify-batch.sh` (125 -> 166): checks `refusals` and `handcommit` (SKIP unless run.log has
  `refusals guard: park`); header comment.
- `docs/driver-kit.md` section 4: one bullet (REFUSALS.md, the park rule, `owner:` lines, a driver never commits a job by hand).
- Tests: `tools/tests/run-refusals-test.sh` (new, 14 cases); `tools/tests/run-wave-test.sh` cases 5-11 ((a), (b), (c),
  (d), (e), (f), (f2)) and a stub worker that writes a worker log; `tools/tests/verify-batch-test.sh` 11 new cases.

Tool refusals met during the job (the brief's forbidden kinds were not used; each of these is a tool approval, not a
kind listed in the brief, so I did not stop): `env | grep ...` ("requires approval"), `unset WORKER && bash ...`
("requires approval"), `grep -c ... <(...)` ("a command used as a file can't be checked"), a `grep` with a `{121,}`
quantifier ("requires approval"), and an `echo` with `${WORKER:-unset}` ("a variable in braces can't be checked").
Each was replaced by a plain command or the Grep tool.

Decisions (one line each, why):
1. The preflight's UNKNOWN is a row and a note, not a line in refusal-stops.txt: flash.sh prints no worker log line for it,
   so every run would otherwise end STOPPED. A preflight STOP line does go to refusal-stops.txt.
2. `refusal_stop_text` prints a leading space (nothing when empty), so callers append it without a stray space.
3. The run-end cause reads `refused commands of a review, see REFUSALS.md: owner decision: refused commands: ...`.
4. A folder without run-refusals.sh (older fixtures) keeps the old behaviour: `finished_job` skips the scan (`declare -F`),
   `leftovers` falls back to its old stop, and `run-wave.sh` defines `refusal_stop_text` as empty.
5. run-wave-test's timeout for run_jobs went from 30 to 90 s: each job now runs the real reader once (about 1-2 s).
6. run-wave-test's dart shim runs the reader from the repo's copy, not the fixture's (the fixture's
   `.dart_tool/package_config.json` is a stub and dart refused it; the first run showed `REFUSAL UNKNOWN one: the reader
   printed no result line`).
7. verify-batch-test's new cases use their own batch folder (`b2`); they read the one expected line (`expect_line`), not
   the exit code, because the b2 STATUS block is not in the fixture.
8. `save` stages REFUSALS.md with an inline expansion (no new line, to stay under 380).
9. `tools/debug-leftovers.sh` (in allow:) is not changed; the design needs no change there.

## Tests first (exempt: the new cases fail before the code, as the brief expects; the output is recorded here)

`bash tools/tests/run-refusals-test.sh` before the code (the file is new, so the sourcing fails first):
```
tools/tests/run-refusals-test.sh: line 32: E:/AI/game-controller-m17-jobs/flash-20261201-094847-1252986/tools/run-refusals.sh: No such file or directory
```

`bash tools/tests/run-wave-test.sh` before the code, the FAIL and RESULT lines (4 old cases PASS):
```
FAIL a job whose worker refused a STOP command is parked alone, its sibling is committed, the run names the command (exit 1)
FAIL a job with one COUNTED refusal and result 0 is committed and its counted line is in run.log (exit 0)
FAIL a job with a STOP refusal and stand-in result 4 is parked, not applied (exit 1)
FAIL a job over its 120-turn cap with result 0 and a report, but a STOP refusal, is parked, not accepted (exit 1)
FAIL a review's STOP parks nothing, writes a finding and a review row, and the run ends STOPPED naming it (exit 1)
FAIL a debug leftover parks only the job whose allow: holds the file; its sibling is committed (exit 1)
PASS a debug leftover in a file no job allows stops the wave, nothing parked or committed (exit 1)
RESULT: FAILED: 6 of 11 case(s) failed
```
(The case (f2) passes on the old code: it guards the unchanged stop. Its first version's old-code run is not a clean record.)

`bash tools/tests/verify-batch-test.sh` before the code: the 19 old cases PASS; the new ones FAIL. The run's tail showed
`FAIL refusals-stop-owner`, `FAIL handcommit-hand`, `FAIL handcommit-owner` and `FAIL handcommit-ok`; I did not capture the
whole list, so I do not state a count for the new failures on the old code.

## Checks (after the change, on the final tree)

- `bash tools/tests/run-refusals-test.sh`: `RESULT: ok: 14 case(s) passed`. Values: rows
  `| a | job | <log> | 1 | 0 | 1 |`, `| b | job | <log> | 1 | 1 | 0 |`, `| c | job | <log> | 0 | 0 | 0 |`,
  `| d | job | no log | UNKNOWN | UNKNOWN | UNKNOWN |`, `| e | job | <log> | UNKNOWN | UNKNOWN | UNKNOWN |` (its reason:
  the reader's line, recorded in the case), `| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |`, a rerun of c
  makes two rows; the stop text is ` owner decision: refused commands: a: rm x; d: no worker log line; e: <reason>; run-review: rm x`
  and is cut at exactly 600 characters; `refusals guard: park (guards1)` is the start note; job_allows, the leftover park
  (lefta parked, leftb stays ok) and the unowned leftover (nothing parked, ` src/x.dart`) pass.
- `bash tools/tests/run-wave-test.sh`: `RESULT: ok: 11 case(s) passed` (the 4 old cases and (a)-(f2)). Values: (a) `ra`
  parked, `rb` committed, rows `| ra | job | .. | 1 | 0 | 1 |` and `| rb | job | .. | 0 | 0 | 0 |`, the run's last line ends in
  `owner decision: refused commands: ra: rm x`; (b) `cb` committed, `refusals cb: counted 1, stop 0`, row `1 | 1 | 0`;
  (c) `cc` (stub result 4) parked, not applied; (d) `runjob` (130 turns, result 0) parked, no WARN; (e) `runjob` committed,
  the run review's row `| run-review | review | .. | 1 | 0 | 1 |`, `- REFUSAL STOP run-review: rm review-file` in run-findings.md,
  last line ends `owner decision: refused commands: run-review: rm review-file`; (f) `lefta` parked (`debug leftover in src/a.dart`),
  `leftb` committed, `src/a.dart` gone from the tree; (f2) nothing parked, `RESULT: STOPPED: debug leftovers in the wave's
  added Dart lines (1 found; ...)`.
- `bash tools/tests/verify-batch-test.sh`: 0 FAIL (30 PASS: 19 old, 11 new). New values: refusals-ok
  `OK refusals: 3 row(s), ...`; the FAIL messages `no row for done job(s): j2`, `UNKNOWN row(s) for: j1`,
  `STOP row(s) with no owner: line in REVIEW.md or REPORT.md: j2`; handcommit `FAIL handcommit: commit(s) change code and are
  not in done.txt: <8-char sha>`, then `OK handcommit: 1 commit(s); ...` with an owner line or a done.txt line.
- `bash tools/tests/debug-leftovers-test.sh`: 0 FAIL.
- `bash tools/tests/run-jobs-split-test.sh`: `RESULT: ok: 13 case(s) passed` (runner 379 <= 380, wave 236, steps 249 and
  review 171 < 250).
- `bash tools/tests/run-tune2-test.sh` (extracts `leftovers()`): 6 PASS, 0 FAIL (it prints no summary line).
- `bash tools/tests/run-stops-test.sh`: 28 PASS; `bash tools/tests/run-limits-test.sh`: 15 PASS.
- `bash tools/tests/run-wire-test.sh`: 5 of 12 FAIL, see Questions (not isolated from the environment).
- `bash -n` on run-refusals.sh, run-wave.sh, run-jobs.sh, run-review.sh, verify-batch.sh: OK.
- `wc -l`: run-wave.sh 236, run-jobs.sh 379, run-review.sh 171, run-steps.sh 249, run-refusals.sh 116.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart file changed).
- Not run: tools/check.sh (the brief forbids it; the script runs its format step).

## Self-check (docs/review-rules.md part A)

1. Host setups: runner-only change, no UI. Each setup's path is the wave test's stub worker (flash) and the review
   path; the phone and TV setups are not touched. Covered by run-wave cases (a)-(f2).
2. Kept state: `refusal-stops.txt` starts empty (`refusals_start`) and is read at the stop (case (e), (a)); REFUSALS.md
   rows append per run (run-refusals-test case 7; a rerun adds a row).
3. Combinations: the scan runs before the apply, the `apply: no` arm and the cap (cases (c), (d)); reviews (case (e));
   leftovers with the combined check (cases (f), (f2)); the pause and the host-away cases are not touched by this change.
4. Stayed in allow: yes (run-steps.sh and debug-leftovers.sh unchanged).
5. Stops: none needed. The gaps are in Questions.
6. Looks: none (no UI).

## Hand-over

Files:
- tools/run-refusals.sh: new; the refusal helpers (see Summary).
- tools/run-wave.sh: source line, a `refusal_stop_text` fallback, `finished_job` scan, `leftovers()` parks by allow:.
- tools/run-review.sh: review scans in flush_reviews and final_review.
- tools/run-jobs.sh: refusals_start, the preflight row, save stages REFUSALS.md, the wave-end and run-end stop text, the checks guard.
- tools/verify-batch.sh: refusals and handcommit checks; header.
- tools/tests/run-refusals-test.sh: new, 14 cases.
- tools/tests/run-wave-test.sh: stub worker writes worker logs and refusals; dart shim; fixture copies; review templates; timeout 90; cases 5-11.
- tools/tests/verify-batch-test.sh: 11 new cases (batch b2) before the exit line.
- docs/driver-kit.md: section 4 bullet.
- docs/briefs/m17/guards1/g2-report.md: this report.

## Questions

1. The preflight's UNKNOWN is kept out of refusal-stops.txt (decision 1). The design says every UNKNOWN line goes there;
   if you want that literally, every run would end STOPPED until flash.sh prints a worker log line for --preflight. Which do you want?
2. A preflight that fails stops before its row is written (the stop comes first, in the `else` branch). A failed preflight
   therefore has no REFUSALS.md row. Acceptable, or should the scan run in that branch too?
3. Case (c) was specified as "stand-in result 4 with only churn outside". The test does not write churn outside the
   list; it proves the park for result 4 only (carried from the first try).
4. tools/tests/run-wire-test.sh: 5 of 12 FAIL in this shell, e.g. `FAIL a failed check writes STOP.md with the cause and
   commits it (exit 1)`; its runner printed `worker: claude` and the job's result was 127. `run-jobs.sh:134` turns
   `WORKER=claude` into `FLASH_CMD=tools/claude-worker.sh`, which the wire fixture does not provide. The wire helper
   (tools/tests/run-wire-lib.sh, not in allow:) does not unset `WORKER`, as run-wave-test does. I could not run that test
   with `WORKER` unset (the shell refused the command), and I did not measure it on the old code, so I cannot say the
   5 failures predate this change; the cause shown is the worker switch, which this change does not touch.
5. The run-end cause wording (decision 3) and the wave-end suffix are my choice; say if the driver wants other words.

## Suggestions

- Add `unset WORKER` (and `unset FLASH_CMD`) to tools/tests/run-wire-lib.sh, as run-wave-test.sh does (outside this allow:).
- Lines in tools/run-refusals.sh and the new tests run past 120 columns (shell; the Dart rule does not apply). Wrap them if
  the driver wants the same width.

## Commit message — a draft

runner: a worker's STOP refusal parks its job; REFUSALS.md per run

Each worker run's refused calls are read by tools/refusals.dart (tools/run-refusals.sh). A STOP or an UNKNOWN
result parks that job before its apply, cap or kept arm; its siblings go on. A review's STOP is a finding and
ends the run STOPPED after its commits, naming the command. REFUSALS.md has one row per run (the preflight
says `no log`, a note only), committed with run.log. A debug leftover parks only the jobs whose allow: holds
its file; a file no job allows still stops the wave. verify-batch gains refusals and handcommit checks (SKIP
without the guard's run.log line). driver-kit section 4 states the park rule and that a driver never commits a job by hand.

## Status row

guards1 g2 done: the runner reads each worker's refusals (run-refusals.sh, REFUSALS.md; a STOP or UNKNOWN parks the job;
a review's STOP ends the run STOPPED; leftovers park their own job; verify-batch refusals and handcommit; driver-kit
section 4); open: a failed preflight writes no row, case (c) churn-outside not simulated, run-wire-test 5 of 12 FAIL with
WORKER=claude in the shell (not isolated), the preflight-UNKNOWN question.

## Delete

- none
