# stop3b t1b report: City Rush payouts read the round's team flag

## Summary

- Solo rounds with no listed `place` stat rank by points (5/3/2/1, ties share the higher place). Team rounds read `RoundResult.isTeam`, not the old inference from missing `place` stats. A drawn team round pays everyone `teamDrawBolts` (2). The last game doubles all of these.
- `CityNight.lastPlaces` added (in memory only, empty after a restore).
- `mine.sh` last run: format ok, analyze ok on packages/party_host, 376 tests OK.
- Tests were written first; before the code change `mine.sh` failed on the new tests (compile errors for `teamDraw`, `lastPlaces`, `teamDrawBolts`, and wrong payouts such as `[1, 1, 1, 1]` for a points round).

## Files changed

- `packages/party_host/lib/src/city/rules.dart`: added `const int teamDrawBolts = 2;` after `teamLoserBolts`, with a provisional doc. Nothing else touched.
- `packages/party_host/lib/src/city/city_night.dart` (378 lines): `applyRound` takes `bool teamDraw = false`. A draw pays `teamDrawBolts` times the last-game multiplier to everyone and ignores `teamWinners`. Records `_lastPlaces` for every applied round (solo: the placing; team: winners 1, losers 2; draw: all 1). New `Map<String, int> get lastPlaces`, not in `toJson`, empty after `tryFromJson`. The solo branch's null check is now a single `?? (throw ...)` line to stay under 380 lines.
- `packages/party_host/lib/src/city/night_adapter.dart`: `RoundResultPlacing.placeRound` ranks by points when no listed player has a `place` stat: place = 1 + number of listed players with strictly more points (missing points count 0). When some players have places, the old rule holds. Added private `_pointsOf`.
- `packages/party_host/lib/src/night/city_night_provider.dart`: `recordRound` reads `result.isTeam` (the inference is gone). Passes `teamDraw: isTeamRound && result.draw`. `teamWinners` only for a team round, as before.
- `packages/party_host/test/city/rules_test.dart`: `teamDrawBolts == 2` test.
- `packages/party_host/test/city/night_adapter_test.dart`: the "no places at all" test now expects all 1s (was 1, 2, 3 in order, which the new rule replaces). Added points tests: ranking by points, ties sharing the higher place, a missing points entry counting as 0.
- `packages/party_host/test/city/city_night_test.dart` (498 lines): drawn-round tests (2 each; 4 each in the last game; named winners ignored).
- `packages/party_host/test/city/city_night_provider_test.dart` (318 lines): `_teamRound` now sets `isTeam: true` and takes `draw`. Added `_pointsRound`. New solo tests (points, bumper, ties, all tied, partial places), a drawn team round, and `lastPlaces` (solo, team, draw) plus the restored-night check.

## Computed test values

- Solo puzzle, points p1 30, p2 20, p3 10, p4 5: places 1, 2, 3, 4, so bolts [5, 3, 2, 1].
- Solo bumper, points p1 25, p2 5, p3 40, p4 15: places p3 1, p1 2, p4 3, p2 4, so bolts [3, 1, 5, 2] in the order p1..p4.
- Ties, points p1 9, p2 9, p3 4: places 1, 1, 3, so bolts [5, 5, 2].
- All tied (no points), 3 players: [5, 5, 5].
- Partial places (only p2 has place 1; p1 has 50 points, ignored): p2 1st 5, p1 2nd 3, p3 3rd 2, so [3, 5, 2].
- Team draw, 3 players: [2, 2, 2]. Team draw, last game, 4 players: 4 each.
- Team win (existing): 3 and 1; last game 6 and 2.
- Team round nobody won, no draw (existing 5-round test): 4 × 1 + 2 = 6 each.
- `lastPlaces` after a solo round (p1, p2, p3 placed 1, 2, 3): {p1: 1, p2: 2, p3: 3}. After a team win by p2: {p1: 2, p2: 1, p3: 2}. After a draw: all 1.
- Adapter: ann 10, ben 30, cy 20 gives ann 3, ben 1, cy 2. ann 10, ben 30, cy 10 gives ann 2, ben 1, cy 2. Only ann has 5 points, with ben missing, gives ann 1, ben 2.

## Self-check (review-rules part A)

1. Host setups: the City Rush provider path, used by every host. Phone setups are not touched. Tests: the provider tests use the party night container.
2. Kept state: `_lastPlaces` starts empty and is set per applied round; not saved. Test: "a restored City night holds no lastPlaces" and "lastPlaces holds the places of the last round".
3. Combinations: `applyRound` still throws when the night is over and when a placing leaves someone out; a throw changes nothing (checks run before any state change). The gate, pause, away, and leave flows do not call `applyRound` directly, so they are unchanged.
4. Stayed inside `allow:`.
5. Nothing stopped.
6. No UI in this job.

## Questions

1. The brief asks for new tests in the existing test files, but the worker rules say new tests go in a new file. I followed the brief. Say if you want them moved.
2. Game screens: a team round now pays only if the game sets `RoundResult.isTeam: true`. A team game that does not set it will pay as a solo round by points. I did not check the Shape Race and other producers (outside this job's files).
3. A solo draw (`isTeam` false, `draw` true) is ranked by points like any solo round. The brief did not say; I left it as is.
4. The city-level "nobody won, no draw pays 1" test was dropped from `city_night_test.dart` to stay under the 500-line test limit. The provider test "a team game lost by all pays everyone 1 Bolt, 2 in the last game" still covers that path.

## Suggestions

- Split `city_night_test.dart` (498 lines, close to the 500 limit) before the next City Rush change.

## Commit message — a draft

City Rush: rank solo rounds by points, pay drawn team rounds 2

Solo rounds with no finishing places now rank by round points (5/3/2/1, ties share the higher place).
Team rounds read RoundResult.isTeam instead of inferring a team round from missing place stats.
A drawn team round pays everyone teamDrawBolts (2), and the last game doubles all of it.
CityNight.lastPlaces exposes each player's place in the last round; it is not saved.
No existing rule number changes; teamDrawBolts is the only new rules.dart value.

## Status row

stop3b t1b: done. Solo rounds without places rank by points (5/3/2/1, ties share); team rounds read isTeam; drawn team round pays 2 (teamDrawBolts); lastPlaces added. Open: game producers must set isTeam on team rounds (not checked here).

## Delete

- none
