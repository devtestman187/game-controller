# citynight1 f1 — report

## Summary

Changed: `city_night.dart` and `city_night_test.dart` only. Three fixes from the wave 1 review.

1. `applyRound` counts the game only after the awards are worked out. A `placing` that leaves out a player now throws `StateError` with `gamesPlayed` and Bolts unchanged. Test: "a placing that leaves out a player throws StateError and the game is not counted" (gamesPlayed 0 after the throw, Bolts 0; a later stub round is game 1 with awards p1 5, p2 3, since game 1 of 5 is not the last).
2. Lane roads carry `laneOf`. `_startRoad` takes an optional named `laneOf`; `_boardOf` builds the four corner roads with no `laneOf` and the four `<corner>-lane` roads with `laneOf: corner`, as `board_test` `_cityBoard` does. Test: "each lane road has its corner as laneOf, and each corner road has none" (8 players).
3. `applyRound` throws `ArgumentError` when `teamWinners` holds an id that is not a player of the night, before any count or Bolts change. Test: "team winners who are not in the night throw ArgumentError and the game is not counted" (`{'p1', 'ghost'}`: gamesPlayed 0, Bolts p1 0 and p2 0).

Test counts: `tools/mine.sh` reported `OK 43 tests packages/party_host`. `dart analyze` on the two files: No issues found.

Decisions:
- The `ArgumentError` check runs after the games-played `StateError` check, so a full night still reports the `StateError`.
- The new placing double is a private `_LeavingOutPlacing` in the test file (places only the first player).
- `isLastGame` is now computed as `_gamesPlayed + 1 == nightGames` before the increment, same result as before.

## Self-check (review-rules part A)

1. Host setups: the change is in the night model, below the screens; covered by the `applyRound` and lane tests above, which use the standard rules for both 2 and 8 players.
2. Kept state: `_gamesPlayed` and `_bolts` now change only after a successful round; the throw tests show the unchanged state.
3. Combinations: the pause menu, host away, late join, "Get ready", dropped link, results and leaving are not touched by this change; `lateJoin` and `setAbsent` tests still pass in the 43-test run.
4. Folder and allow: only the two allowed files changed.
5. Stop: nothing stopped.
6. Looks: no UI change.

Tests-first: the new tests were written with the fix; I did not run them against the old code. By reading the old code, the left-out test fails (old code counts the game before throwing), the ArgumentError test fails (old code does not throw), and the lane test fails (old code sets no `laneOf`). This is not measured.

## Hand-over

- Lines: `city_night.dart` 367 (under 380); `city_night_test.dart` 412 (under 500).
- The brief's rule "new tests go in a NEW test file" conflicts with the allow list (only `city_night_test.dart`). I added the tests to the existing file, as the allow list requires.

## Commit message — a draft

citynight: count a game only once it is placed; check team winners

applyRound now works out the awards before it counts the game, so a
placing that leaves out a player leaves gamesPlayed and Bolts as they
were. A team winner who is not in the night throws ArgumentError.
Lane roads carry laneOf their corner, as in board_test. Adds tests for
each case.

## Status row

citynight1 f1: done — applyRound counts a game only after a valid placing and rejects unknown team winners; lane roads carry laneOf. Open: none in this job; tests not yet proven to fail on the old code.

## Delete

- none
