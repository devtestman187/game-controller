# map3fix f2 report: tokens stand on the last built tile in the renders

## Summary

- Diagnosis confirmed. `CityNight.build` and `crewBuild` move the token to `built - 1` (city_night.dart:123, :151), and the painter clamps to the tile index (city_overlay_painter.dart:122). The render fixture set `tilesBuilt = tilePosition`, which puts a token on the first unbuilt tile. Lib is correct and is untouched.
- Fixture fixed: `_snapshot` now gives each road a built count one past its highest token (`_builtCountsOf`). Gate tokens are unchanged, so the gate token is on the last built tile.
- New test file `city_token_tile_test.dart` with four tests. `tools/mine.sh`: 11 tests OK, format and analyze clean.
- Decisions:
  - (a) and (b) use the real `CityNight` (`applyRound` x2 for Bolts, then `build` and `crewBuild`) and `citySnapshot`, with no fixture.
  - (c) uses a hand-built `CitySnapshot` with the old rule as a negative case, and the new rule as the positive one.
  - The painter check is done at layout level (`CityLayout.tileCenter`), not by painting. See questions.

## Computed values

- p1: `build(2)`, then built = 2, token tile 1 (expected max(0, 2-1) = 1).
- p2: `crewBuild` x3, built = 3, token tile 2 (expected 2).
- Zero built: both tokens tile 0 (expected max(0, -1) = 0).
- p1 at 6 built (`build(2)` + 4 crew): token tile 5, the road's Plaza index (`roadLength - 1`).
- Layout on the TV room (1920x1080): the road's Plaza tile centre is at (960, 460). The Centre Plaza (`plazaCenter`) is at (960, 520). They differ, so the token stands on the road's own Plaza tile, not on the Centre Plaza's centre. My first draft asserted the Centre Plaza centre; that failed and was corrected to "not the tile before it".
- Old fixture rule: token tile 2, built 2 (tile 2 is the first unbuilt tile). New rule: token tile 2, built 3 (tile 2 is the last built tile).

## Self-check (review-rules part A)

1. Host setups: this is the tile model, not a host UI; no host setup applies. Covered by the render tests that already run on every frame.
2. Kept state: no state is kept beyond the night; a new night has zero built, test "with no tile built, the token stands on tile 0".
3. Combinations: none; no new state. Not applicable.
4. Files: only the two test files and this report.
5. Stopped: nothing stopped.
6. Looks: no look is drawn by the new test; the render test draws every frame on all three frames, unchanged.

## Hand-over

- Files changed:
  - `packages/party_host/test/city/art/city_render_test.dart`: `_snapshot` built count is one past each road's highest token (new `_builtCountsOf`), with a doc comment on why.
  - `packages/party_host/test/city/art/city_token_tile_test.dart` (new): four tests, see Summary.
  - `docs/briefs/m17/map3fix/f2-report.md` (new): this report.
- Checks: `tools/mine.sh` OK (11 tests, format, analyze), run twice (once failed on my own wrong assertion, fixed, then passed).
- Not run: `tools/check.sh` (not for me to run; the script runs it).

## Questions

1. The brief asks the new test to fail against the old fixture rule. It cannot: `_snapshotFor` and `_snapshot` are private to city_render_test.dart, and a new test must live in the new file. The new file's (c) shows the old rule as a negative case with its own helper, so it does not exercise the fixture. Suggest moving the fixture's built-count builder into city_art_support.dart in a later job so both files use one rule.
2. The painter check is at layout level: `CityLayout.tileCenter` of the token's tile against the last built tile. It does not show the pixels painted. A true painter check needs a canvas-recording helper, which would be a new job.
3. The token stands on each road's own Plaza tile, which is 60 px from the Centre Plaza centre on the TV. Brief line 52 says "inside the Plaza"; please confirm the road's Plaza tile is the intended target and not the Centre Plaza.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

map3fix f2: stand render tokens on the last built tile

The render fixture set each road's built count to the token's tile, so
a token stood on the first unbuilt tile, one past the last built one.
CityNight leaves the token on built - 1, so the fixture now sets the
built count one past the highest token on each road.
New city_token_tile_test.dart pins the night's rule (max(0, built - 1))
with real builds and crew builds, the Plaza at six built, and the old
fixture rule as the negative case. Lib is unchanged: it was right.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

map3fix f2 done: render fixture puts tokens on the last built tile; new token-tile test (11 tests pass). Open: the test cannot fail on the old fixture (fixture is private), and the painter check is layout-level only.

## Delete

- none
