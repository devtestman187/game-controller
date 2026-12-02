# tune5 t3a report: per-cell study statistics and the CSV row

## Summary

- Added `tools/sim/v5_stats.dart`: `V5Cell`, `V5Stats`, `runV5Cell`, `v5RowId`, `v5CsvHeader`, `v5CsvRow`, and a public
  `V5Tally` that counts the nights (see Decisions).
- Added `tools/sim/v5_stats_test.dart`: 23 checks, plain Dart script, all PASS.
- Red run first: `FAIL tools/sim/v5_stats_test.dart` (compile error: `runV5Cell`, `V5Cell`, `v5CsvRow`, `v5RowId`,
  `V5Tally` not found), before the library existed.
- `tools/mine.sh`: format, analyze and the touched test all OK after one fix (a redundant `sim_cell.dart` import).
- Nothing under `packages/` or the night model changed; no runner, no tables (t3b).

## Decisions

- `V5Tally` is public and not in the brief's change list. The known-night checks (c) feed hand-built `NightResult`s to it;
  without a public tally they could only run through full cells, which cannot show the exact definitions.
- Night player ids are `p<seat>` (night_sim.dart `ids`), so the seat of a champion is parsed from its id.
- `boltsDecide`: the night has one V0 champion and at least one other player with the same Plaza reach (a Plaza arrival
  or none) and the same tiles as that champion. Bolts then pick the champion.
- `v3Differs` and `sharedCrowns` are shares of nights (0..1), like the other metrics. `sharedCrowns` = nights with 2+
  champions.
- `championPlaza` = share of nights with `leaderReachedPlaza`. `playersAtPlaza` = mean count of players with a Plaza
  arrival (`arrivalStop` non-null) at the end.
- `tilesPerStop`: mean over nights of the tiles built by all players after each game (a sum over players).
- `winShare`: each champion's crown is split 1/(number of champions) and credited to its seat's strategy, averaged over
  nights. All three strategies are always present in the map (absent = 0) for a seat mix; the map is null otherwise.
- `brokeRate`: total broke stops over (players x games) summed per night, so it equals the brief's
  total / (nights x players x games) for a fixed cell.
- CSV names: snake_case with `_rate` for shares; strategy columns in the order build, save, mixed; `-` for null.
- `csvDecimalPlaces` is reused from sim_report.dart; no rule numbers copied (`CityRules.standard.nightGames`).

## Checks

Red run (before the library existed), from `bash tools/tests/sim-test.sh`:

```
FAIL tools/sim/v5_stats_test.dart
```

(output: `Error: Method not found: 'runV5Cell'` and similar compile errors)

Green run after the change, `bash tools/tests/sim-test.sh | tail -n 32`: all v5 check lines PASS, then
`PASS tools/sim/v5_stats_test.dart`; the tail's other sim test files also PASS. I did not read the whole runner output
line by line; `tools/mine.sh` (which ran the touched test alone) reported OK.

Known-night values (4 hand-built nights, 3 players, 5 games, seat3 mix):

| metric | expected | computed |
| --- | --- | --- |
| championPlaza | 3/4 | 0.75 |
| playersAtPlaza | (2+2+1+0)/4 | 1.25 |
| spread | (6+6+8+5)/4 | 6.25 |
| boltsDecide | nights A, D / 4 | 0.5 |
| v3Differs | night B / 4 | 0.25 |
| sharedCrowns | night B / 4 | 0.25 |
| brokeRate | (3+1+0+15)/(4x3x5) | 19/60 |
| tilesPerStop last | (24+24+15+13)/4 | 19.0 |
| winShare build / save / mixed | 1.5/4, 2/4, 0.5/4 | 0.375 / 0.5 / 0.125 (sum 1) |
| seats build / save / mixed | one each | 1 / 1 / 1 |

Run cell (seat2, 4 players, 60 nights): the three shares sum to 1 within 0.001; `winShare[mixed]` = 0; seats 2 / 2 / 0.

CSV header (from `v5CsvHeader`):

```
row_id,variant,players,population,mix,nights,seed,team_chance,champion_plaza_rate,players_at_plaza,tile_spread,bolts_decide_rate,v3_differs_rate,shared_crown_rate,broke_rate,team_rounds_per_night,win_build,win_save,win_mixed,seats_build,seats_save,seats_mixed,tiles_stop1,tiles_stop2,tiles_stop3,tiles_stop4,tiles_stop5
```

Note: the header column names differ from the brief's shorthand (`spread`, `boltsDecide`, ...): I used snake_case names with
`_rate` for shares. The brief's names are the metric field names, which are kept.

## Self-check (docs/review-rules.md part A)

1. Host setups: n/a, a sim tool with no host UI. The nights run the app stop only (`StopModel.app`).
2. Kept state: `V5Tally` starts empty and holds one cell's sums; `runV5Cell` throws for 0 nights (no empty stats).
3. Combinations: n/a (no pause menu, host, or link in a sim).
4. Folder and allow: changed only `tools/sim/v5_stats.dart`, `tools/sim/v5_stats_test.dart`, this report.
5. Stop rather than overstep: nothing stopped.
6. Looks: n/a, no UI.

## Questions

1. `boltsDecide`: is "tie on Plaza reached and on tiles, one champion" the intended reading of "tie on Plaza reached and
   tiles at the top"? Other readings (e.g. a tie among all players at the top tiles only) would count more nights.
2. `tilesPerStop` "tiles on the map per stop": the sum over all players (my reading) or per player?
3. `sharedCrowns` as a share of nights (my reading) or a count?

## Suggestions

- If t3b needs the per-night definitions beyond these, the `V5Tally` is the place to add them; keep it out of the CSV.

## Hand-over

- Files: `tools/sim/v5_stats.dart` (new), `tools/sim/v5_stats_test.dart` (new), this report (new).
- Not done (t3b): runner, tables, study CSV output.
- Open: the three questions above.

## Commit message — a draft

tune5: per-cell study statistics and the CSV row (t3a)

Add tools/sim/v5_stats.dart: one study cell (variant, players, population, seat mix,
nights) played with the app's stop, with the metrics of the study (Plaza champion
share, players at the Plaza, tile spread, Bolts-decide and V3-differs shares, shared
crowns, strategy win shares and seat counts for seat mixes, broke rate, tiles per
stop, team rounds). V5Tally counts the nights; v5CsvHeader and v5CsvRow write one
row per cell with '-' for strategy columns of a one-strategy mix.
Add tools/sim/v5_stats_test.dart: known-night definitions, a run cell's ranges, the
seat-mix shares, and the row id. Red before the library existed, all PASS after.

## Status row

tune5 t3a: per-cell study statistics, CSV header and row, and their tests are done and pass; open: the runner and tables (t3b) and the three definition questions.

## Delete

- none
