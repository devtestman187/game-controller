# m17 rec1 c3: record commits through tools/commit-record.sh, push only with RUN_PUSH=1

## Summary

- The runner now makes no record commit of its own. `save()` (tools/run-jobs.sh:170) keeps the paths that `git status --porcelain --ignored` reports as changed, adds `$B/REFUSALS.md` as before, and makes one `tools/commit-record.sh <paths>` call. A non-zero exit, a missing script or a script that is not executable sets `RECORD_REFUSED=1` and calls `stop "record commit refused (see run-commit.log): tools/commit-record.sh"`. A refused `save()` returns at once, so `stop()` → `save_stop()` → `save()` cannot loop.
- `save_extras()` (tools/run-jobs.sh:181) replaces the old `save` only at the extras call (tools/run-jobs.sh:350). Every path must match `SAFE_OUTSIDE`, else the run stops naming the path. It commits with `git commit -- <paths>`.
- `pushing()` (tools/run-jobs.sh:189) is the one push switch: `RUN_PUSH` set and `NO_PUSH` unset. It gates `save_extras`' push and the `--push` on the job commit (tools/run-jobs.sh:343). Records are never pushed (tools/commit-record.sh has no push).
- Wire tests: 7 new cases in a new file, `tools/tests/run-wire-record-test.sh`. The 12 existing cases in `run-wire-test.sh` still pass. The red run: 5 of the 7 new cases FAIL on the unchanged runner.
- `tools/run-jobs.sh` is 376 lines (was 380): the new code is offset by trimming the header comment (about 20 lines; the `-h` range is now `2,68p`, the Exit code line).
- Decisions: the new cases go in their own file, not in `run-wire-test.sh`; the brief's 100 s rule was ambiguous, and both files run under 100 s anyway (58 s and 42 s). `run_jobs`/`start_jobs` no longer hard-code `NO_PUSH=1`; the fixture exports it and clears `RUN_PUSH`, so a case sets the switches it tests. The commit-job stub logs its arguments and pushes on `--push`; a commit-record stub is added.

## Self-check (docs/review-rules.md part A)

1. Host setups: not applicable. This is the shell runner, with no TV, phone or peer-build paths.
2. Kept state: `RECORD_REFUSED` is unset at each run start and lives only in the runner process. Test "a refused record commit stops the run…" shows one call and the stop, then exit.
3. Combinations: a refused record during a stop is covered by the same test (no second call). `NO_PUSH` + `RUN_PUSH` is covered by "NO_PUSH=1 wins over RUN_PUSH=1".
4. Folder and allow: only the files in `allow:` changed (see Files).
5. Stop rather than overstep: see Questions 1 and 2.
6. Look: not applicable (no UI).

## Files changed

- `tools/run-jobs.sh`: `save()` rewritten as the record path (lines 170-180); `save_extras()` (181-188) and `pushing()` (189) added; the job commit's `--push` (343) and the extras call (350) changed; header comments trimmed and updated (lines 5-68; `-h` range 2,68p).
- `tools/selftest.sh`: also unsets `RUN_PUSH` (line 31).
- `tools/tests/run-wire-lib.sh`: the commit-job stub logs its args and pushes on `--push`; a commit-record stub (`STUB_RECORD_FAIL` makes it refuse); the fixture sets `NO_PUSH=1 RUN_PUSH=""` and the stub log paths; `run_jobs` and `start_jobs` no longer hard-code `NO_PUSH=1`.
- `tools/tests/run-wire-test.sh`: case 13 greps the stub's message `batch records (stub)` instead of `removal of the last stop`. The runner's removal commit is now made by commit-record, whose message is fixed.
- `tools/tests/run-wire-record-test.sh` (new): 7 cases, listed below.
- `docs/briefs/m17/rec1/c3-report.md` (new): this report.

## Checks run

Red run (new file against the unchanged runner, before the runner edit):

```
FAIL the default run commits the job without --push and leaves origin unchanged (exit 0)
FAIL the real commit-record.sh makes the record commits, subject m17 wire: batch records (exit 0)
FAIL a refused record commit stops the run with the stop text, one call, job commit kept (exit 1)
FAIL save_extras refuses a path outside SAFE_OUTSIDE and names it (no commit)
FAIL save_extras commits an always-fine file with its message (exit 0)
RESULT: FAILED: 5 of 7 case(s) failed
```

Two cases pass on the old code by design: "RUN_PUSH=1 passes --push…" and "NO_PUSH=1 wins…".

Green runs, new code:
- `bash tools/tests/run-wire-record-test.sh`: 7 of 7 PASS, RESULT: ok: 7 case(s) passed, 42 s (a timed run; the earlier run was not timed).
- `bash tools/tests/run-wire-test.sh`: 12 of 12 PASS, RESULT: ok: 12 case(s) passed, 58 s.
- `tools/mine.sh`: RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested (no Dart changed).
- `wc -l tools/run-jobs.sh`: 376.
- save() is at tools/run-jobs.sh:170; the job commit call is at tools/run-jobs.sh:343.

Computed values in the expectations: the default run's origin sha is unchanged (`origin_sha` before and after). The refusing case's `calls` is 1 (`grep -c '' record-args`), the one call from the first wave's record save. The `save_extras` refusal leaves `rev-list --count HEAD` at 1; the always-fine commit makes it 2.

Not run: `run-wire2-test.sh`, `selftest.sh` and the other test files; the brief names only the wire test.

## Hand-over

Nothing is half-done. The open items are the two questions below.

## Questions

1. `tools/commit-record.sh` is mode `100644` in git's index (`git ls-files -s` shows `100644`; `commit-job.sh` is `100755`). The runner's `[ -x tools/commit-record.sh ]` guard therefore refuses every real record commit: the first real run would stop with "record commit refused". The real-script wire case copies the file and runs `chmod +x` itself, which hides this. The fix is `git update-index --chmod=+x tools/commit-record.sh`, a git write I was not allowed to run, and the script is outside this job's allow list.
2. Records are never pushed now: `commit-record.sh` does not push, and `save()` does not push. Only job commits and extras push, and only with `RUN_PUSH=1`. Was the old record push meant to continue under `RUN_PUSH=1`?
3. `commit-record.sh` accepts only `docs/briefs/m17/<batch>/` paths, so any batch outside `m17` stops at its first record commit. Are there such batches still in use?
4. Test 13's expectation changed to the stub's message. The message is now fixed by commit-record, so the removal's subject can no longer be checked.

## Commit message — a draft

runner: records only via commit-record.sh; push only with RUN_PUSH=1

- save() makes one tools/commit-record.sh call per record set; a refusal stops the run (RECORD_REFUSED), no retry.
- save_extras() commits the always-fine extras, refusing any path outside SAFE_OUTSIDE.
- Push only with RUN_PUSH=1 and NO_PUSH unset (pushing()); NO_PUSH=1 wins.
- Wire cases in run-wire-record-test.sh (7, red first: 5 failed on the old runner).
- run-jobs.sh 380 -> 376 lines; header comments trimmed; selftest unsets RUN_PUSH.

## Status row

rec1 c3 done: runner records via commit-record.sh (refusal stops), RUN_PUSH=1 pushes, save_extras, 7+12 wire cases green. Open: commit-record.sh is 100644 in the index (needs chmod +x), and whether records should push under RUN_PUSH=1.

## Delete

- none
