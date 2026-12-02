# t2a report: sim stop strategies and seat mixes

Update (f3): stop_app.dart was added to allow: in the briefs (commits b6bc2fdc and a746d349) and the wiring is done; the Blocked text below is the state at the time.

## Summary

- Done: `Strategy` (buildAtOnce, saveFirst, mixed), `chooseStopStrategy`, `strategiesFor` with the five mixes, `isSeatMix`, `strategyMixNames`, and `NightConfig.strategies` (kept by `withRules`).
- Done: `tools/sim/strategies_test.dart`, a new plain-Dart script with 25 checks; 24 pass and check (g) fails.
- Not done: the app-stop wiring. The `StopModel.app` path calls `stopApp` in `tools/sim/stop_app.dart:41`, which picks the choice with `profiles[player].chooseLastPlace`. That file is not in `allow:`, so `chooseStopStrategy` is not called there and `NightConfig.strategies` has no effect yet (see Blocked).
- Consequence: check (g) "saveFirst holds more Bolts after stop 1" FAILS. With no wiring, both nights run identical code, so the totals are equal and `savedBolts > builtBolts` is false.
- Decisions:
  - `dart format` is refused, so formatting used `tools/fmt.sh` on the three files.
  - The strategy definitions are the sim's own assumption, written in the doc of `strategies.dart`, as the brief asks.
  - Mixed seats (seat2, seat3) and kids use the brief's mixes only; no new bots or numbers.
  - `chooseStopStrategy` keeps the brief's seven-parameter signature (see Questions).

## Quoted old definitions (reused, not copied)

From `tools/sim/bots.dart`: adultBot skill 0.6, noise 0.8, save 40%, Roadworks 50%, no pick 10%; childBot skill 0, noise 1.4, save 10%, Roadworks 10%, no pick 30%. From `tools/sim/sim_cell.dart`: adult = all adultBot, mixed = even seats adultBot and odd seats childBot, kids = all childBot (kidsPreset in the rules); players 2-8.

## Red run (before `strategies.dart` existed)

`bash tools/tests/sim-test.sh` exited 1 with the existing suites all PASS and the new file failing to compile:

```
tools/sim/strategies_test.dart:12:8: Error: Error when reading 'tools/sim/strategies.dart': The system cannot find the file specified
tools/sim/strategies_test.dart:63:3: Error: Type 'Strategy' not found.
tools/sim/strategies_test.dart:109:5: Error: Method not found: 'strategiesFor'.
```

## Checks after the change

- `bash tools/tests/sim-test.sh`: every existing suite PASS. `tools/sim/strategies_test.dart` runs these checks:
  - `mix allBuild` / `allSave` / `allMixed`: PASS.
  - `mix seat2`: `[buildAtOnce, saveFirst, buildAtOnce, saveFirst, buildAtOnce]` for 5 seats, PASS.
  - `mix seat3`: `[buildAtOnce, saveFirst, mixed, buildAtOnce, saveFirst]` for 5 seats, PASS.
  - `only seat2 and seat3 are seat mixes`: PASS. `strategyMixNames lists all five mixes`: PASS.
  - buildAtOnce builds with `bolts = tileCost` = 3 over 200 seeds, PASS. Saves when `canBuild` is false, PASS.
  - saveFirst saves at `bolts = buildCap * tileCost - 1` = 8, PASS. Builds at 9 = 3 * 3, PASS.
  - mixed matches `BotProfile.chooseLastPlace` on every seed (200) × profile (adult, child, always-save, never-save) × canBuild × roadworks: PASS. saveChance 1 always saves, PASS. saveChance 0 never saves, PASS.
  - Roadworks: all three strategies take it when offered and the roll passes, never when not offered, never when the roll fails: 9 PASS.
  - (f) no strategies equals allMixed over 50 seeds, mixed population, app model: PASS. This passes because the strategies are not wired yet, so it holds trivially.
  - (g) `saveFirst nights hold more Bolts after stop 1 than buildAtOnce nights, over 200 seeds`: FAIL (see Blocked).
- `tools/fmt.sh` on the three files: formatted (2 changed).
- `dart analyze tools/sim`: No issues found.
- `tools/mine.sh`: FAILED, 1 check (the (g) check above). The format step formatted 3 files.

## Self-check (docs/review-rules.md part A)

1. Host setups: not applicable (sim only).
2. Kept state: none; `strategies` is a config field, null by default.
3. Combination with pause, away, Get ready, drops, results, leaving: not applicable.
4. Stayed in the allowed files: yes, see Files.
5. Stopped rather than overstepped: the stop_app.dart wiring (see Blocked).
6. Looks: not applicable.

## Files

- `tools/sim/strategies.dart` (new): `enum Strategy`, `strategyMixNames`, `strategiesFor`, `isSeatMix`, `chooseStopStrategy`. The draw order matches `BotProfile.chooseLastPlace`: Roadworks roll first when available, then one draw only for mixed.
- `tools/sim/strategies_test.dart` (new): 25 checks (7 mixes, 2 buildAtOnce, 2 saveFirst, 3 mixed, 9 Roadworks, 1 night, 1 Bolts); plain script run by sim-test.sh.
- `tools/sim/night_sim.dart`: imports `strategies.dart`; `NightConfig` gets `this.strategies` (null by default) and `withRules` keeps it. No other change; the app-stop branch is unchanged.

## Blocked

- `tools/sim/stop_app.dart` is not in `allow:`. Wiring needs a `strategies` parameter (or `List<Strategy>?`) on `stopApp`, and at its line 41 `strategies == null ? profiles[player].chooseLastPlace(...) : chooseStopStrategy(strategies[player], profiles[player], random, canBuild: ..., roadworksAvailable: ..., bolts: bolts[player], rules: rules)`. `night_sim.dart:352` would then pass `config.strategies`. I did not edit that file.
- Until that change lands, check (g) stays FAIL and `mine.sh` FAILS. Either the brief's allow-list gets `tools/sim/stop_app.dart` added, or check (g) is moved to the next job.

## Questions

1. Allow `tools/sim/stop_app.dart` for the app-stop wiring (the blocker above), or move the wiring to the next job?
2. `chooseStopStrategy` takes seven parameters. The coding guidelines say at most five, beyond that a value object. The brief fixes the signature, so I kept it. Should I wrap `canBuild`, `roadworksAvailable`, `bolts` and `rules` in a value object?
3. saveFirst saves while `bolts < buildCap * tileCost`, even when fewer tiles are left than `buildCap`. A player near the end of the road may save until the total is reached, or never. Should the threshold be `min(tilesLeft, buildCap) * tileCost`? The brief says "a full Build (buildCap tiles at tileCost)", so I kept it.
4. `NightConfig` does not check that `strategies` has one entry per profile. Add an assertion or a check in the wiring job?

## Hand-over

- Changed: `tools/sim/strategies.dart` (new), `tools/sim/strategies_test.dart` (new), `tools/sim/night_sim.dart` (NightConfig field), this report.
- Open: the app-stop wiring in `tools/sim/stop_app.dart` (Blocked); check (g) fails until it lands.
- Strategy definitions are the sim's assumption, not a measured value.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

sim: add stop strategies and seat mixes for tune5 t2a

Adds Strategy (buildAtOnce, saveFirst, mixed) with chooseStopStrategy,
the five seat mixes (allBuild, allSave, allMixed, seat2, seat3) and
NightConfig.strategies. The strategy definitions are the study's
assumption. mixed reuses the old bot rule, so the draws match
chooseLastPlace. The app-stop wiring in stop_app.dart is not in this
change, so check (g) (saveFirst holds more Bolts after stop 1) fails
until it lands.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 t2a: strategies and seat mixes done (new strategies.dart, 25-check strategies_test.dart, NightConfig.strategies); open: app-stop wiring in stop_app.dart (not in allow), so check (g) fails until it lands.

## Delete

- none
