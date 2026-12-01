# guards1 g2f report: a stop line noted after the last stop stops the next start once

## Summary

- Done: a stop line noted after the last stop was written (a wave review's STOP at a pause) now stops the next start once, naming it in STOP.md; the start after that runs normally. Copied from evidence-g2f/g2f-proto.diff.
- Changed `tools/run-refusals.sh`: `refusals_start` stops on lines no stop has named yet; `refusal_stop_text` takes a first line; new `refusal_told` marks the lines named; `refusal_suffix` and `refusals_end` mark them named when a stop is written.
- Changed `tools/tests/run-refusals-test.sh`: `stop()` stub and case 17 (three checks).
- New `tools/tests/run-wave-refusals3-test.sh`: cases 1 and 2.
- Changed `docs/driver-kit.md` line 61: one sentence after "ends the run STOPPED after everything is committed."
- Red-first (before `tools/run-refusals.sh` was changed), as the brief expects:
  - `bash tools/tests/run-wave-refusals3-test.sh 2>&1 | tail -n 30`: `FAIL a paused wave's review STOP is named by the next start (exit 1), once; the start after it ends DONE`, `PASS a job STOP already named in STOP.md does not stop the next start, which ends DONE`, `RESULT: FAILED: 1 of 2 case(s) failed`.
  - `bash tools/tests/run-refusals-test.sh 2>&1 | tail -n 30`: FAIL for `refusals_start stops on the lines no stop has named yet, and clears both files`, `a line noted after refusals_end is the only one the next start names`, `a line noted after refusal_suffix is the only one the next start names`; `RESULT: FAILED: 3 of 27 case(s) failed`.
- Green after the change: run-wave-refusals3 `RESULT: ok: 2 case(s) passed`; run-refusals `RESULT: ok: 27 case(s) passed`; run-wave-refusals2 `RESULT: ok: 3 case(s) passed`; run-wave-refusals `RESULT: ok: 4 case(s) passed`.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart file changed; the shell tests above are the checks).
- Computed values in the new cases: case 1 `refusals_start` note `owner decision: refused commands: b: rm y (noted after the last stop was written)`; wave run second start `RESULT: STOPPED: owner decision: refused commands: wave1: rm review-file (noted after the last stop was written)`, rc 1; then the next start DONE, rc 0; case 2 the first start's STOP text names `ta: rm x`, the next start DONE with rc 0.
- Line-count limits: `tools/review.sh` lines 204-217 size-check only `*/lib/*` (300 note, 400 FAIL) and `*/test/*` (500 FAIL); no check limits `tools/*.sh`, so `run-refusals.sh` and the test files have no limit.
- Not run here (the brief says so): run-wave-test and the other named tests run in the runner's combined check. `tools/check.sh` was not run by me.

## Decisions

- Kept the evidence hunks exactly (code, cases, labels, comments), including the over-120-column comment lines in `run-wave-refusals3-test.sh` (lines 114-115); shell files are not dart-formatted.
- Placed the case 17 loop as the evidence has it (`for how in refusals_end refusal_suffix`).
- The brief's `## Hand-over` and the task's three closing sections both appear; the three sections come last, `## Hand-over` sits before them.

## Hand-over

- Review of g2f against the evidence diff: no departures in code or cases; the four changed files and the new file match hunks 1-3 and the one doc sentence. Only allowed files changed (`git status --short`: `tools/run-refusals.sh`, `tools/tests/run-refusals-test.sh`, `docs/driver-kit.md`, new `tools/tests/run-wave-refusals3-test.sh`; this report is new too).
- `docs/briefs/m17/guards1/REFUSALS.md` and `docs/briefs/m17/guards1/run.log` were already modified when the job started; I did not touch them.
- Self-check (review-rules part A): 1 host setups: shell only, not a TV or phone host, so none apply; 2 kept state: `refusal-told.txt` is written by a stop, cleared by a start that finds nothing untold, covered by case 17 and wave cases 1-2; 3 combinations with pause, host away, "Get ready", dropped link, results and leave: the wave pause case 1 covers the pause; the others are not reached by this change; 4 folder and allow: only the allowed files changed; 5 stop: nothing stopped; 6 looks: none (no UI).

## Questions

1. `run-wave-refusals3-test.sh` lines 114-115 run past 120 columns (copied from the evidence). Keep as is, or wrap them?
2. The docs sentence says the next start "runs normally" after the named stop; confirm that is the wording you want in driver-kit.md.

## Commit message — a draft

guards1 g2f: close the refusal guard hole after a paused stop

A stop line noted after the last stop was written (a wave review's STOP at
a pause) was lost: the next start ran on as DONE. refusals_start now stops
the next start once on the lines no stop has named yet, and refusal_told
marks the lines a written stop names. Cases in run-refusals-test.sh (17) and
the new run-wave-refusals3-test.sh (cases 1-2) fail before and pass after.
The driver-kit line 61 says what the owner sees in STOP.md.

## Status row

guards1 g2f done: a stop line noted after the last stop stops the next start once (run-refusals.sh, tests 27/27, refusals3 2/2 new, refusals2 3/3, refusals 4/4), driver-kit documented; open: tools/check.sh and the other named tests run in the runner's combined check, not here.

## Delete

- none
