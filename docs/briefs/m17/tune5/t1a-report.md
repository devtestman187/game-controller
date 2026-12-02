# tune5 t1a report: sim stop model "app"

Status: done. `tools/mine.sh` is green (format, analyze, `tools/sim/stop_app_test.dart`).

## Files changed

- `tools/sim/stop_model.dart` (new): `enum StopModel { v3, app }` with doc comments.
- `tools/sim/stop_app.dart` (new): top-level `int stopApp({...})` (the app's stop: every player in seat order draws
  Build, Save or Roadworks; returns the crews laid), with three private helpers: `_canBuildAtStop`, `_gateOpenCost`,
  `_buildAtStop`.
- `tools/sim/stop_app_test.dart` (new): plain script, `check()` as in `night_sim_test.dart`. Written before the code.
- `tools/sim/night_sim.dart` (edited): two imports; `NightConfig.stopModel` (`this.stopModel = StopModel.v3`, kept by
  `withRules`); `_Night.stop` starts with a dispatch to `stopApp` when `config.stopModel == StopModel.app`
  (adds the crews to `roadworksCrews`, then returns). The v3 code below the dispatch is unchanged, byte for byte.

No file under `packages/` changed. `rules.dart`, `champion.dart` and `stop_controller.dart` are read-only here.

## Checks

`tools/mine.sh`: OK, 4 files formatted, 1 package analyzed, 1 package tested, `stop_app_test.dart` OK. I did not run a
separate red run; the runner's churn revert does that.

Values computed for the expectations (shipping `CityRules.standard` with `tileCost` 3: roadLength 6, buildCap 3,
saveBonus 2; r2 Roadworks, free):

- (a) app, 4 players, `saver` (saveChance 1), bolts [4,4,4,4], tiles [0,0,0,0] → bolts [6,6,6,6], tiles [0,0,0,0].
- (b) app, `builder`, bolts [9,100,100], tiles [0,0,5] → tiles [3,3,6] (p0: 9 pays 3 tiles; p1: capped at buildCap 3;
  p2: capped at 1 tile left), bolts [0,91,97].
- (c) app, 3 `roadworker`s, bolts [9,9,9], tiles [0,0,0], last = p2 → tiles [3,3,1], bolts [0,0,9], crews 1, users {p2}.
  p2 gets one free tile and no Build; p0 and p1 build 3 each and never use Roadworks.
- (d) kids, 3 `roadworker`s, bolts [9,9,9] → crews 0, no users, tiles [3,3,3]. A whole 5-game kids app night
  (`simulateNight`, 4 `roadworker`s) places no gate (`gatesReceived` all 0) and lays no crew.
- (e) gated p0 with bolts 3, builder → gate opened, gate flag false, bolts [0,2], tiles [0,0]. p1 (bolts 0) saves to 2.
- (f) builder with bolts 2 (< tileCost 3) → saves: bolts 4, tiles 0.
- (g) default `NightConfig` has `stopModel == StopModel.v3`; for seeds 1 to 50 its `NightResult` (tiles after each
  game, bolts, crews, Roadworks users, gates, champions) equals the explicit `StopModel.v3` config. Check passes.

Self-check (R part A):

1. Host setups: the stop is a pure sim function; the setups are the sim's own bots, not app hosts. Covered by (a)–(g).
2. State start and end: each stop starts from the current bolts, tiles and gates and ends with them updated. With
   nothing to do (no tile left, no Bolts) the player saves (f).
3. Combinations: gate before the stop (kept, see the `placeGate` call in `simulateNight`); gate and Roadworks (e,
   via `gateBlocksRoadworks`); kids (d); Roadworks only for the last place (c).
4. Folder and allow list: only the seven allowed paths changed.
5. Stops: none.
6. Looks: no UI.

## Questions

1. **Parameter count.** The brief's `stopApp` signature has 9 named parameters; the coding rule is at most 5 beyond which a
   value object is needed. I followed the brief's signature. Say if you want a value object (e.g. a `StopLedger` for
   bolts, tiles, gated, ids and roadworksUsers).
2. **Roadworks price.** The app's Roadworks is free, and so is the shipping variant r2. I kept the variant's price
   (`variant.cost`, the same as v3) so that r1 (1 Bolt) still works under this model. With r2 the price is 0, so the
   default is unaffected. Also, Roadworks needs `bolts >= variant.cost`, as v3 does.
3. **Gate price.** The gate opening costs one tile's Bolts only when `SimRules.gateOpeningCostsBolts` is on (default on),
   as in v3. That is the brief's "costs tileCost" with the flag respected.
4. **Gate blocks Roadworks.** `stopApp` passes `nextTileGated: gated[p] && rules.gateBlocksRoadworks`, the same as v3. The
   brief wrote `nextTileGated: gated[p]`; the two agree under the defaults.
5. **Dispatch length.** The brief asked for a 3-line dispatch; with nine named arguments it is 12 lines. The v3 path is
   unchanged.
6. **Stale comment.** The doc comment on `_Night.stop` still says "Only the last place chooses"; that is true for v3 only.
   I did not edit it (outside the brief's scope). Suggest a one-line note.
7. **Roadworks users under the app.** A player who is tied for last is not handled, as in v3 (the app's tie rule is not
   modelled). Suggested for a later job.

## Commit message — a draft

sim: add the app's stop model (StopModel.app) beside v3

Every player chooses Build, Save or Roadworks at every stop, as stop_controller.dart does; Roadworks goes to the last
place only, on its own road, with no Build that stop. The v3 stop stays the default and unchanged, and its tests stay
green. New tests in tools/sim/stop_app_test.dart cover the app stop's rules and check that the default night matches v3
over 50 seeds. No rule or price changed.

## Status row

tune5 t1a: done. The simulator has the app's stop (`StopModel.app`) beside v3 (default); checks green. Open: the
parameter-count question (brief signature has 9 parameters), the stale `_Night.stop` comment, and the tie-for-last rule
(not modelled).

## Delete

- none
