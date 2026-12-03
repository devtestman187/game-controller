# rec1 f3 report: the five must findings

## Summary

Five test-only fixes for the run review's must findings, one per must line in REVIEW.md. Each new assertion passes on the current tree. No lib or tool file changed, and no Dart file, so `dart analyze` has nothing to check.

Changes, with file:line:

- **Must 1** (REVIEW.md:18): `tools/tests/run-wire-test.sh:140-143`, case 13. The check now reads the first line of `$STUB_RECORD_ARGS` and requires it to name `$batch/STOP.md`, instead of grepping the subject `batch records (stub)`.
- **Must 2** (REVIEW.md:19): `tools/tests/run-wire-record-test.sh:53-56`, case 2. In addition to the old checks, origin must have no commit whose subject contains `batch records`.
- **Must 3** (REVIEW.md:20): `tools/tests/commit-record-test.sh:78-80`. The origin-refs check now has the same `[ -f "$SCRIPT" ]` gate as lines 79-81.
- **Must 4** (REVIEW.md:21): `tools/tests/commit-record-paths-test.sh:135-138`. New refusal case: `docs/code-health.md` alone (changed first, in its own repo) is refused with "at least one path under", and the run makes no commit.
- **Must 5** (REVIEW.md:22): `tools/tests/commit-record-paths-test.sh:146-147` (comment on the tracked-deleted accept case, which is named a preserved-behaviour guard) and `:153-155` (new refusal: `docs/briefs/m17/b1/never.md`, never tracked and missing, refused with "does not exist and is not a tracked file", in the same repo as the tracked-deleted case).
- **REVIEW.md**: the five must lines now read `- **must** fixed (f3) tools/...`. Nothing else in the file changed.

## Decisions

- Must 1 uses `head -n 1 "$STUB_RECORD_ARGS" | grep -qF -- "$batch/STOP.md"`. The fixture exports `STUB_RECORD_ARGS`, so the case does not need `$base`.
- Must 2 checks origin with `git -C "$origin" log --all --format=%s`, so it sees every branch on the bare origin.
- Must 5's new refusal is placed in the `deleted` repo, not a fresh repo. The contrast with the tracked-deleted accept case is the point: the same state, one path tracked and accepted, one never tracked and refused. The existing case at `commit-record-paths-test.sh:116` ("a missing path is refused") has the same message in another repo; I kept the new case for that contrast and did not remove the old one.
- Tests-first is exempt (test-only job, per the brief). The new refusal and accept cases check existing behaviour in the current `commit-record.sh`; they are not red on the current tree.

## Test runs (run in this job)

Expectations computed for the new assertions:
- Must 1: `$batch` = `docs/briefs/m17/wire`, so the first record-args line must contain `docs/briefs/m17/wire/STOP.md`.
- Must 2: origin must have no commit whose subject contains `batch records`.
- Must 4: `refuse_run` expects exit 2, one output line containing `at least one path under`, unchanged HEAD and index.
- Must 5: `refuse_run` expects exit 2, one output line containing `does not exist and is not a tracked file`, unchanged HEAD and index.

Results:
- `bash tools/tests/run-wire-test.sh`: `RESULT: ok: 12 case(s) passed` (12 of 12; case 13 PASS). Seconds: not measured (no timer on the call).
- `bash tools/tests/run-wire-record-test.sh`: `RESULT: ok: 7 case(s) passed` (7 of 7; case 2 PASS). Seconds: not measured.
- `bash tools/tests/commit-record-test.sh`: `19 of 19 cases PASS` (origin-refs case PASS). Seconds: not measured.
- `bash tools/tests/commit-record-paths-test.sh`: `38 of 38 cases PASS` (was 36; the two new cases PASS). Seconds: not measured.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart or package file in this job).

Not done: I did not run each new assertion against the old code, because the job may not change any file outside the allow list and I could not check out the old tree. The brief's claim that the new assertions fail on the old code is therefore unverified by this job.

## Self-check (review-rules part A)

1. Host setups: test scripts only; no TV, phone or host code touched. Not applicable.
2. Kept state: none added; the tests create and remove their own temp repos (trap on EXIT).
3. Combination with other states: the changes are assertions on existing run paths; no new state.
4. Stayed inside allow: yes, the four test scripts, REVIEW.md and this report.
5. Stops: none needed.
6. Look: no UI. Not applicable.

## Questions

1. The seconds for each test run were not measured; the brief asked for them. Re-run with a timer if the 120 s limit matters.
2. Symlink cases in `commit-record-paths-test.sh` were skipped on this machine (`ln -s` made no link); the run's note says so.
3. Must 5's new never-tracked refusal overlaps the existing case at `commit-record-paths-test.sh:116` (same message, another repo). Kept on purpose; the owner can drop one.
4. The "old code fails" claim for each new assertion was not run (see Test runs).

## Suggestions

- Run each changed case once against the pre-f3 test scripts' runner to prove the red state (a job that may change the runner, not this one).
- Add a timer to the test runs so the 120 s check is recorded.

## Hand-over

Five must lines fixed in four test scripts and marked in REVIEW.md. All four scripts green (12/12, 7/7, 19/19, 38/38). `tools/mine.sh` ran with nothing to check. No tool or lib file touched. Nothing is staged or committed.

## Commit message — a draft

test: tighten five rec1 run-review must checks (f3)

Run-wire case 13 now checks the removal is the first record call, not the
subject, which the stop's own commit also carries. Run-wire-record case 2
asserts records never reach origin under RUN_PUSH=1. The commit-record origin
check gets the script-present gate. The paths test gets a refusal for
docs/code-health.md alone and for a never-tracked missing file, and names the
tracked-deleted accept case as a preserved-behaviour guard. REVIEW.md marks
the five musts fixed (f3).

## Status row

rec1 f3: the five must findings are fixed as tests-only (4 scripts, 38/38 and 19/19 green); open: the old-code red run and the seconds are not measured, and the run review's should/could items are still open.

## Delete

- none
