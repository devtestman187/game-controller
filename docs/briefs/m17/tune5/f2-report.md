# tune5 f2 report: the app stop offers Roadworks by each player's real place

## Files changed

- `tools/sim/stop_app.dart`: new `StopState` (order, bolts, tiles, gated, ids, places). `stopApp(StopState state, {rules, profiles, random, roadworksUsers, strategies})` replaces the 10-parameter form. Roadworks is now offered per seat: `roadworksOffered(place: places[player], lowestPlace: max(places))`, with the `player == last` test dropped. `SaveRule.lastOnly` still uses `order.last`. Doc comment updated.
- `tools/sim/night_sim.dart`: `stop` passes a `StopState` built from `order`, `bolts`, `tiles`, `gated`, `ids` and `lastPlaces`. The doc comment on `stop` no longer says ties for last do not occur. StopModel.v3 is unchanged.
- `tools/sim/stop_app_test.dart`: `runStop` keeps its signature and gains an optional `places` (default: each seat's place by `order`, 1 first). It calls the new `stopApp`. Existing checks are unchanged in meaning.
- `tools/sim/variants_test.dart`: `savesStop` calls the new `stopApp` with a `StopState` (places `seat + 1`, so the last seat is last place, as before).
- `tools/sim/roadworks_places_test.dart` (new): six checks over `stopApp`, with a `roadworker` profile (always takes Roadworks when offered) and 4 seats at 9 Bolts and no tiles.

## Order of work

1. Refactor to `StopState` with no behaviour change. `mine.sh` was green on the refactor (the new test file did not exist yet).
2. Tests first: `roadworks_places_test.dart` written against the new `stopApp`. Red run below.
3. Behaviour change in `stop_app.dart`. `mine.sh` green.

## Red run (before the behaviour change)

```
FAIL team round: both losing seats send a Roadworks crew and the winning seats do not
PASS solo round: only the fourth place sends a Roadworks crew
FAIL draw: every seat places 1, so no seat sends a Roadworks crew
PASS kids night: a team round sends no Roadworks crew
PASS gated loser: a gate on the next tile blocks Roadworks, so only the other losing seat sends a crew
FAIL gated loser: with gateBlocksRoadworks off, the gated losing seat is offered Roadworks
```

The two PASS lines that are not about the new rule pass on the old code by coincidence. The old rule offers Roadworks only to `order.last`, which is seat 3 in each case. The gated-loser check is therefore not evidence of the gate rule on its own; the control check (gate off, seat 1 offered) is what shows the gate is the reason seat 1 is excluded.

## Green run (after the behaviour change)

`tools/mine.sh` reports the three touched test files as OK and `dart analyze` clean. It prints failures only, so the PASS lines themselves were not printed. The expected values, computed by hand:

- (a) team round, `order [0,2,1,3]`, `places [1,2,1,2]`: lowest place 2. Crews 2, users `p1,p3`. Winners 0 and 2 are not offered.
- (b) solo, `order [0,1,2,3]`, `places [1,2,3,4]`: lowest place 4. Crews 1, users `p3`.
- (c) draw, `places [1,1,1,1]`: lowest place 1, so `roadworksOffered` is false for all. Crews 0, no users.
- (d) kids night, team round `places [1,2,1,2]`: `roadworksOffered` is false because `kidsPreset`. Crews 0, no users.
- (e) team round, `gated [false,true,false,false]`, `gateBlocksRoadworks` true: seat 1 is not offered. Crews 1, users `p3`.
- (e) control, same with `gateBlocksRoadworks` false: seat 1 is offered. Crews 2, users `p1,p3`.

Roadworks costs 0 under `RoadworksVariant.r2`, so the Bolts are unchanged by the crew; only tiles and users are the checked values.

## Checks run

- `tools/mine.sh`: run three times (red, after the import fix, after the behaviour change, and again after the comment rewrap). Final run: format, analyze and the three touched tests OK.
- `tools/sim/sim-test.sh` was **not** run. The brief named `bash tools/tests/sim-test.sh`, but the job instructions say to check with `tools/mine.sh` only, so I followed those. `mine.sh` runs the touched tests, not the whole sim suite.

## Questions

1. The sim suite (`tools/tests/sim-test.sh`) has not been run. Please run it, or confirm `mine.sh` is enough for this job.
2. The sim results change for any app-model night with a team round: a losing team now sends every seat a crew. `docs/briefs/m17/tune5/sim-results-v5.csv` and `sim-tables-v5.md` are stale until the tune5 run is repeated. I did not touch them.
3. `runStop` now has a `places` parameter, but no existing caller passes it (the default covers all current checks). The brief asked for it, so I kept it, but it is an unused path until a check uses it.

## Suggestions

- A check in `stop_app_test.dart` that a team round's losing side is offered Roadworks through `runStop` would cover the same rule from the existing test file. I put the new checks in their own file, as the brief asked.
- `StopState` keeps the caller's lists by reference, and `stopApp` mutates them. That matches the old behaviour; a doc line says so.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
sim: offer app-stop Roadworks to every lowest place, not last only

The app offers Roadworks to every player on the lowest place
(city_night.dart), so a team round's losing side can all send a
crew. The sim's stopApp offered it to order.last only.
stopApp takes a StopState bundle (order, bolts, tiles, gated, ids,
places) and offers Roadworks when a seat's place is the highest.
SaveRule.lastOnly still uses order.last; StopModel.v3 is unchanged.
roadworks_places_test.dart covers team, solo, draw, kids and gated.
```

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 f2 done: app-stop Roadworks offered by real place (StopState, roadworks_places_test.dart green). Open: sim-test.sh not run; tune5 sim-results-v5 csv/tables stale until the run is repeated.

## Delete

- none
