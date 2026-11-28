# stop3a pz report: never a gate on the Plaza tile

## Summary

Owner rule (Nov 28): a gate is never on the Plaza, the last tile of each road. No gate is offered there, and a saved one is dropped on restore. No rule number changed; gate opening, Roadworks and tools/sim are untouched.

Changes, in the order the brief gives them:

- `Board.placeGate` throws `ArgumentError` when the tile is the Plaza (`tileIndex == road.length - 1`). Doc comment updated.
- `gateTargets` leaves out a rival whose next unbuilt tile is the Plaza (`tilesBuilt < roadLength - 1`). Doc comment updated. No number changed.
- `CityNight.tryFromJson` restores a save whose gate stands on the Plaza (`tileIndex == rules.roadLength - 1`) without placing the gate. The rest of the save restores. Invalid gates (off the board, below zero, at or past the road length) still return null.

Tests (tests first; the three new expectations failed on the old code, see below):

- `board_test.dart`: "placeGate throws ArgumentError on the Plaza tile ... and places nothing" (tileIndex 2 on the 3-tile north road; gate stays null). Replaces "placeGate accepts the Plaza tile".
- `rules_test.dart`: new "a rival whose next unbuilt tile is the Plaza is not a gate target": rival b at roadLength - 1 built is excluded, rival c at roadLength - 2 built is kept, so the result is `['c']`. The existing "picks from the rivals in the order given" case changed its rival c from roadLength - 1 to roadLength - 2 (kept as `['b', 'c']`), because the new rule excludes roadLength - 1. The existing "every tile built" case changed its rival c the same way (roadLength - 2, still `['c']`); with roadLength - 1 it would have returned `[]`.
- `city_night_restore_test.dart`: "a gate on the Plaza tile ... is dropped and the rest restores": tileIndex 5 for the 2-player night (roadLength 6), restores; `board.gate` is null; `toJson()['tokens']` equals the saved tokens; `bolts('p1')` equals the saved p1 value.

Values: the restore test uses `forNight(players: 2).roadLength` as the road length and treats `roadLength - 1` as the Plaza; I did not print that number. The board test's north road has tileIndex 3 rejected as "at the road length", so it has 3 tiles and its Plaza is index 2. The rules test values use `rules.roadLength` symbolically (roadLength - 1, roadLength - 2).

Checks:

- `tools/mine.sh` before the fix: FAILED, the three new expectations (board, rules, restore) failed as intended.
- `tools/mine.sh` after the fix: first run FAILED on the "every tile built" rules case (rival c at roadLength - 1 now excluded); fixed by moving c to roadLength - 2. Final run: `OK 296 tests packages/party_host`, `ok: 6 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`. Analyze ran inside mine.sh for the package; no findings were reported.
- `flutter test test/city/city_night_test.dart`: All tests passed (46). It was not in the touched set, so I ran it for the gate use at tileIndex 2.
- `flutter test test/city/art/city_scene_test.dart`: All tests passed (10). It places a gate at tileIndex 3, not the Plaza.
- Line counts: board.dart 182, rules.dart 292, city_night.dart 303 (all under 380).
- I did not run tools/check.sh (the runner does that).

Self-check (docs/review-rules.md part A):

1. Host setups: no UI changed; the change is in the model and save restore, so every host setup sees the same rule. Covered by the restore and board tests, not by a host-setup test.
2. Kept state: the gate is kept on the Board only; a new night starts with none (unchanged). Shown by the restore test (`board.gate` null after a Plaza save).
3. Pause, away, "Get ready", dropped link, results, leaving: none touched; no lib path reads the gate except `tryFromJson` and the board.
4. Stayed inside allow: yes; 9 allowed files plus this report.
5. Nothing stopped.
6. Looks: no UI changed; not applicable.

## Decisions

- Plaza = `road.length - 1` in `placeGate` (the board's own road), and `rules.roadLength - 1` in `tryFromJson` and `gateTargets`, as the brief says. Both match for the standard board.
- `tryFromJson` drops the gate but keeps the save: a Plaza gate is not a reason to reject it (brief item 4).

## Hand-over

Questions for the owner or the next job:

1. Does the gate-game UI choose the tile itself, or does it take the Plaza from `placeGate`? If the UI can still offer the Plaza tile, it would now get an `ArgumentError`. This job did not look at the UI, so this is unverified.
2. The restore drops a Plaza gate silently. Should it log through LogSink so a save from an older build is visible?

Suggestions (not done): a test in city_night_test.dart that a gate on the Plaza cannot be placed through `gateOffered` plus `gateTargets` end to end.

## Commit message — a draft

Never a gate on the Plaza tile: refuse it, skip it, drop it on restore

Owner rule (Nov 28): a gate is never on the Plaza, the last tile of a road.
Board.placeGate throws ArgumentError for that tile. gateTargets leaves out a
rival whose next unbuilt tile is the Plaza. CityNight.tryFromJson restores a
save with a Plaza gate by dropping only the gate, not the save. No rule number
changes; gate opening, Roadworks and the simulator are untouched.

## Status row

stop3a pz: done — no gate on the Plaza (placeGate refuses it, gateTargets skips it, a saved one is dropped on restore); tests flipped, party_host 296 OK. Open: confirm the gate UI never picks the Plaza tile (question 1).

## Delete

- none
