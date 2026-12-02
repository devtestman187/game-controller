# tools6 k4 — report

STATUS: done. Fail closed where the repo tracks run-refusals.sh but the runner's folder lacks it.

## Summary

- `tools/run-wave.sh` (wave_wait, the 5 lines from the brief, copied as they are) stops the run with `refusals guard: MISSING run-refusals.sh` in the cause and in run.log when `HEAD:tools/run-refusals.sh` exists and `$dir/run-refusals.sh` does not. Fixtures that never had the file are unchanged.
- The comment at line 19 now says what a missing file does. It is two lines, not one, so the file grew by 6 lines (234 → 240), not 5. Still under the 250 gate.
- New `tools/tests/run-wave-refusals4-test.sh`: case 1 (tracked, missing next to the runner) and case 2 (never tracked, DONE).

## Files changed

- `tools/run-wave.sh`: comment at :19 rewritten (2 lines); guard block of 5 lines at the top of `wave_wait`.
- `tools/tests/run-wave-refusals4-test.sh`: NEW, 2 cases.
- `docs/briefs/m17/tools6/k4-report.md`: this report (NEW).

No .dart file changed.

## Tests (tests first)

- Before the runner edit, `bash tools/tests/run-wave-refusals4-test.sh 2>&1 | tail -n 30`:
  - `FAIL a tracked run-refusals.sh missing next to the runner stops the run, naming the guard (exit 1)`. The old code ran the job and ended `RESULT: DONE: 1 jobs, 0 min`.
  - `PASS a repo that never tracked run-refusals.sh runs as before: DONE, no guard line`.
  - `RESULT: FAILED: 1 of 2 case(s) failed`.
- After the runner edit, the same command: `PASS` for both cases, `RESULT: ok: 2 case(s) passed`.
- `bash tools/tests/run-wave-refusals3-test.sh 2>&1 | tail -n 30`: `PASS` for both cases, `RESULT: ok: 2 case(s) passed`.
- `wc -l tools/run-wave.sh`: 240 lines.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. No Dart file changed, so it checked nothing here; the shell files were not format- or analyze-checked.
- Full tools suite: not run by me (the brief forbids `tools/check.sh`). Main's earlier run of the same change was `RESULT: ok: 58 script(s) passed (508s)` (from the brief).

## Self-check (review-rules part A)

1. Host setups: the change is in `wave_wait` of the runner, which every host (TV, PC, phone) goes through; no UI. Covered by the refusals3 and refusals4 runs (runner-level, no host).
2. Kept state: none added. The guard reads only `$dir` and HEAD; nothing is written before the stop. Case 1 shows `! done_has ka`.
3. Combination with pause, away, Get ready, dropped link, results, leaving: not applicable (shell runner only). The guard runs at each `wave_wait`, after the jobs start, the same place as the STOP-file check.
4. Folder: `tools/` and `docs/briefs/m17/tools6/` only.
5. Nothing stopped.
6. Looks: no UI.

## Departures from the brief

- The comment at :19 is 2 lines (the brief said to update it, not how long). Net +6 lines in run-wave.sh, not +5.
- The new comment lines (the brief's own text) and the test's header lines are wider than 120 columns. The 120-column rule is for Dart; these are shell files, and `dart format` does not touch them.
- Case 1 deletes `tools/run-refusals.sh` from the fixture's working tree with `rm -f`, after committing it (the fixture's own folder under `$tmp`). The brief did not say how to make "tracked but missing"; this is the only way without a git write on the real repo.
- Case 2 uses `git rm` inside the fixture repo, not the real one.

## Questions

1. Should the 2-line comment at :19 be cut to one line so the file grows by exactly 5 as the brief says? (I kept it because the old sentence was still needed.)
2. The fixture needs `rm -f` for case 1; is there a preferred helper in run-wave-lib.sh for "tracked but absent" that I should use instead?

## Commit message — a draft

runner: a missing run-refusals.sh stops the run where tracked

wave_wait stopped nothing when tools/run-refusals.sh was tracked in HEAD but missing next to the runner, so the refusals guard was silently skipped (fail open). Now the run stops with "refusals guard: MISSING run-refusals.sh" in the cause and in run.log. A repo that never tracked the file is unchanged. New test run-wave-refusals4-test.sh: case 1 failed on the old code (DONE), both cases pass now; refusals3 still passes.

## Status row

tools6 k4 done: the guard fails closed when HEAD tracks run-refusals.sh and the runner's folder lacks it (refusals4 test: red then green, refusals3 green). Open: the full tools suite was not run here (main ran it: 58 scripts ok).

## Delete

- none
