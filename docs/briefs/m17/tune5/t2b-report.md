# tune5 t2b report: study variants V0, V1, V2, V4, V5, B

Update (f3): stop_app.dart was added to allow: in the briefs (commits b6bc2fdc and a746d349) and the wiring is done; the Blocked text below is the state at the time.

## Summary

STATUS: stopped. The save effect of the app's stop lives in `tools/sim/stop_app.dart`, which is not in this job's `allow:`.
The rule and variant code is done and the tests are written; the two save checks that need stop_app.dart stay red.

- Done: the `SaveRule` enum and `SimRules.saveRule` (kept by `copyWith`; `forNight` takes the default `everyone`).
- Done: `tools/sim/variants.dart` with `StudyVariant`, `variantNames` and `variantRules`.
- Done: `tools/sim/variants_test.dart`, written first. 11 checks; 9 pass, 2 fail (the blocked ones below).
- Not done: the save effect for `SaveRule.lastOnly` and `SaveRule.unaffordableOnly` in the app stop. Under `everyone`
  nothing changes, so V0 and V1 stay right.
- `tools/sim/night_sim.dart` is unchanged: its app path (lines 357-370) only calls `stopApp`, so no save code is there.

## Decisions

- Tests first: `variants_test.dart` was run before any code existed; it did not compile (`SaveRule` and `saveRule` missing).
- The (g) checks call `stopApp` directly with an all-saver table, not a whole night. Expected values are fixed, not drawn.
- V1 is `saveBonus` minus 1 (a save gives 1 Bolt). I read the owner's "Save +1" as the bonus amount, as in "Save +2" for V2.
- V5 changes both `tileCost` and `tileCostLargeNight` by +1, so a re-priced copy stays consistent when `forPlayers` runs again.
- `variantRules` copies `CityRules` through a private `_cityCopy` that calls the constructor with every field.
- `SimRules.forNight` is unchanged. Its default `saveRule` is `everyone`, so it needed no edit.

## Blocked

- `tools/sim/stop_app.dart`, lines 71-72 (`case LastPlaceChoice.save: bolts[player] += city.saveBonus;`), must read `rules.saveRule`.
  That file is not in `allow:`, so I did not edit it. The brief's note said the stop path is in `stop_app.dart` (as commit
  b6bc2fdc did for t2a). Suggested change, once allowed:
  - `SaveRule.everyone`: as now.
  - `SaveRule.lastOnly`: bonus only when `player == last`.
  - `SaveRule.unaffordableOnly`: bonus only when `bolts[player] < city.tileCost`, read before any change at that stop.
  - A saver without the bonus still counts as saving (no Build).
- The brief's "night_sim.dart (StopModel.app path only)" item has no save code to change; the save is in `stopApp`.

## Hand-over

Next job: add `tools/sim/stop_app.dart` to `allow:`, apply the change above, then rerun `bash tools/tests/sim-test.sh`.
The two checks named "V2 app stop" and "B app stop" should then pass with no other change.

## Tests and checks

- Red run (before the code): `bash tools/tests/sim-test.sh` failed on `variants_test.dart` with compile errors:
  `Error: 'SaveRule' isn't a type.`, `Undefined name 'SaveRule'.`, `The getter 'saveRule' isn't defined for the type 'SimRules'.`
- Last run of `bash tools/tests/sim-test.sh`: all sim files pass except `variants_test.dart`. Its FAIL lines are:
  - `FAIL V2 app stop: ... 0,3,0,5 -> 2,3,2,5`. Current result: `2,5,2,7` (saves everyone, as the app does).
  - `FAIL B app stop: ... 0,3,0,5 -> 0,3,0,7`. Current result: `2,5,2,7`.
- `tools/mine.sh`: formats the touched files (it reformatted `variants.dart` and `variants_test.dart`), analyzes them, and
  runs `variants_test.dart`. Result: `FAILED: 1 check(s) failed`, which is the same two V2/B checks.
- `dart analyze`: `tools/mine.sh` reported no analyze failure; its only FAILED line is the test.

Computed expectations (4 seats, bolts 0,3,0,5, last seat 3; tileCost 3, saveBonus 2):

| Variant | Expected after the save stop | Result now |
|---|---|---|
| V0 | 2,5,2,7 | pass |
| V1 | 1,4,1,6 | pass |
| V2 | 2,3,2,5 (seats 0 and 2 hold under 3; seat 1 holds 3 and saves with no bonus) | fail |
| B | 0,3,0,7 (only last place gains 2) | fail |

Other computed values:
- (a) for 2 to 8 players, V0 changes no rule field against `SimRules.forNight`, and the save rule is `everyone`.
- (b) V1 changes only `saveBonus`: 2 becomes 1.
- (c) V2 changes only `saveRule`, to `unaffordableOnly`.
- (d) V4 changes only `roadLength` at 5 to 8 players (6 becomes 7); no change at 2 to 4 players.
- (e) V5 changes `tileCost` and `tileCostLargeNight` at 5 to 8 players (2 becomes 3); small nights unchanged.
- (f) B changes only `saveRule`, to `lastOnly`.
- (h) v3 nights, 50 seeds, `saver` and `mixed` profiles: the same result under every save rule. PASS.

Self-check (docs/review-rules.md part A):
1. Host setups: N/A, a sim job. The only host-like path is the sim's own stop (`variants_test.dart`, V0 app stop).
2. Kept state: the save rule has no lifecycle; its default is `everyone` (`sim_rules.dart`, `SimRules` constructor).
3. Combinations: N/A. The save rule only alters `stopApp`'s Save branch; roadworks and gates are not touched.
4. Stayed in the folder and inside `allow:`: yes, except that the save effect needs `stop_app.dart` (blocked above).
5. Stop rather than overstep: stopped at `stop_app.dart`, and named it.
6. Looks: N/A.

## Questions

1. Should `tools/sim/stop_app.dart` be added to `allow:` so the save rule can reach the app stop? This is the only open item.
2. Under `StopModel.v3` (the default) the save rule is ignored, so V1, V2 and B give the same nights as V0 there.
   If the study reports v3 numbers, V2 and B would silently equal V0. Should the study run only under `StopModel.app`?
3. "Save +1" for V1 is read as a bonus of 1 Bolt. Please confirm that is the owner's meaning.

## Suggestions

- In `tools/sim/stop_app.dart`, have the save rule read from `SimRules` in one helper (one function, three cases), so the
  v3 path and the app path cannot drift apart.
- Give `variantNames` a test (the five labels, in order) if the report generator starts to depend on it.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

sim: add the save rule and study variants V0, V1, V2, V4, V5 and B

Adds SaveRule (everyone, lastOnly, unaffordableOnly) to SimRules and StudyVariant with variantRules, which
changes only the field each variant names. variants_test.dart checks the variants and the v3 stop under every
save rule. The app stop still gives the save bonus to everyone: stop_app.dart is not yet allowed to read the
save rule, so the V2 and B app-stop checks stay red until it is.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 t2b: save rule, variants V0/V1/V2/V4/V5/B and their checks are in; V2 and B app-stop saves wait on tools/sim/stop_app.dart (not in allow).

## Delete

- none
