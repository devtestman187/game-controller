# t2c report: the sim records the Plaza arrival stop, the V3 ranking and the broke stops

## Summary

- Done: the sim now records, per night, the stop at which each player's road first became complete (`arrivalStop`), the V3 champions (`championsV3`, from the new `rankPlazaFirst`) and the stops at which each player was short of a tile price (`brokeStops`). V0 (`rankFinal`, `champions`) still decides the night; no existing value changed.
- Helper check (quoted as asked): the app records no arrival order or time. `packages/party_host/lib/src/city/city_night.dart:297` passes only `plazaDistance` (tiles left) and `bolts` to the champion chain, and the final `reachedPlaza` flag is all it keeps. The sim records only `firstPlazaGame` (the game number, not the player). So this job records the arrival stop per player in the sim. `stop_app.dart` and `packages/` were not edited.
- Tests: new `tools/sim/arrival_test.dart`, written first (red run below). 16 checks, all PASS after the change.
- `bash tools/tests/sim-test.sh`: 0 lines starting `FAIL` after the change.
- `dart analyze tools/sim/night_sim.dart tools/sim/arrival_test.dart`: No issues found.
- `tools/mine.sh`: `RESULT: ok` (format, analyze, touched test `tools/sim/arrival_test.dart` OK).

## Files changed

- `tools/sim/arrival_test.dart` (new): the checks of items (a) to (e) below, as plain Dart with `check()` in the `stop_app_test.dart` style.
- `tools/sim/night_sim.dart`: `NightResult` gets three required fields, `arrivalStop` (`List<int?>`), `championsV3` (`Set<String>`) and `brokeStops` (`List<int>`), each documented. `simulateNight` records the arrival stop after each stop (after the gate, so the stop that completes the road counts) and copies `night.bolts` just before `night.stop(order)` to count broke stops. New top-level `typedef PlazaStanding` and `rankPlazaFirst` (sorted by earlier arrival first, null last, then more tiles, then more Bolts; shared places as in `rankFinal`), with `_comparePlazaFirst`.
- `tools/sim/night_sim_test.dart`, `sim_report_test.dart`, `run_sim_v3_test.dart`, `sim_final_test.dart`: not changed. A search of `tools/sim` found no test that constructs `NightResult` directly, so no test needed the new required fields.

## Red run (before the code, from `bash tools/tests/sim-test.sh`)

```
tools/sim/arrival_test.dart:91:5: Error: Method not found: 'rankPlazaFirst'.
tools/sim/arrival_test.dart:71:15: Error: The getter 'arrivalStop' isn't defined for the type 'NightResult'.
tools/sim/arrival_test.dart:163:15: Error: The getter 'championsV3' isn't defined for the type 'NightResult'.
tools/sim/arrival_test.dart:200:15: Error: The getter 'brokeStops' isn't defined for the type 'NightResult'.
FAIL tools/sim/arrival_test.dart
```

## Test lines (green, after the change)

```
PASS arrival: each arrivalStop is the first game whose stop completes the road, or null (300 seeds)
PASS arrival: the earliest arrivalStop equals firstPlazaGame, and both are null with no arrival (300 seeds)
INFO nights with a Plaza arrival: 300 of 300
PASS rankPlazaFirst: an earlier arrival ranks above a later one with more Bolts
PASS rankPlazaFirst: the same arrival stop falls through to Bolts
PASS rankPlazaFirst: the same arrival stop falls through to distance before Bolts
PASS rankPlazaFirst: players who never arrived rank by distance, then Bolts
PASS rankPlazaFirst: an arrival ranks above a player who never arrived
PASS rankPlazaFirst: players tied on all three share a place (1, 1, 3)
PASS V3: championsV3 and champions are both non-empty on every night (300 seeds)
PASS V3: championsV3 is the place-1 set of rankPlazaFirst over arrivals, tiles and Bolts
PASS V3: championsV3 equals champions on every night where one player alone has the longest road (300 seeds)
PASS V3: championsV3 differs from champions on some night (300 seeds, 6 adults)
INFO nights where championsV3 differs from champions: 142 of 300 (6 adults)
INFO nights where one player alone has the longest road: 0 of 300 (6 adults)
PASS broke: brokeStops has one count per player, each from 0 to the games (300 seeds)
PASS broke: some player is short of a tile price at some stop with tileCost 3 (300 seeds)
INFO broke stops over 300 nights of 4 adults: 1344
PASS existing: champions are the rankFinal place-1 ids, v3 (50 seeds)
PASS existing: champions are the rankFinal place-1 ids, app (50 seeds)
PASS tools/sim/arrival_test.dart
```

Values computed for the expectations: the rankPlazaFirst hand cases are fixed inputs (for example `late` arrival 3, 9 Bolts against `early` arrival 2, 0 Bolts gives `early` place 1). The 1344 broke stops are the sum over 300 nights of 4 adults, 5 games each (1500 stops), with `tileCost` 3.

## Self-check (review-rules part A)

1. Host setups: N/A, a sim tool with no host or phone surface.
2. Kept state: none kept across nights; the arrival and broke counts are built per night from zero and returned in `NightResult`. Covered by the arrival checks (null when no arrival).
3. Combinations: the V3 tie chain only reorders players who reached the Plaza; V0 is unchanged. Covered by the existing-fields check (`existing: champions are the rankFinal place-1 ids`, both stop models).
4. Folder and allow list: only the files above.
5. Stopped rather than overstepped: see Questions 1 and 2.
6. Looks: N/A, no UI.

## Decisions

- The arrival stop is recorded after the stop's gate and Builds, so the stop that completes the road is the arrival.
- `brokeStops` counts a stop when the copied Bolts (after the game's placement Bolts, before the stop's Save or Build) are below `city.tileCost`.
- `typedef PlazaStanding` names the record type, so the signature reads cleanly. `rankPlazaFirst` is public as asked.
- The `tileCost 0` check for brokeStops was dropped (see Questions 3).

## Hand-over

The sim records the arrival stop, `championsV3` and `brokeStops`. V0 still decides. 142 of 300 six-adult nights give a different V3 champion set from V0, which means the tie chain changes the champion in about 47% of those nights. Nothing in `packages/` changed.

## Questions

1. `night_sim.dart` is now 527 lines (438 before). That is above the 400-line hard limit, and the file is outside `lib/`. Splitting it (for example moving `rankPlazaFirst` into its own file) needs a new file, which is not in the allow list, so I did not split it. Please say whether to split it in a follow-up job.
2. No night had one player alone on the longest road (0 of 300, 6 adults), so the equality check "championsV3 equals champions when one player alone has the longest road" passes but is vacuous here. I did not measure why ties at the top are this common. It is worth a look before the V3 numbers are used.
3. `tileCost 0` cannot be used to test "a player who always holds enough": `tilesToBuy` divides by `tileCost` (`packages/party_host/lib/src/city/rules.dart:205`), which throws `IntegerDivisionByZeroException`. That was the first run of this check; I dropped it. The rule "0 for a player who always holds enough" is covered only by the range check, not by a direct zero case. A fix would be in `rules.dart`, which is outside this job.
4. Suggestion: the 142 of 300 difference is a useful number for the owner to see next to the V0 numbers.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

sim: record the Plaza arrival stop, the V3 ranking and broke stops

The app keeps no arrival order, so the sim now records the stop at which
each player's road first became complete. From that it ranks the nights
with the V3 tie chain (earlier arrival, then distance, then Bolts) into
championsV3, and counts the stops at which a player held fewer Bolts than
one tile costs (brokeStops). V0 (rankFinal) still decides the night.
New tests in tools/sim/arrival_test.dart were red before the change.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 t2c: sim records the Plaza arrival stop, championsV3 (142 of 300 six-adult nights differ from V0) and brokeStops; open: night_sim.dart is 527 lines (over 400), no lone-leader night to test the equality, tileCost 0 unusable in tests.

## Delete

- none
