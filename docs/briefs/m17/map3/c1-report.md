# c1 report: city_scene.dart seats, roads, gate fields, Bolts strip (additive)

## Summary
- Stage: c1 (additive). Old chips stay; `chips` is unchanged.
- `CityRoadScene` gets `seat` (0-7) and `isSeated`. Seat = index in `cityRoadIds` (corners, then each corner's lane), taken from `city_grid.dart`.
- `CityScene.from` roads: the four corners always (scenery, even when the board lacks them or nobody stands there); a lane only while a token stands on it. Order is by seat.
- `CityTokenScene` gets `seat` (the seat of the token's road). `badgeNumber` is now seat-based: `seat + 1` for seats 6 and 7, else null. `slot` is unchanged.
- `CityGateScene` gets `roadId` and `tileIndex` (from the board's gate).
- New `CityStripCard {playerId, seat, bolts, absent}` and `CityScene.strip`: one card per player with a token, most Bolts first, ties by lower seat; empty when `snapshot.bolts` is null.
- Doc comment on `builtTiles` fixed: the Plaza is index `roadLength - 1`, never built on, and a token standing there has arrived. `isComplete` (`built >= roadLength - 1`) is unchanged.
- Tests: 7 new tests in `city_scene_test.dart`; the existing tests still pass with no value changed.
- `city_overlay_painter_test.dart`: constructor calls only (`_road`, `_token`, `_scene`, two `CityGateScene` calls); no assertions changed.
- Checks: `tools/mine.sh` → format (3 files formatted), analyze of party_host clean, `OK 121 tests packages/party_host`.

## Decisions
- Seat is taken from `citySeatOf` (city_grid.dart) for tokens and strip cards, so tokens and roads use one seat order. Roads take the corner count from `snapshot.rules`, and the road ids from `cityRoadIds`.
- An unknown token road throws the `ArgumentError` from `citySeatOf` (same type `tileCenter` throws).
- In the overlay test: `_road` passes `isSeated: true` (a road the test draws is one a token stands on); `_token` passes `seat: slot` (the helper has no road). The painter does not read either field.
- `cityColouredSlots` (6) is kept and now means "coloured seats 0-5"; the doc comment says so.
- No existing pinned value needed changing: the `:55` empty-board test still expects 4 roads (the 4 corners), and the `:128` completion test still holds. The brief's "fix the pinned values" item found none to fix.

## Self-check (review-rules part A)
1. Every host setup: this job changes data only, no widget. Same scene for every host; `city_scene_test.dart` "two players…" and "five players…" cover the 2 and 5 player boards that the host shows.
2. Kept state: no new kept state; `CityScene.from` is pure. "the same snapshot gives the same scene" (existing test) still passes.
3. New state with other states: none added. The late-join test ("a lane road appears only when a token joins it…") covers the join case; pause, away, Get ready, dropped link and leave are not touched by this data change.
4. Scope: only the three allowed files and this report.
5. Stops: none needed.
6. Looks: no painter or look code changed; the menu and TV looks are unaffected. The overlay painter test (constructor changes only) passes in the mine.sh run.

## Computed test values
- 2 players: roads `[cog-hill, candy-harbour, pepper-park, lantern-ridge]`, isSeated `[true, true, false, false]`, no lane.
- 5 players, tokens on all 5 roads: 5 roads; the one lane is `cog-hill-lane`, seat 4.
- Late join: before 4 roads; after a token on `cog-hill-lane`: 5 roads, last is `cog-hill-lane`, isSeated true, builtTiles 0.
- 8 players: road seats `[0..7]`, token seats `[0..7]`.
- Badges with tokens in order `pepper-park-lane, cog-hill, lantern-ridge-lane, cog-hill-lane`: seats `[6, 0, 7, 4]`, badges `[7, null, 8, null]` (slot-based would give null for the first).
- Strip: players p1 (2 Bolts, seat 0), p2 (5, seat 1), p3 (2, seat 2), p4 (0, seat 3, absent); the `ghost` entry with 9 Bolts has no token and no card. Order `[p2, p1, p3, p4]`, Bolts `[5, 2, 2, 0]`, seats `[1, 0, 2, 3]`, absent `[false, false, false, true]`.
- Gate on `cog-hill-lane` tile 4: roadId and tileIndex as placed, centre = `tileCenter('cog-hill-lane', 4)`.

## Questions
1. `CityRoadScene`, `CityTokenScene` and `CityScene` now have six named constructor parameters, past the five-parameter guideline. I followed the brief's field list. Should they become value objects in a later step?
2. The new tests are in the existing `city_scene_test.dart`, as the brief names, not a new file as the test rule asks. Confirm that is acceptable.
3. Two players on the same road with equal Bolts have the same seat, so their strip order is not fixed by the sort. A `playerId` tie-break would make it fixed. Do you want it?
4. `city_frame_test.dart` and `city_painter_test.dart` are outside `allow:` and I did not run them (mine.sh runs touched tests only). `city_frame_test.dart` builds a scene with tokens on all 8 districts, so its roads should not change, but it is unverified.
5. Roads take the corner count from `snapshot.rules` while seats come from the standard `cityRoadIds`. Both match today; they would differ only with non-standard rules.

## Hand-over
- Files changed: `packages/party_host/lib/src/city/art/city_scene.dart` (seats, lane-on-seat roads, gate fields, strip, doc fix); `packages/party_host/test/city/art/city_scene_test.dart` (7 new tests, 2 constants); `packages/party_host/test/city/art/city_overlay_painter_test.dart` (constructor arguments only, one new import).
- Not changed: painters, map view, rules, board, protocol, any file outside `allow:`.
- Still open for c2+: the overlay still draws the old chips; the painter and map view are not yet wired to `strip` or the seat-based roads.

## Commit message — a draft
map3 c1: scene carries seats, seated lanes and a Bolts strip

Seat is each road's index among the corners and their lanes (0-7). Roads
are the four corners always, and a lane only while a token stands on it.
Tokens carry their road's seat, so the badge is 7 or 8 for seats 6 and 7.
The gate names its road and tile. A new Bolts strip lists each player
with a token, most Bolts first. Additive: the old chips stay.

## Status row
map3 c1: done: scene seats, seated lanes, gate road/tile, Bolts strip data (tests green). Open: painters and map view not yet wired to the strip or seated lanes (c2+); city_frame_test not run here.

## Delete
- none
