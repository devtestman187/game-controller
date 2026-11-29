# Wave 3 review: map3 g2 (city_gate.dart, its test, the palette fills)

## Summary

Verdict: **needs Claude**. Counts: 3 must, 4 should, 7 could.
- The three tests now pass (I ran them: 3 of 3), so the failure is hidden, not gone.
- Must 1: the marker covers a token head on the centre line (Cog Hill tile index 1, (3,3)) when the gate is on tile index 3 (4,4). Arithmetic from `city_grid.dart:36,39,153` and `city_gate.dart:50`.
- Must 2: the token check was narrowed to the gate's tile and the one before it (`city_gate_test.dart:75`). That is the only reason the test is green, and no report or commit message records the cut.
- Must 3: bare magic numbers in `_tick` (`city_gate.dart:301`), which guidelines §2 rejects.
- The lift (75 to 115), the lower-half placement and the scope cut are design decisions made in a hand-applied commit; they are listed under Decisions and need the owner.

## Findings

- **must** packages/party_host/lib/src/city/art/city_gate.dart:50 The pill sits 115 units above a centre-line tile with no push: for the gate on (4,4) (index 3) its box is y 270 to 300 (TV, stage units), and the head of a token on (3,3) (index 1, centre (960,313), radius 30) reaches up to y 283 at x 960, so the marker covers that token → place or lift the pill so every token head on the road below the gate clears it, and test that case.
- **must** packages/party_host/test/city/art/city_gate_test.dart:75 The token check covers only tile indices `tileIndex` and `tileIndex - 1`, not every tile of the road as brief item 3 and `city-map-spec.md:66` require, which is a weakened check that lets the finding above pass → check the heads of tile indices 0 to `tileIndex` on each road, and record the scope in the report only if the owner accepts the cut.
- **must** packages/party_host/lib/src/city/art/city_gate.dart:301 `_tick` uses bare 0.5, 0.05, 0.45, 0.1, 0.4 and 0.25 (also 0.25 at line 308), which guidelines §2 rejects → name each share as a documented constant with its reason, as `_barLiftShare` does.
- **should** packages/party_host/lib/src/city/art/city_gate.dart:130 The doc says "The pill never covers a token", which the code does not guarantee (see the first must) → reword to what is guaranteed, once the first must is fixed.
- **should** packages/party_host/test/city/art/city_gate_test.dart:127 The marker test asserts only that the centre pixel is not the backdrop, so a wrong fill colour passes → assert the pixel equals `CityPalette.gateClosedFill` or `gateOpenFill` inside the pill's left padding, for each state.
- **should** packages/party_host/test/city/art/city_gate_test.dart:46 Review rule A6 requires the menu look as well as the TV look and the test builds only the TV look → run the paint tests under the menu look too (all_looks helper), or state in the report why the art is not look-sized.
- **should** docs/briefs/m17/map3/g2-report.md:5 The worker report still says STOP with the geometry test red and the phone frame not green, and it omits the hand-applied lift, placement, clamp and test cut → add a section that records the hand-fix and its decisions.
- **could** packages/party_host/test/city/art/city_gate_test.dart:132 The test name runs past 120 columns → shorten it to the rule it checks, once the scope is settled.
- **could** packages/party_host/lib/src/city/art/city_gate.dart:340 The literal 12 is `cityGridSide - 1` for the 13 by 13 board, hard-coded → derive it from `cityGridSide`.
- **could** packages/party_host/lib/src/city/art/city_gate.dart:321 `_polygon` repeats the private helper already in `city_tiles.dart` and `city_props.dart` → note it in docs/code-health.md, and share one helper when the area is touched.
- **could** packages/party_host/lib/src/city/art/city_gate.dart:1 The library doc carries a job label, "(M17 map3 g2)", which is not a reason → drop the label.
- **could** packages/party_host/lib/src/city/art/city_gate.dart:47 The `_liftUnits` doc says "above the tile", but the same value lifts the pill below in the lower half (line 203) → say "from the tile, above or below it".
- **could** packages/party_host/test/city/art/city_gate_test.dart:166 The bare `0.001` tolerance → name it (for example `_edgeSlackPx`) with its reason.
- **could** packages/party_host/test/city/art/city_gate_test.dart:58 and :77 Bare `!` with no proof on the line before → use a checked value with a clear failure message.

## Decisions to confirm

1. Lift 75 to 115, the lower-half placement (`city_gate.dart:338-343`) and the clamp into the stage (`city_gate.dart:206-208`): made in the hand-applied commit 8f160846 and not recorded in any worker report or brief. Why: 75 cannot clear a token head (`g2-report.md` Q1).
2. The token scope cut (`city_gate_test.dart:74-80`): the only reason the test passes. Owner to choose: restore all road heads (the brief and spec line 66) or accept the cut and write it into the spec.
3. The open bridge draws no water tile (`city_gate.dart:104-109`): worker Q4, the brief is silent.
4. Booleans `open` and `phone`, and the 8-parameter `paintCityGateMarker` (`city_gate.dart:131-140`), break guidelines §3 and §4, but the brief named them: brief against guideline, owner to pick (worker Q2).
5. One 343-line file holds the bridge and the marker, above the guideline's about 300: a split would need a second file that the brief's allow list does not name.
6. The 12 px text floor makes the phone pill 45 units, not 42 (`city_gate.dart:183-184`): worker Q3.
7. The Bolts-strip assertion (`city_gate_test.dart:159-163`) goes beyond the brief; it is sourced from `city-map-spec.md:17`. Keep or drop.

## Could not check

- `docs/briefs/m17/map3/run-findings.md` does not exist, so there are no "passes on the old code" entries to read. `run.log` in feaeb153 records the tests-first proof as passing on the old code at 08:08:08.
- Finding 1 is arithmetic from `city_grid.dart:36,39,153` and `city_gate.dart:50`, not a rendered run. I did not compute the phone frame's overlap.
- I ran `flutter test packages/party_host/test/city/art/city_gate_test.dart`: 3 of 3 pass, with the narrowed test. The pub get it triggered changed no tracked file.
- Not run: `dart analyze` and `tools/mine.sh` (it reformats files), and the rest of party_host's tests.

## Commit message — a draft

Review wave 3 g2 gate art: findings only

Reviews map3 g2 (city_gate.dart, its test, the palette fills) against
the coding guidelines, the review rules and the brief. Changes no code.
Three must items: the marker covers a token head on a centre-line tile
two tiles back, the token test was narrowed to hide it, and bare magic
numbers sit in _tick. Decisions on lift, scope and parameters go to the owner.

## Status row

map3 g2 review (wave 3): verdict needs Claude, 3 must, 4 should, 7 could; done: the tests run green (3 of 3), the code checked against the rules. Open: the token-head overlap on a centre-line tile, the narrowed test, the magic numbers in _tick, and the owner's calls on lift, scope and parameters.

## Delete

- none
