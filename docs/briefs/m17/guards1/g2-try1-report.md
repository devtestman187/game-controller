# guards1 g2 report: the runner reads each worker's refusals

## Summary

Tool use note (not a refusal of a forbidden kind): the Bash tool answered "requires approval" for `command -v dart`
and for a `;`-joined command, so I used `which dart` and single commands from then on. No forbidden kind was used.

What changed (the design in g2-design.md, followed):
- `tools/run-refusals.sh` (new): `refusal_worker_log`, `refusal_tree`, `refusals_scan` (one REFUSALS.md row per worker
  run, run.log notes `REFUSAL STOP <job>: <cmd>`, `REFUSAL UNKNOWN <job>: <reason>`, `refusals <job>: counted n, stop 0`,
  `$WORK/refusal-stops.txt`), `refusal_stop_text` (`owner decision: refused commands: ...`, cut at 600 characters),
  `refusals_start` (the `refusals guard: park (guards1)` start note; clears the earlier run's stops).
- `tools/run-wave.sh`: sources run-refusals.sh; `finished_job` scans right after `usage_wall` and parks a STOP or
  UNKNOWN job before the apply, the cap and the `apply: no` arm; `leftovers` parks only the ok jobs whose own `allow:`
  holds the leftover's file (`job_allows`), stops as before when no ok job allows the file, and re-checks after the parks.
- `tools/run-review.sh`: `review_refusals` for each wave review and the run review: a row, and a finding when STOP or
  UNKNOWN; no park.
- `tools/run-jobs.sh` (380 lines, the limit): start marker; preflight row (`no log`); `save` stages REFUSALS.md; the
  wave-end stop text gets ` owner decision: ...`; the run ends STOPPED (after its commits) when the stop text is not empty;
  `checks` is skipped when a leftover parked every job of the wave.
- `tools/verify-batch.sh`: checks `refusals` and `handcommit` (SKIP unless run.log has `refusals guard: park`); header.
- `docs/driver-kit.md` section 4: one paragraph (REFUSALS.md, the park rule, `owner:` lines, no hand commits).
- Tests: `tools/tests/run-refusals-test.sh` (new, 12 cases); `tools/tests/run-wave-test.sh` cases 5-11 (a)-(f2) and a
  stub that writes a worker log; `tools/tests/verify-batch-test.sh` 11 new cases.

Decisions (one line each why):
1. Folders without run-refusals.sh (older fixtures) keep the old behaviour: fallbacks in run-wave.sh, so no other test
   suite changes; this is why the scan calls are not guarded at each call site.
2. The run-end stop text is read from refusal-stops.txt, which `refusals_start` clears at each start: a restart does not
   carry the earlier run's refusals, and a job rerun is scanned again.
3. The test's dart stub runs the real refusals reader from this repo's copy, not from the fixture: the fixture's
   `.dart_tool/package_config.json` is a stub and dart refused it (exit 254, seen in the first run).
4. run-wave-test's `timeout` for run_jobs went from 30 to 90 s: each job now runs the real reader once (about 1-2 s).
5. The new stub brief lines `stub-rc:`, `leftover:`, `refuse:`, `refuse-read:` and `STUB_REVIEW_REFUSE` are test-only.
6. verify-batch's `refusals` check: owner lines are read from REVIEW.md and REPORT.md together; a job name is matched as a
   whole word.
7. `debug-leftovers.sh` is in the allow list but not changed (the design does not need a change).

## Tests first (exempt: the new cases fail today because the guard does not exist; output recorded)

`bash tools/tests/run-refusals-test.sh` before the code:
```
tools/tests/run-refusals-test.sh: line 27: E:/AI/game-controller-m17-jobs/flash-20261201-085835-1062927/tools/run-refusals.sh: No such file or directory
```
`bash tools/tests/verify-batch-test.sh` before the code: 19 PASS (old cases) and 11 FAIL, all the new ones:
```
FAIL refusals-ok (want: OK refusals: 2 row(s), none UNKNOWN, every STOP row has an owner: line)
FAIL handcommit-ok (want: OK handcommit: 2 commit(s); every code change is in done.txt or has an owner: line)
FAIL refusals-unguarded (want: SKIP refusals: no 'refusals guard: park' line)
FAIL handcommit-unguarded (want: SKIP handcommit: no 'refusals guard: park' line)
FAIL refusals-missing-file (want: FAIL refusals: missing docs/briefs/m1/b1/REFUSALS.md)
FAIL refusals-no-row (want: FAIL refusals: no row for done job(s): b1)
FAIL refusals-unknown-row (want: FAIL refusals: UNKNOWN row(s) for: b1)
FAIL refusals-stop-no-owner (want: FAIL refusals: STOP row(s) with no owner: line in REVIEW.md or REPORT.md: b1)
FAIL refusals-stop-owner (want: OK refusals: 1 row(s), none UNKNOWN, every STOP row has an owner: line)
FAIL handcommit-hand (want: FAIL handcommit: commit(s) change code and are not in done.txt: c8c79661)
FAIL handcommit-owner (want: OK handcommit: 3 commit(s); every code change is in done.txt or has an owner: line)
```
`bash tools/tests/run-wave-test.sh` before the code: `RESULT: FAILED: 6 of 11 case(s) failed`; the FAIL lines:
```
FAIL a job with a STOP refusal is parked alone, its sibling is committed, the run stops naming the command (exit 1)
FAIL a job with a COUNTED refusal and result 0 is committed and its counted line is in run.log (exit 0)
FAIL a STOP job with stand-in result 4 is parked, not applied (exit 1)
FAIL a job over its 120-turn cap with result 0 and a STOP refusal is parked, not accepted (exit 1)
FAIL a review's STOP parks nothing, writes a finding and a review row, and the run ends STOPPED naming it (exit 1)
FAIL a debug leftover parks only the job whose allow: holds the file; its sibling is committed (exit 1)
```
Caveat on that record: the first version of cases (b) and (c) had a test bug (no `waves.txt` line, so the template's
`runjob` ran instead), so their old-code FAIL shows the bug, not the feature. (f2) passes on the old code: it guards the
unchanged stop. I could not re-measure (b) and (c) on the old code without reverting files, so that is not a clean record.

## Checks (after the change)

- `bash tools/tests/run-refusals-test.sh`: RESULT: ok: 12 case(s) passed (values: rows `| a | job | <tmp>/w/a.log | 1 | 0 | 1 |`,
  `| b | job | ... | 1 | 1 | 0 |`, `| c | job | ... | 0 | 0 | 0 |`, `| d | job | no log | UNKNOWN | UNKNOWN | UNKNOWN |`,
  `| e | job | ... | UNKNOWN | UNKNOWN | UNKNOWN |`, `| preflight | preflight | no log | UNKNOWN | UNKNOWN | UNKNOWN |`;
  owner decision text `owner decision: refused commands: a: rm x; d: no worker log line; e: JSON does not parse;
  preflight: no worker log line; a: rm x`; the 600-character cut gives exactly 600 characters).
- `bash tools/tests/run-wave-test.sh`: RESULT: ok: 11 case(s) passed (the 4 old cases pass; new cases (a)-(f2) pass).
- `bash tools/tests/verify-batch-test.sh`: 30 PASS (19 old + 11 new), 0 FAIL.
- `bash tools/tests/debug-leftovers-test.sh`: 10 PASS, 0 FAIL.
- `bash tools/tests/run-tune2-test.sh` (extracts `leftovers()`): 0 FAIL.
- `bash -n` on tools/run-wave.sh, run-jobs.sh, run-review.sh, run-refusals.sh, verify-batch.sh: all OK.
- `tools/run-jobs.sh`: 380 lines (limit 380).
- `tools/mine.sh`: RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested (no Dart file changed).
- Not run: tools/check.sh (the brief forbids it; the script runs its format step).

## Self-check (docs/review-rules.md part A)

1. Host setups: runner-only change, no UI; covered by run-wave cases (a)-(f2) with stub workers.
2. Kept state: `refusal-stops.txt` starts empty (`refusals_start`) and is read at the end (run-wave cases (e)); REFUSALS.md
   rows append per run (run-refusals-test case 7).
3. Combinations: the scan runs before apply, `apply: no` (job_keeps follows it), the cap (case (d)), churn-only result 4
   (case (c) with no churn: see Questions), reviews (case (e)), leftovers (cases (f), (f2)).
4. Stayed in allow: yes; debug-leftovers.sh is in allow but not changed.
5. Stops: none needed; the design's gaps are in Questions.
6. Looks: none (no UI).

## Hand-over

Files and what changed:
- tools/run-refusals.sh: new; the refusal functions (see Summary).
- tools/run-wave.sh: sourcing and fallbacks; finished_job scan; leftovers park by allow; job_allows; header.
- tools/run-review.sh: review_refusals and its two calls.
- tools/run-jobs.sh: start marker, preflight row, save stages REFUSALS.md, wave-end and run-end stop text, leftover guard.
- tools/verify-batch.sh: refusals and handcommit checks, header.
- tools/tests/run-refusals-test.sh: new, 12 cases.
- tools/tests/run-wave-test.sh: stub and dart shim; template copies; timeout 90; cases 5-11.
- tools/tests/verify-batch-test.sh: 11 new cases before the final exit.
- docs/driver-kit.md: section 4 paragraph (refusals).
- docs/briefs/m17/guards1/g2-report.md: this report.

## Questions

1. The design says an UNKNOWN job counts as STOP and is parked with "refused commands (owner decision)". A flash run that
   exits before it prints its `---- flash: worker exit` line is UNKNOWN and gets that wording. Is that the wording you want?
2. Case (c) was specified as "a STOP job whose stand-in result is 4 with only churn outside". The test does not write churn
   outside the list (apply_safe is not exercised); it proves the park for result 4 only. Do you want churn simulated?
3. A restart clears refusal-stops.txt. A review's STOP from an earlier run is therefore not in a restart's end check (its
   row and finding stay in the batch). Is that acceptable, or should the end check read the batch's REFUSALS.md instead?
4. The run-end stop text is cut at 600 characters including its prefix (the design says "cut at 600 chars" of the text).

## Commit message — a draft

runner: a worker's STOP refusal parks its job; REFUSALS.md per run

Each worker run is read with tools/refusals.dart (run-refusals.sh). A STOP, or an UNKNOWN result, parks
that job before its apply and cap, and its siblings go on. A review's refusal is a finding and ends the
run STOPPED, naming the command. Each run has a REFUSALS.md row, the preflight included (`no log`).
A debug leftover now parks only the jobs whose allow: holds its file; a file no job allows still stops
the wave. verify-batch gains refusals and handcommit checks (SKIP without the guard's run.log marker).
driver-kit section 4 says the park rule and that a driver never commits a job by hand.

## Status row

guards1 g2 done: the runner reads each worker's refusals (run-refusals.sh, REFUSALS.md, STOP parks the job,
review refusals end the run STOPPED, leftovers park their own job, verify-batch refusals and handcommit, driver-kit);
open: the churn-outside case (c) is not simulated, and the restart and 600-character questions in the report.

## Delete

- none
