# tune5 t1b report: sim team rounds pay through the app's rules

## Summary

- Done: team rounds in the night sim. A game is a team round with chance `teamRoundChance` (default 0), drawn from its own stream (`teamSeedOffset`) only when the chance is above 0 and the night has 4+ players. Team rounds pay through the imported `teamPlacementBolts` and `teamDrawBolts`; `NightResult.teamRounds` counts them; `_Night.lastPlaces` records each player's place.
- Tests: `tools/sim/team_round_test.dart` (new, plain script), 9 checks, all PASS after the change. Red run before the change: the file did not compile (`teamRoundChance`, `teamRounds` missing).
- With `teamRoundChance` 0, the 50-seed equality check and the 7 existing sim test files are unchanged (all PASS).
- Blocked, not done: brief item 3(f) and the app-stop Roadworks wiring (`roadworksOffered` per player from `lastPlaces`). That code lives in `tools/sim/stop_app.dart`, which is not in `allow:`. See Blocked.
- Blocked, also: `night_sim.dart` is now 430 lines (was 354), over the 400 hard limit. Splitting it needs a new file, which `allow:` does not give. See Blocked.
- Check: `tools/mine.sh` OK (format, analyze, team_round_test); `dart analyze` on both files: no issues.

## Decisions

- The team stream is drawn once per game, only when chance > 0 and players >= 4 (`minTeamPlayers`), so p = 0 draws nothing new. Performances still come from `perfRandom`, as in a solo game.
- Sides: even seats vs odd seats; higher sum of scores wins; equal sums draw (exact double compare; with noise 0 the sums are exact).
- A team win or loss pays `teamPlacementBolts(won:, isLastGame:, rules: city)`; a draw pays `teamDrawBolts * (isLastGame ? city.lastGameMultiplier : 1)`. The sim's `city` is the same `CityRules` the app uses.
- `lastPlaces`: solo rounds rank by score (1..n); a team round gives the winning side 1 and the losing side 2, and a draw 1 for all (quote 1).
- The v3 stop is unchanged: its last place is still `order.last` (the lowest score), even on a team round.
- `teamRounds` has default 0 in `NightResult`, so existing constructors still compile.

## Test values (computed from the imported constants)

CityRules.standard: lastGameMultiplier 2, saveBonus 2. Constants: teamWinnerBolts 3, teamLoserBolts 1, teamDrawBolts 2. Tests use `tileCost` 100, so no player builds and the stop pays only the save bonus to the last place (p3).

- (a) p = 0 vs explicit p = 0, seeds 1..50: identical; teamRounds 0.
- (b) 2 games, 4 players, strong/weak/strong/weak, p = 1: expected bolts `9,3,9,7` (p0 = 3 + 3×2; p1 = 1 + 1×2; p3 = 1×2 + 2 save bonuses).
- (c) 1 game (last game): expected `6,2,6,4` (win×2, loss×2, p3 + one save bonus).
- (d) draw (all level, 1 game): expected `4,4,4,6` (2×2 each; p3 + save bonus).
- (e) 3 players, p = 1: teamRounds 0 for seeds 1..50, and identical to p = 0.
- (g) 6 players, p = 0.5, seeds 1..50: same config and seed give equal results; team rounds played in those nights.

## Assumptions (brief quote 2)

- Only puzzle-game rounds are team rounds in the app; the app decides it from the join screen's sides, and which games or how often is not in the code. The sim assumes: each game is a team round with chance p, only at 4 or more players; sides are even and odd seats; the higher sum wins; equal sums draw.
- Default p = 0: no team rounds, so the sim's shipping results are unchanged.

## Deviations from the brief

- (b): the brief says "1 game stop", but with `games: 1` the only game is the last game and gets the multiplier, so (b) uses 2 games. The checks are on the bolts after the night (after both stops), not before the first stop; the sim has no public way to read the bolts between stops.
- (c) and (d) use the last game as the brief says, and include the last place's save bonus from the stop.

## Blocked

1. Brief 3(f) and step 4's app-stop wiring (`roadworksOffered(place: lastPlaces[p], lowestPlace: max, ...)`) need `tools/sim/stop_app.dart`: `stopApp` offers Roadworks only to `order.last`, with `place: playerCount`, and takes no places. Not in `allow:`, so not edited. Test (f) is not written (it would fail).
   - Effect now: with `StopModel.app` and team rounds, Roadworks still goes only to the last player in score order, not to every losing player. `lastPlaces` is recorded but nothing reads it yet. A night with both settings is not right yet.
2. `tools/sim/night_sim.dart` is 430 lines (was 354), over the 400 hard limit. The natural split (team-round pay into its own file) needs a new file, which `allow:` does not give. Not split.

## Self-check (review-rules part A)

1. Host setups: not applicable (sim only, no host UI). Covered by no check.
2. Kept state: `teamRandom`, `lastPlaces` and `teamRounds` start in `_Night`'s constructor, once per night; `lastPlaces` is set each game; no state after the night. Tests (a), (g).
3. Combinations: the app stop (item 1 above) is not wired; the v3 stop is unchanged (`stop_app_test.dart` PASS, including the 50-seed equality). Tests (a), (e).
4. Stayed in `allow:`: yes. Only `tools/sim/night_sim.dart` and `tools/sim/team_round_test.dart` changed, plus this report.
5. Stopped rather than overstepped: `tools/sim/stop_app.dart` (item 1, not edited) and the file-length question (item 2).
6. Looks: not applicable.

## Checks

- `bash tools/tests/sim-test.sh` before the change: red (team_round_test.dart compile errors: no `teamRoundChance`, no `teamRounds`). Other sim test files all PASS.
- `tools/mine.sh`: OK (2 files formatted, 1 package analyzed, team_round_test.dart OK).
- `bash tools/tests/sim-test.sh` after the change: all PASS, including `tools/sim/team_round_test.dart` (9 checks) and the existing sim files.
- `dart analyze tools/sim/night_sim.dart tools/sim/team_round_test.dart`: no issues.

## Hand-over

- Changed: `tools/sim/night_sim.dart` (team rounds, `lastPlaces`, `teamRounds`, `teamRoundChance`), `tools/sim/team_round_test.dart` (new), this report.
- Open: item 1 (the app stop's Roadworks per place, needs `stop_app.dart` in `allow:`); item 2 (night_sim.dart length); the assumptions above.

## Commit message — a draft

Sim: pay team rounds through the app's team Bolts

Each game can be a team round with chance teamRoundChance (default 0, so nothing changes). A team round uses
even vs odd seats, the higher sum wins and equal sums draw. Wins, losses and draws pay through the app's
teamPlacementBolts and teamDrawBolts, imported not copied. The sim records each player's place (lastPlaces) and
the count of team rounds. Tests: tools/sim/team_round_test.dart. Not yet: the app stop still offers Roadworks
only to the last player in score order (stop_app.dart needs places).

## Status row

Done: sim team rounds pay the app's team Bolts (p = 0 unchanged). Open: app-stop Roadworks per place (needs stop_app.dart in allow:), night_sim.dart at 430 lines (over 400), test (f).

## Delete

- none
