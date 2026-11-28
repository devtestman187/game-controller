# citynight1 g3w report

## Summary

Done: the per-night rules (team Bolts, places 5-8, kids flag, `forNight`) and the new `CityNight` state (start, round Bolts, spend, token moves, final ranking, champions). `tools/mine.sh` is green: format, analyze, 229 tests pass.

Files changed (all inside `allow:`):
- `packages/party_host/lib/src/city/rules.dart`: three top-level constants `teamWinnerBolts` 3, `teamLoserBolts` 1, `placesFiveToEightBolts` 1, each marked provisional; `standard.placementBolts` is now `[5, 3, 2, 1, placesFiveToEightBolts x4]` (values unchanged); new `teamPlacementBolts({won, isLastGame, rules})`; `forPlayers(players, {bool? kids})` (`kidsPreset: kids ?? kidsPreset`); new top-level `forNight({required players, kids = false})`.
- `packages/party_host/lib/src/city/city_night.dart` (NEW, 184 lines): `final class CityNight` with `CityNight.start` (a factory over a private constructor), `rules`, `board`, `gamesPlayed`, `bolts`, `tokenOf`, `roadOf`, `applyRound`, `spend`, `moveToken`, `finalRanking`, `champions`.
- `packages/party_host/test/city/city_night_test.dart` (NEW, 224 lines): 21 tests for the night state.
- `packages/party_host/test/city/rules_test.dart`: added groups `places 5-8`, `teamPlacementBolts`, `forNight`, `forPlayers kids option`. No existing test changed.

Tests-first: `city_night_test.dart` and the new rules groups were written before the code. The first `tools/mine.sh` run failed as expected: `city_night.dart` did not exist, and `teamPlacementBolts`/`forNight` were undefined, so both test files failed to compile.

## Computed test values

- Solo round, 8 players in slot order (`StubRoundPlacing`): p1 5, p2 3, p3 2, p4 1, p5-p8 1 each. Last game (round 5): p1 10, p2 6, p3 4, p4 2, p5-p8 2 each.
- Team round, 4 players, winners {p1, p2}: p1 3, p2 3, p3 1, p4 1. Last game: 6, 6, 2, 2.
- Kids night: `rules.kidsPreset` true; normal night false.
- Start with 8 players: 8 districts, in the order cog-hill, candy-harbour, pepper-park, lantern-ridge, then the four `-lane` roads. Each road has 6 tiles (roadLength), ending in a Plaza. p1 starts on `cog-hill`, p4 on `lantern-ridge`, p5 on `cog-hill-lane`, p8 on `lantern-ridge-lane`, all at tile 0 with 0 Bolts.
- `applyRound` after nightGames (5) games: `StateError`; `gamesPlayed` stays 5.
- `spend('p2', 4)` with 3 Bolts: `StateError`, balance stays 3. `spend(-1)`: `ArgumentError`.
- `moveToken('p1', 6)` and `(p1, -1)` on a 6-tile road: `RangeError`; tile stays 0. `moveToken('ghost', 3)`: no-op, no token created.
- `finalRanking`: after round 1 (p1 5 Bolts, p2 3, p3 2), p1 on tile 5 (Plaza), p2 and p3 on tile 3. Result: p1 place 1, p2 place 2 (3 Bolts beats p3's 2 on the tie), p3 place 3.
- `champions`: p1 on tile 5 (plaza distance 0, 5 Bolts), p2 on tile 3 (distance 2, 3 Bolts). The recording decider gets `[(p1, 0, 5), (p2, 2, 3)]` in slot order and returns {p1}; `champions()` returns {p1}. Default `StubChampionDecider`: {p1, p2}.
- rules: `teamPlacementBolts` winner 3 / loser 1, last game 6 / 2. Places 5-8: 1, and 2 in the last game. `forNight(players: 2).tileCost` 3, `(players: 5)` 2, `(players: 8, kids: true)` kidsPreset true with tileCost 2, `(players: 0)` throws. `forPlayers(4, kids: true)` true; `kidsNight.forPlayers(4)` keeps true; `rules.forPlayers(4)` false.

## Decisions

- `moveToken`: a missing token or a token with `absent` set returns without moving; the range check comes after, so an absent player never raises `RangeError`. Nothing in this job sets `Token.absent`, so the absent branch has no test. It is covered only by the missing-token test.
- `applyRound` calls `placeRound` only for a solo round. A team round does not need a placing, so it is not called.
- `applyRound` checks the game count before incrementing, so a `StateError` leaves `gamesPlayed` unchanged.
- `start` rejects a duplicate player id (`ArgumentError`); `assignStarts` would otherwise collapse it silently.
- Lane roads are built without `laneOf` (see Questions).

## Self-check (docs/review-rules.md part A)

1. Host setups: not applicable (no UI or host flow here). Covered by none.
2. Kept state: `CityNight` starts at 0 games, 0 Bolts, tokens at tile 0; `applyRound` stops at nightGames. Test: start builds roads and tokens; applyRound throws after nightGames.
3. Combination with pause, away, late join, dropped link, results, leaving: not in scope (stop3a). Not covered.
4. Stayed in the job's folder and allow: list. Yes.
5. Stopped rather than overstep: no stop/shop, no provider, no night-flow hook. Nothing stopped.
6. Look: no UI, not applicable.

## Questions

1. `Token.absent` has no setter in `CityNight`; if a player goes away in stop3a, which member sets it?
2. The lane roads have no `laneOf` set (the brief did not name it). Should `CityNight` set `laneOf` for the four lanes? (`District` documents it.)
3. `applyRound`'s `teamWinners` is not checked against the player ids; an id that is not in the night is silently ignored. Should it throw?
4. Owner 8A numbers (team 3/1, places 5-8 at 1) are constants marked provisional; please confirm.
5. `_allStarts` in `city_night.dart` repeats the corner-plus-lane order that `assignStarts` uses in `rules.dart`. Suggestion: expose `allStarts(CityRules)` from `rules.dart` so the order lives in one place. Not done here because `rules.dart` was limited to the named changes.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

citynight1: per-night team Bolts, places 5-8, and the CityNight state

Team rounds pay 3 Bolts to each winner and 1 to each loser, doubled in
the last game (Owner 8A, provisional). Places 5-8 earn 1 Bolt, also
provisional. Both are named constants in rules.dart.
forPlayers takes an optional kids flag; forNight prices a night from its
player count and kids flag.
CityNight holds a night's rules, one road per start, tokens, Bolts and
games played; it applies rounds, spends Bolts, moves tokens, and ranks
and picks champions through the existing rule functions.

## Status row

citynight1 g3w: done — team/places-5-8 Bolts, forNight/kids, CityNight state (start, rounds, spend, moveToken, finalRanking, champions) with tests; open — absent-token setter, lane laneOf, team-winner id check, owner confirmation of 8A.

## Delete

- none
