# rec1 f5 report: case 2 asserts origin's tip is the job commit

## Summary

- `tools/tests/run-wire-record-test.sh` case 2 no longer greps origin for a `batch records` commit. Its last assertion now checks that origin's tip (`origin_sha`) equals the newest `job: ` commit in the working repo. The new assertion is at `tools/tests/run-wire-record-test.sh:55`.
- The comment above it is now at line 53, not 52 as the brief says. Line 52 is the `run_jobs --no-review` call, so I changed the comment at 53 (and wrapped it onto a second line to keep 120 columns).
- `docs/briefs/m17/rec1/REVIEW.md:19`: `fixed (f3)` is now `fixed (f5)`. Nothing else in REVIEW.md changed.
- Case 1 and case 3 are unchanged.
- `bash tools/tests/run-wire-record-test.sh`: `RESULT: ok: 7 case(s) passed`, all 7 PASS. I did not time the run, so there is no seconds figure.
- The old-runner FAIL (the brief's 07bee01e check, 41 s) was not run here, as the brief says; the driver runs it.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. No Dart files changed, so dart analyze had nothing to check.

## Decisions

- Kept the existing `grep -q -- --push` and `origin_sha != before` clauses on line 54 and replaced only the old `batch records` clause on line 55, as the brief's `do:` item 1 asks.
- Used `git -C "$repo" log -1 --format=%H --grep='^job: '` for the expected job commit, exactly as the brief gives it. This matches the stub commit subject `job: <name>` from run-wire-lib.sh:133.

## Self-check (review-rules part A)

1. Host setups: not applicable. This is a test-script-only change.
2. Kept state: not applicable.
3. Combinations with other states: not applicable.
4. Stayed inside the job's allow list: the only files changed are `tools/tests/run-wire-record-test.sh`, `docs/briefs/m17/rec1/REVIEW.md` and this report.
5. Nothing overstepped; no file outside allow: was touched.
6. Looks: not applicable (no UI).

## Blocked

- Nothing blocked. Tests-first is exempt (test-only change, as the brief's header says).
- No commands were refused.

## Files changed

- `tools/tests/run-wire-record-test.sh`: comment at line 53 reworded; assertion at line 55 replaced so origin's tip must equal the job commit, not merely lack a `batch records` commit.
- `docs/briefs/m17/rec1/REVIEW.md`: line 19 mark changed from `fixed (f3)` to `fixed (f5)`.
- `docs/briefs/m17/rec1/f5-report.md`: this report (new file).

## Questions

1. The brief says the comment is at `:52`; it is at `:53`. I changed 53. Confirm that is what you meant.
2. The brief's timing (41 s old runner, 35 s current) is not measured here. Did the driver confirm the old-runner FAIL with the new line 55?

## Commit message — a draft

Test: case 2 asserts origin's tip is the job commit

Records are never pushed, so origin's tip must be exactly the job
commit. The old check only looked for a "batch records" subject, which
the old runner's pushed records commit satisfied. The assertion now
compares origin's tip with the newest "job: " commit in the working
repo. REVIEW.md:19 is re-marked fixed (f5).

## Status row

rec1 f5 done: run-wire-record-test.sh case 2 asserts origin's tip is the job commit (7/7 PASS); REVIEW.md:19 re-marked fixed (f5). Open: old-runner FAIL check (41 s) left to the driver; run time not measured.

## Delete

- none
