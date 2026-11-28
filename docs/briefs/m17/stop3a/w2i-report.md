# w2i report: tiles built per road (build, save, gated check, snapshot)

## Summary

Done. `tools/mine.sh` passes: 4 files formatted, party_host analyzed with no findings, 76 tests pass (the new build tests among them). The new tests were run first and failed to compile on the old code, as expected.

Files changed:
- `packages/party_host/lib/src/city/city_night.dart` (368 lines): `_built` map (0 for each owner, the joiner set by `lateJoin`); `playerIds` getter; `tilesBuilt(id)`, `tilesLeft(id)`, `nextTileGated(id)`, `build(id, count)`, `saveBolts(id)`; `toJson` writes `built`; `tryFromJson` reads it; `lateJoin` sets the joiner's built count.
- `packages/party_host/lib/src/city/city_night_json.dart` (105 lines): `builtFromJson` (a null entry reads as zeros; a count outside 0..roadLength or a wrong key set returns null).
- `packages/party_host/lib/src/city/city_snapshot.dart` (new, 21 lines): `citySnapshot(night, {showBolts, hasRoadworks})`, tilesBuilt keyed by road id.
- `packages/party_host/test/city/city_night_build_test.dart` (new, 204 lines): 19 cases, one per rule in the brief, plus the two snapshot cases.

Self-check (docs/review-rules.md part A):
1. Host setups: model-only change, no host UI touched; covered by the existing party_host suite (76 pass).
2. Kept state: `_built` starts at 0 for every owner (test "a new night has no tile built for anyone"); ends with the night's JSON round trip (test "a night with tiles built restores...").
3. Combinations: gate and absent are covered (tests "building while the next tile is gated...", "building for an absent player does nothing..."). The pause menu, "Get ready", and leaving are not touched by this job.
4. Stayed inside allow: yes.
5. Nothing stopped.
6. Looks: not applicable (no widget changed).

## Decisions

- Error types: `ArgumentError` for a count below 1 or over the cap, for more than `tilesLeft`, and for a player with no token; `StateError` for too few Bolts and for a gated next tile (same as `spend`). Test "building over the Bolts held..." uses `throwsStateError`.
- Absent player: `build` returns before the count is checked, so an out-of-range count for an absent player does not throw. The brief says "does nothing", so this follows it.
- `lateJoin`: the joiner gets the fewest built tiles among the present players, and among all players when nobody is present. This mirrors the token rule in the same method.
- A save with no `built` key restores with zeros (`builtFromJson` reads null as zeros).
- `citySnapshot` makes its `Bolts` from every player in the night, and returns `bolts: null` when `showBolts` is false.
- Test nights use 4 solo games with 2 players: `p1` holds 20 Bolts and `p2` holds 12. The brief said "6+ Bolts ... takes 6 Bolts"; the test keeps the brief's 6-Bolt spend (a build of 2 at 3 each) and asserts 12 - 6 = 6 left. The brief's "6 Bolts" figure is the spend, not the holding.

## Computed test values

- Two-player night after 4 solo rounds: `p1` 5 x 4 = 20 Bolts, `p2` 3 x 4 = 12 Bolts. The stub gives `p1` 5 and `p2` 3 per round, and no last-game multiplier applies (nightGames is 5).
- build('p2', 2): cost 2 x 3 = 6, so 12 - 6 = 6 Bolts left; tilesBuilt 2; token index 1; tilesLeft 6 - 2 = 4.
- Six single builds for `p1`: cost 6 x 3 = 18, so 20 - 18 = 2 left; token index 5 (= roadLength - 1, the Plaza).
- Two builds of 3 for `p1` (9 + 9 = 18), so 2 Bolts left; then build(1) throws ArgumentError.
- Late-joiner: `p1` built 3 (cost 9, 11 left), `p2` built 1 (cost 3, 9 left); `p3` gets min(3, 1) = 1.
- Snapshot after `p2` builds 2: `tilesBuilt[p2 road] = 2`, `tilesBuilt[p1 road] = 0`, 2 tokens, `bolts.of('p2') = 6`, hasRoadworks false.
- Save bonus: `p1` 20 -> 22 and absent `p2` 12 -> 14 (saveBonus = 2).

## Questions and suggestions

1. `CitySnapshot` is defined in `lib/src/city/art/city_scene.dart`, so `city_snapshot.dart` imports from `art/`. The brief said "imports only city/ files", and art/ is inside city/, so this complies. The class might belong beside `citySnapshot`; moving it would touch a file outside `allow:`, so I left it.
2. `CityNight` now has a public `playerIds` getter. It was needed for `citySnapshot`; the brief did not name it.
3. `city_night.dart` is at 368 lines, under the 380 limit but close. The next change to this file should move the build methods into their own file.

## Hand-over

Ready for the commit. No debug code left; no `print`; analyze clean in party_host.

## Commit message — a draft

Track each road's built tiles on the City night

CityNight now keeps how many tiles each player has built on their road,
from 0 to the road length. build(id, count) spends the tile cost, moves the
token onto the last built tile, and refuses a gated next tile. saveBolts adds
the save bonus, also for an absent player. The night's JSON keeps the built
counts, and a save without them restores with zeros. citySnapshot gives the
board each road's built count, keyed by road id.

## Status row

w2i done: CityNight builds tiles per road (build, saveBolts, gated check, JSON, late joiner) and citySnapshot exists; open: the Build stop UI (stop3b) and the gate opening (gate3a) are not started.

## Delete

- none
