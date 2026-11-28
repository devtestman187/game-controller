## Summary

small fixes

Counts: must 0, should 3, could 4.

1. packages/party_host/lib/src/city/city_night_save.dart:11 says the save "is cleared when the night ends"; nothing clears it at the end (only `load()` on a finished night, or `clear()`).
2. docs/briefs/m17/citynight1/f1-report.md:27 says the three new f1 tests were not run against the old code; by reading the old code they would fail, but that is unproven.
3. packages/party_host/test/city/city_night_test.dart:70 puts the new f1 tests in the existing file; the guideline says new tests go in a new file, and the brief's allow list forced the choice. Claude to decide.

Checks run (read-only): `dart format --output=none` on the 5 changed files: 0 changed. `dart analyze` on the same 5 files: No issues found. Tests not run (read-only job).

## Findings

- **should** packages/party_host/lib/src/city/city_night_save.dart:11 The class doc says the save "is cleared when the night ends", but nothing clears it at the end; only `load()` removes a finished night and `clear()` removes on request → reword to "a finished night's save is cleared when it is loaded, or by clear()".
- **should** docs/briefs/m17/citynight1/f1-report.md:27 The report says the new f1 tests were not run against the old code ("not measured"), so there is no evidence the test-first rule was met → run the three new tests on the base commit (eac0c85d) before accepting; by reading `applyRound` and `_boardOf` at base they should fail (left-out placing: gamesPlayed 1, not 0; team winners: no throw; lane road: laneOf null, not the corner).
- **should** packages/party_host/test/city/city_night_test.dart:70 The three new f1 tests sit in the existing file, against the guideline "new tests in a NEW file" → accept the brief's allow-list reason, or move them to a new file in a later job; Claude to choose.
- **could** docs/briefs/m17/citynight1/f2-report.md:1 The report has no `## Summary` block (run-findings.md logs this) → add one in the next report.
- **could** packages/party_host/test/city/city_night_restore_test.dart:16 The group title says the night is rejected, but two of its five tests expect a restore (the positive control and the last-tile boundary) → rename the group to say it covers restore and reject.
- **could** packages/party_host/test/city/city_night_restore_test.dart:9 The doc says `_tokensIn` returns "the token maps", but it returns the token list → change to "the token list of [json]".
- **could** packages/party_host/lib/src/city/city_night.dart:300 The restore readers (lines 300-367) are a second responsibility in a 367-line file, above the ~300 target (under the 380 limit) → move them to a `city_night_restore.dart` in a later job.

## Decisions to confirm

- f1: new tests placed in the existing `city_night_test.dart`, not a new file (brief allow list vs. guideline; f1-report.md:32 says so).
- f1: lane roads now carry `laneOf`; no code in `city_night.dart` reads it, and board order is unchanged (corners, then lanes, as `_allStarts`), so token slots are unchanged.
- f1: the `ArgumentError` check runs after the full-night `StateError` check, so a full night still reports `StateError` (as the report says).
- f2: `CityNightSave.load` defaults to `StubChampionDecider`; no lib caller exists yet, so a future caller that omits `decider` silently gets the stub champion rule. The brief asked for this default; confirm before wiring.
- f2: two tests beyond the three the brief listed (a positive control and a last-tile boundary test); harmless, but not asked for.

## Could not check

- The mutation check for f2's reject tests (remove each check, see the test fail) was not run; this job is read-only. By reading: removing the duplicate-road check (city_night.dart:315) gives a non-null restore; removing the off-board road check (:345) and the past-end check (:346) lets `Board.placeGate` throw `ArgumentError` (board_test.dart:193, :211), so those tests fail by exception, not by a null result.
- The f1 tests against the old code were not run (see the second finding above).
- Test counts in both reports (43 and 11) were not re-run.
- `CityNightSave` has no lib caller yet, so the save doc's claims about callers cannot be checked beyond the save file.
- `roadLength` for two players: `forPlayers` copies it (rules.dart:147), so it is 6 as the standard rules (rules.dart:69). The restore test computes it, so the test does not depend on it.

## Commit message — a draft

review: wave3 f1 f2 findings

Report only: the wave3 review of f1 (CityNight fixes) and f2 (CityNightSave
decider and restore-reject tests). Findings: two should on the save doc and
on unproven f1 test-first evidence, one should on test file placement. No code
changed in this job.

## Status row

citynight1 wave3 review: done (small fixes) — 0 must, 3 should, 4 could; open: the 3 should items (save doc wording, f1 tests against the old code, f1 tests in the existing file).

## Delete

- none
