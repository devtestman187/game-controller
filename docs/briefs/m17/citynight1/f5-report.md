# citynight1 f5 report

## Summary

- `CityNight.tryFromJson` now returns null when `startPlayers` is below 1 or above `owners.length`, checked before `forNight` is called. A damaged save no longer throws (`forPlayers` throws `ArgumentError` below 1 or above 8) and can no longer price below its owners.
- The 8-player bound is not a separate check: the existing owners check (`owners.length > corners.length * 2`) already caps owners at 8, and `startPlayers <= owners.length` therefore caps it too.
- `CityNightSave` class doc rewrapped to 120 columns; the 127-column line is gone and no line ends in a lone word.
- Tests added in the `toJson and tryFromJson` group of `city_night_test.dart` (written first, in the file the brief names; the COMMON rule for new test files was not followed because the brief names this file explicitly).
- `mine.sh`: 57 tests in packages/party_host passed; 3 files formatted; 1 package analyzed, no findings reported.

## Changes

- `packages/party_host/lib/src/city/city_night.dart`: new guard `if (startPlayers < 1 || startPlayers > owners.length) return null;` after the duplicate-owner check and before `forNight`; the doc comment lists the new case.
- `packages/party_host/lib/src/city/city_night_save.dart`: class doc paragraph rewrapped (wording unchanged).
- `packages/party_host/test/city/city_night_test.dart`: four tests added at the end of the `toJson and tryFromJson` group:
  - startPlayers 0 gives null (computed: the guard returns null before `forNight` would throw `ArgumentError`).
  - startPlayers 9 with 2 owners gives null.
  - startPlayers 8 with 2 owners gives null (8 > 2 owners).
  - late-join night: start 4 players, `lateJoin('p5')` gives 5 owners and startPlayers 4; restore is not null and `tokenOf('p5')` is not null.

## Test values

- Start with 2 players serialised, then `startPlayers` set to 0, 9, 8: all three now return null.
- Late-join: `_players(4)` plus `lateJoin('p5')`: owners 5, startPlayers 4, restored non-null. (The existing late-join test at line 341 already checks a restore with tileCost 3; the new test adds the explicit non-null and token checks.)
- Not confirmed by running on the old code: I did not revert the fix to watch the new tests fail. By reading: 0 and 9 threw `ArgumentError` from `forPlayers` before the fix, and 8 with 2 owners restored without error, so that test would have failed.

## Checks

- `tools/mine.sh`: OK (57 tests, format, analyze, churn revert: no findings).
- `dart analyze`: run through mine.sh on packages/party_host; no findings shown.

## Questions

1. The brief says the new tests go in `city_night_test.dart`, but COMMON and the coding guidelines say new tests go in a new file. I followed the brief. Confirm this is intended.
2. The brief asks for a check "at most 8"; that bound is implied by the existing owners check rather than written out. Say if you want it spelled out as its own line.

## Suggestions

- `CityNightSave.load` clears the save only when `tryFromJson` returns null or the night is over; a damaged save now always reaches that path without throwing, which is what this job wanted.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

citynight1: tryFromJson checks startPlayers; wrap save doc

A save whose startPlayers is below 1 or above its owner count threw from
forNight or priced below its owners. tryFromJson now returns null for
those values before pricing. Tests cover 0, 9, an owner-exceeding 8, and
a late-join night that still restores. The CityNightSave class doc is
rewrapped to 120 columns.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

citynight1 f5: done — tryFromJson rejects startPlayers outside 1..owners, tests added, save doc rewrapped; open: confirm the test file choice (question 1).

## Delete

- none
