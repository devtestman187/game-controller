# citynight1 wave 4 review (f3, f4): report

## Summary

Verdict: small fixes
Counts: must 2 · should 2 · could 3
1. must: `city_night.dart:40` is still over 120 columns; item 3 of f3 asked for it wrapped, and `f3-report.md:14` says it is.
2. must: `city_night.dart:239` passes an unchecked `startPlayers` to `forNight`, which throws for 0 or 9, so a damaged save makes `CityNightSave.load` throw.
3. should: `city_night_save.dart:11` is over 120 columns, and the rewrap leaves "key with." alone on line 12.

## Findings

- **must** packages/party_host/lib/src/city/city_night.dart:40 The `Token(...)` entry is still one line over 120 columns, though f3 item 3 asked for it wrapped and `f3-report.md:14` says it is → wrap it the way dart format would, one argument per line.
- **must** packages/party_host/lib/src/city/city_night.dart:239 `forNight(players: startPlayers)` throws ArgumentError for 0 or 9 (rules.dart:135-137), so `tryFromJson` throws instead of returning null and `CityNightSave.load` (city_night_save.dart:28) does not catch it → return null unless `startPlayers` is 1 to 8 before calling `forNight`, and add a test for 0 and 9 that expects null.
- **should** packages/party_host/lib/src/city/city_night_save.dart:11 The new class-doc sentence is over 120 columns, and the rewrap leaves "key with." alone on line 12 → rewrap the paragraph to 120 columns.
- **should** packages/party_host/test/city/city_night_test.dart:371 The f3 tests were not run against the old code (`f3-report.md:37-39`; run.log has no "tests-first ok" line for f3 or f4, lines 151-152), and by reading the old code each new test fails there: the ghost spend adds a Bolts entry without throwing (371-377), a missing or string `startPlayers` is ignored (385-395), and 5 owners price at 2 so line 348 fails (397-406) → run the tests-first check on the old code and record the result.
- **could** packages/party_host/lib/src/city/city_night.dart:233 `tryFromJson` accepts any `startPlayers` from 1 to 8 without checking it against the owners, so a damaged save with `startPlayers` 8 and two owners restores at the 8-player price → return null unless `startPlayers <= owners.length` (this is f3's question 2).
- **could** packages/party_host/test/city/city_night_test.dart:349 The last assertion of the late-join test repeats the two above it, and the test sits in the 'toJson and tryFromJson' group (line 275) rather than 'late join' (line 369) → drop line 349 and move the test to the 'late join' group.
- **could** docs/code-health.md:451 The entry still says city_night.dart is 356 lines with the codec to move, but f3 has moved the codec and the file is now 299 lines → mark the entry done when Claude next edits code-health.md.

## Decisions to confirm

- f3: `startPlayers` is now required, so a save from the build before this change is refused and `load()` removes it without a message (city_night_save.dart:28-31). An unfinished City Rush night is lost on upgrade with nothing shown. Confirm: keep it, or read the start count from the owners for old saves.
- f3 and f4: the tests went into existing files (city_night_test.dart; night_settings_test.dart:132), as the briefs allow. The worker extract says new tests go in a new file. Confirm which rule holds.
- f4: night_settings_test.dart:133 builds the non-const length from a one-item list to avoid prefer_const_declarations, where the brief said "via a variable". Confirm this, or use a plain local that the lint accepts.
- f3: `_gateFromJson` was moved too (the brief did not name it), and `_allStarts` stays in city_night.dart and is passed into the codec (city_night.dart:240-244). Both are in f3's decisions; behaviour is unchanged by reading.

## Could not check

- Nothing was run. This is a read-only review, and `tools/mine.sh` formats files, so I did not run it or any dart or flutter command. The findings come from reading the diff and the current files, plus a grep for lines over 120 columns and line counts (city_night.dart 299, city_night_test.dart 443, which match f3's claims).
- f3 says `tools/mine.sh` ran 53 tests in party_host; f4 says 193 in party_host. run.log has no counts, so I cannot tell which is right.
- f4's claim that its AssertionError test failed before the assert ("Actual: returned NightSettings") is not in run.log.
- f3's "38 tests" in city_night_test.dart after the move, and both "analyze clean" claims, are not checked.
- The first wave 4 attempt stopped because city_night.dart was 383 lines (run.log:127); the rerun (run.log:147-156) passed. The rerun's tests-first result is not in the log.
- The codec split (imports, names, visibility) is checked by reading only; the analyzer was not run.

## Commit message — a draft

citynight1 wave4 review: findings on f3 and f4 (report only)

- Adds docs/briefs/m17/citynight1/wave4-review-report.md.
- Records 2 must, 2 should and 3 could findings on the f3 and f4 changes.
- No code is changed by this review.

## Status row

wave4 review done: f3 and f4 reviewed (2 must: the over-120 Token line at city_night.dart:40, and the startPlayers 0/9 throw in tryFromJson); open: Claude fixes the two musts, runs the tests-first check on the old code, and confirms the dropped-save decision.

## Delete

- none
