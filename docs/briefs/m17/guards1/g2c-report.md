# g2c report: run-wave-test.sh fixture and stubs move to run-wave-lib.sh

## Summary

- `tools/tests/run-wave-lib.sh` (new): the counters, `pass`/`fail`/`report`, `wave_init` (flutter, dart, sleep and
  the flash stub, FLASH_CMD), `stubs`, `build_template`, `fixture`, `run_jobs`, `logged`, `last_line`, `done_has`,
  `usage_row`. Sourced, never run; it calls no `exit` (it returns 2 where the old code exited).
- `tools/tests/run-wave-test.sh`: the header, `set -u`, the unsets, `cd`, `loc`, `tmp` and the trap stay; it sources
  the lib, calls `wave_init`, then `build_template || exit 2`. The 4 case blocks are unchanged.
- run-wave-test: the same 4 PASS lines before and after the refactor.
- The diff against 039fc63d has one hunk, `@@ -27,117 +27,9 @@`, which ends at old line 140 (`build_template`). Nothing after `# 1.` changed.
- run-wire-test: 5 of 12 FAIL. The wave files are not used by it, but I did not run it on the original commit, so I cannot say it failed before this job.

## Computed test values

Before (baseline, `bash tools/tests/run-wave-test.sh 2>&1 | tail -n 20`):

```
PASS one wave's job past its limit is parked while its two siblings are committed, then the run stops naming it (15s)
PASS a restart runs the parked job only and skips the two committed ones (exit 0)
PASS a job over its 120-turn cap with result 0 and a report is accepted with the WARN and committed (exit 0)
PASS a job over its 120-turn cap with result 5 is parked, not accepted (exit 1)
RESULT: ok: 4 case(s) passed
```

After: the same four PASS lines; the first case reports (16s), the elapsed time it prints. Last line
`RESULT: ok: 4 case(s) passed`.

Must-pass scripts, each run once, last lines:

- run-wave-test: `RESULT: ok: 4 case(s) passed`
- run-affected-test: `RESULT: ok: 8 case(s) passed`
- run-jobs-split-test: `RESULT: ok: 13 case(s) passed`
- run-stops-test: `RESULT: ok: 28 case(s) passed`
- run-wire-test: `RESULT: FAILED: 5 of 12 case(s) failed`. The only FAIL line in the last 20 lines is
  `FAIL result 4 with only churn outside and an empty patch copies the job's own paths (exit 0)`. The other four FAIL
  names were above the tail and not printed.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. It found no Dart
  files, so it checked nothing in these shell files; `run-wave-test` ran them directly.

## Stub and fixture changes (try 3 form, g2-try3.diff:108-192)

1. dart stub: was a copy of the flutter stub (exit 0). Now `*tools/refusals.dart` is forwarded to the real dart
   (`real_dart`) on the repo's copy; every other call exits 0.
2. flash stub: the `stub-rc:`, `leftover:`, `churn-outside:` and `refuse:` brief lines are read; `STUB_REVIEW_REFUSE`
   applies to `*-review` briefs; it writes a worker log to `$base/wlogs/<name>.log` and echoes
   `---- flash: worker exit ...`. A brief's `stub-rc:` wins over `STUB_RC`, and `STUB_RC` is still the default.
3. `fixture`: `STUB_REVIEW_REFUSE=""` is set and exported.
4. `run_jobs`: `timeout -k 5 30` becomes `timeout -k 5 90`.
5. `build_template`: copies `tools/debug-leftovers.sh`, `tools/refusals*.dart` and
   `docs/briefs/templates/run-review.md`; copies `tools/run-refusals.sh` only when it exists.

Effect on the 4 old cases: none of their briefs has a `stub-rc:`, `leftover:`, `churn-outside:` or `refuse:` line, so
the stub's result is still `STUB_RC` or 0 as before. The 90 s ceiling is longer, not shorter, and only matters if a
case runs past 30 s. The dart stub only differs for a call that names `tools/refusals.dart`, and no old case passes
one visibly. All 4 old cases pass.

## Departures from the brief

- `tools/run-refusals.sh` exists in this tree (Glob found it), though the brief says g2a adds it. The conditional copy
  therefore copies it now. The copy is skipped if the file is absent.
- The lib returns 2 where the old script exited 2 (`build_template` and `fixture`), because the brief says the lib
  calls no exit. The test keeps `build_template || exit 2`. `fixture` now returns 2 without stopping the script, so a
  failed copy would appear as a FAIL for that case; the case bodies are unchanged and I did not add a check to them.
- `pass`, `fail` and `report` moved into the lib with the counters, as the brief lists.
- The header comment of run-wave-test.sh still describes the stubs; it is unchanged, as the brief asks.

## Refused and altered commands

- `diff <(git show ...) <(sed ...)`: refused by the tool ("a command used as a file ... can't be checked"). It was a plain
  read, so I replaced it with `git diff 039fc63d -- tools/tests/run-wave-test.sh`, which gave the one-hunk result above.
- I ran `bash tools/tests/run-wave-test.sh 2>&1 | grep -v "^warning" | tail -n 20` (filtering git CRLF warnings), which
  is not the exact `| tail -n 20` form the brief names.
- No write, delete, move, git write, redirect or outside-path command was refused.

## Self-check (review-rules part A)

1. Host setups: not applicable (test refactor only). Test: run-wave-test case 1.
2. Kept state: not applicable. Test: none.
3. Combination with the pause menu, away, get-ready, dropped link, results, leaving: not applicable.
4. Folder and allow: only `tools/tests/run-wave-test.sh`, the new `tools/tests/run-wave-lib.sh` and this report.
5. Stops: none needed.
6. Looks: not applicable.

## Review verdict (g2c)

PASS with the departures above. The lib and the test match the try 3 hunks in form, the 4 case bodies are byte-identical
to 039fc63d, and no old case sees a stub change that alters its result.

## Hand-over

Code is done. Open: run-wire-test (5 of 12 failing), which I did not run on the original commit, and the two
questions below.

## Questions

1. Should the lib keep `return 2` (as written) or may it call `exit 2` in `fixture`, which the old code did?
2. `tools/run-refusals.sh` exists in this tree but the brief says it does not. Is the conditional copy the intended
   behaviour here?
3. Is run-wire-test's 5 failing cases a known state for this tree? I need the original commit run to say.

## Commit message — a draft

tests: move the wave test fixture and stubs to run-wave-lib.sh

run-wave-test.sh keeps its four cases and sources a new run-wave-lib.sh for the
counters, the stub tools, the template repo and the helpers, as run-wire-test does.
The stub flash worker reads stub-rc:, leftover:, churn-outside: and refuse: brief
lines; the dart stub forwards tools/refusals.dart; run_jobs gets a 90 s ceiling.
The four case bodies are unchanged; their PASS lines are the same before and after.

## Status row

g2c done: run-wave-lib.sh holds the wave fixture, stubs and helpers; run-wave-test.sh sources it with its 4 cases
passing as before. Open: run-wire-test 5 of 12 failing (not yet run on the original commit); the run-refusals.sh copy
premise.

## Delete

- none
