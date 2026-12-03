# kit1 f1 report: the play-test count includes systestWidgets(

## Summary

Changed the play-test count of the check.sh summary so it counts `systestWidgets(`, `testWidgets(` and `test(` calls
in `packages/party_host/test/systest/*_test.dart`. The old pattern (`test(` and `testWidgets(` only) printed 2 for a
folder that holds 30 calls.

- Tests first: `tools/tests/check-summary-test.sh` now expects the literal count 30 for the real folder, the new
  summary text, and a 3-call fixture in case (b). Red run first, then the check.sh change.
- The real folder's count with the new pattern: 30 (per file: gate 2, city_night_frame 2, next_start_vote 2,
  night_end_restart 3, night_vote_phones 4, night_grace_save 3, phone_host_night 1, remote_stop_pick 4,
  stop_drop_rejoin 4, tv_host_night 1, stop_lock_hold_wire 4; the grep of the folder found 30 occurrences in 11 files).
  That is 28 `systestWidgets(` plus 2 `testWidgets(`, matching the brief's owner note.
- No other check.sh behaviour changed: the Logs text and the CHECK_SYSTEST_DIR hook are unchanged.
- `docs/driver-kit.md`: the summary bullet names the same three calls and the plan1 "3 versus 30" clause is removed.

## Changed files

- `tools/check.sh`: header comment (line 25), the `systest_count` comment and grep pattern
  (now `^[[:space:]]*(systestWidgets|testWidgets|test)\(`), and the `plays` summary text.
- `tools/tests/check-summary-test.sh`: header comment; the `systest_count` helper removed and replaced by the literal
  `real=30` (so the test does not use the same grep as check.sh); `count_tail` text; case (b) renamed to the
  three-call fixture (adds a `systestWidgets(` line) and expects 3.
- `docs/driver-kit.md`: line 62, the check.sh summary bullet (method names, and the plan1 clause removed). No other line changed.

## Checks

Red run (`bash tools/tests/check-summary-test.sh`, before the check.sh change). Quoted FAIL lines:

```
FAIL (a) passing run: the last line ends with the count of packages/party_host/test/systest
    | ... Play tests (systest, static count of test( and testWidgets( calls in packages/party_host/test/systest): 2.
FAIL (b) a folder with three test calls: the count is 3
    | ... Play tests (systest, static count of test( and testWidgets( calls in packages/party_host/test/systest): 2.
FAIL (b) a missing folder: count not available
    | ... Play tests (systest, static count of test( and testWidgets( calls in packages/party_host/test/systest): count not available.
FAIL (c) failing run: the last line ends with the same count
    | ... Play tests (systest, static count of test( and testWidgets( calls in packages/party_host/test/systest): 2.
FAIL (e) the FAIL line names protocol.log; the summary says newest thumbparty-check-* folder
    | ... Play tests (systest, static count of test( and testWidgets( calls in packages/party_host/test/systest): 2.
6 cases, 5 failed
```

The "(b) a missing folder" FAIL is only the old summary text: its count was already "count not available", so the
text difference is the whole failure. PASS (d) was green on the old code, as expected for a no-leak rule.

Green runs, after the change:

- `bash tools/tests/check-summary-test.sh`: all 6 cases PASS, `6 cases, 0 failed`
  (a: 30; b three-call folder: 3; b missing folder: count not available; c failing run: 30; d: clean; e: names protocol.log).
- `bash tools/tests/check-failfast-test.sh`: `RESULT: ok: 9 case(s) passed`.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart file changed).
- `dart analyze`: not run; no Dart file changed, so nothing to check.
- `tools/check.sh` was not run by me (the brief says the script runs its format after the job).

Real folder count (`packages/party_host/test/systest`) with the new pattern: 30.

Self-check (review-rules part A):
1. Host setups: not applicable (a shell summary line only; no host UI). Covered by the check-summary cases (a)–(e).
2. Kept state: none; the count is computed fresh on each run. A missing folder prints `count not available` (case b).
3. Combinations: the failing run (case c) prints the same count as the passing run.
4. Stayed inside `allow:`: yes, four files only (`tools/check.sh`, `tools/tests/check-summary-test.sh`, `docs/driver-kit.md`,
   and this report).
5. Stop rather than overstep: nothing needed.
6. Looks: not applicable (no UI).

## Decisions

- The test's `real` is a literal 30, not a count: this follows the brief ("not a count made with the same grep as check.sh").
  Its comment says so.
- The `systest_count` helper was deleted from the test (it was only used for `real`).
- The fixture folder in case (b) was renamed `systest-three` to match its content.

## Questions

1. Case (a) now hard-codes 30. Adding or removing a systest call will fail this test until the literal changes. Is that
   the intended maintenance cost, or should the test read a count from a fixed fixture instead?
2. The check.sh header comment (line 25) is about 119 columns after the change. Within the limit, but close.

## Suggestions

- Consider a note in `docs/driver-kit.md` or the test header that the literal 30 must move with the folder.

## Commit message — a draft

Count systestWidgets( calls in the play-test summary

check.sh counted only test( and testWidgets( calls, so the summary printed 2 for a systest folder that
holds 30 calls (28 systestWidgets( and 2 testWidgets(). The grep now matches all three, and the summary
text, the header comment and driver-kit.md name the same three calls. check-summary-test.sh expects the
literal 30 for the real folder (a hand count, not the same grep) and a 3-call fixture in case (b).
Red run first: 5 of 6 cases failed on the old code.

## Status row

kit1 f1 done: the play-test count and summary text name systestWidgets(, testWidgets( and test( (30 on the real folder), with the summary test and driver-kit.md updated. Open: none for f1; the literal 30 in check-summary-test.sh must move with the folder.

## Delete

- none
