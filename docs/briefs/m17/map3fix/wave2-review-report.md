# map3fix wave 2 review (f3, f2)

## Summary

Verdict: needs Claude
Counts: must 3, should 2, could 2
- f2's new test (c) cannot fail: it asserts the token's own tile, which the scene copies whatever the built count is, so the old fixture rule passes too.
- The f2 render fixture change has no failing test; run.log:39 logs the new file as "passes on the old code, exempt by its brief", but that exemption needed the old-rule case to fail.
- f2 brief item (a) asks for the painter's drawn centre; the test compares layout centres only, so the painter clamp is untested.
- f3 stopped with no code change; the stop is a design decision for Claude (see Decisions), not a defect.

## Findings

- **must** packages/party_host/test/city/art/city_token_tile_test.dart:84 Test (c) builds its own snapshot and asserts `tilePosition` equals the token's tile; the scene copies `token.tilePosition` whatever `tilesBuilt` is (city_scene.dart:212), so the old rule passes too → assert the scene's `builtTiles` (city_scene.dart:69) minus one equals the token's tile, which the old rule (built = tile) fails.
- **must** packages/party_host/test/city/art/city_render_test.dart:104 No test fails if the fixture reverts: the render tests assert only no exception and a non-blank image (city_render_test.dart:142,159-160), and run.log:39 records the new file as "passes on the old code, exempt by its brief" → move `_builtCountsOf` into city_art_support.dart, use it in both files, and assert `builtTiles - 1` equals the token tile on that snapshot.
- **must** packages/party_host/test/city/art/city_token_tile_test.dart:29 Brief f2 item (a) asks that the painter draws each token on the last built tile's centre; the test compares `CityLayout.tileCenter` values and never paints, so the painter clamp (city_overlay_painter.dart:122) is untested → add a check on the painted token centre, or send f2 back for that clause.
- **should** docs/briefs/m17/map3fix/f2-report.md:24 Self-check 1 says the render tests cover the token tile on every frame; they assert only no exception and a non-blank image (city_render_test.dart:142,159-160), so the claim is untrue → say the token-tile rule is covered only by city_token_tile_test.dart.
- **should** docs/briefs/m17/map3fix/f2-report.md:19 Gives the Centre Plaza as (960, 520); packages/party_host/lib/src/city/art/city_marks.dart:52 has `_plazaCentre = Offset(960, 572)` → check which constant is the Centre Plaza and correct the figure; the "60 px" claim at f2-report.md:44 depends on it.
- **could** packages/party_host/test/city/art/city_token_tile_test.dart:49 The centre equality and `isNot(nextUnbuilt)` repeat the index checks at :41 and :43, and "not the next tile" passes for any other index → keep one index check per rule, and tie the centre check to finding 3.
- **could** packages/party_host/test/city/art/city_render_test.dart:107 `tilesOnRoad` holds a built count, not a tile count → rename it `builtOnRoad`.

## Decisions to confirm

- f3 stop (docs/briefs/m17/map3fix/f3-report.md:3-5): brief 2A ("just above the fountain") and "never over a token head" cannot both hold for a 200-wide pill. Claude picks: a pill about 260 units up, or a pill that covers tokens that are drawn above it. The head offset (27) and radius (30) match city_character.dart:7 and city_overlay_painter.dart:34.
- f2 target (f2-report.md:44, question 3): the test uses each road's own Plaza tile, not the Centre Plaza; brief line 52 says "inside the Plaza". Confirm.
- f2 painter check (f2-report.md:42-43): accepted as layout-level. That waives the brief's painter clause; it overlaps finding 3, so Claude should decide.
- f2 gate fixture (city_render_test.dart:84-88, built count at :94-108): tokens are unchanged, but the built count moves from tileIndex-1 to tileIndex+1, so the gate tile is drawn as built. Confirm this is the intended gate picture, since a gate blocks the next tile.

## Could not check

- f3 geometry: city_grid.dart was not read; only the head-centre list for two cells was rechecked against the stated formula.
- The Bolts figures in city_token_tile_test.dart:12 (p1 10, p2 6) were not checked against the stub rounds; I did not run the tests.
- f2-report.md:7 "11 tests OK": no matching mine.sh output is in run.log.
- Whether `plazaCenter` is `_plazaCentre` (finding 5) was not confirmed by reading its definition.
- The brief says "nothing else", but the task asks for three closing sections; the three are added below.

## Commit message

none (review, no change)

## Status row

wave2 review: f3 stopped (owner decision on 2A open); f2 needs fixes: the token-tile test (c) cannot fail, the render fixture has no failing test, and the painter clause is missing.

## Delete

- none
