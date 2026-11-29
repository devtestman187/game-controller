# map3 s1 report: the static layer is the 13x13 iso board

## Summary

- `CityPainter.paintStatic` now draws the static layer as the 13x13 iso board: backdrop with a glow, the
  slab (checker top, two side faces, ink outline), the four corner districts, the trees and the Centre Plaza.
  Roads are not drawn here (the overlay draws them), as the brief says.
- Constructor, `CityStaticCache` API and the `paintStatic(Canvas)` signature are unchanged; `city_frame_test.dart`
  still calls `paintStatic` and passes.
- Tests first: five new tests in a new group in `city_painter_test.dart`. Run against the old painter, all five
  failed. After the rewrite, all 38 tests in that file pass.
- Checks: `tools/mine.sh` OK (format, analyze, 74 touched party_host tests). `flutter test
  packages/party_host/test/city/art/` passes (181 tests).
- Not checked on a device: the glow, the slab colours and the look at 1200x540, 960x600 and 960x540. Nothing was started.

## Files changed

- `packages/party_host/lib/src/city/art/city_painter.dart`: `paintStatic` rewritten (backdrop + glow, board slab,
  districts sorted back to front by block gx+gy, trees from `cityTreeCells()`, `paintCityPlaza`). Removed the constants
  `cityDistrictWidthTiles`, `cityLaneWidthTiles`, `cityPlazaScale` (`git grep` shows no other use) and the private
  helpers `_paintDistrict`, `_paintRoad`, `_paintTile`. Added private constants `_glowRadiusShare` (0.62),
  `_boardDepthUnits` (8.4), `_boardOutlineUnits` (1.4), `_leftFaceDarkenShare` (0.30), `_rightFaceDarkenShare` (0.46),
  each with a doc comment. Imports `city_grid.dart`, `city_props.dart`, `city_tiles.dart`.
- `packages/party_host/test/city/art/city_painter_test.dart`: new imports (`dart:ui as ui`, city_grid, city_props,
  city_tiles, `support/pixels.dart`), new constants, a `_staticPixels` helper that renders `paintStatic` to a 960x540
  image and reads it back, and a new group `CityPainter static board` with five tests.
- `docs/briefs/m17/map3/s1-report.md`: this report.

Kept: `cityTileDepthShare` and `cityTileRadiusShare` (public, the overlay painter imports them), `cityMaxImageSidePx`,
`_minPixelRatio`, `_pixelRoundingSlackPx`. `city_static_cache_ratio_test.dart` did not need a change: it passes as it is.

## Computed test values (960x540, ratio 1, `CityStage.fit` unit 0.5, origin 0)

- Stage centre (480, 270) px. Glow radius = 0.62 x half diagonal = 0.62 x sqrt(960^2 + 540^2)/2 = 0.62 x 550.7 = 341.4 px.
- Corner (4,4): 545 px from the centre, outside the glow, so it is exactly `backdrop` 0x241C5E.
- Cell (6,0) centre: project(6.5, 0.5) = (660, 170) px. gx+gy = 6 is even, so it is `board` 0x30297A. Test also asserts
  no tree is on that cell (`cityTreeCells()` does not contain it).
- Cog Hill back house roof: height 0.5 x 0.6 = 0.3 tiles. Probed at tile (0.75, 0.25) = (495, 62) px, which is off the
  lamp pole. Expected `cityLighten(FF8A1F, 0.45)` = about 0xFFBF84; the render is within 2 per channel.
- Plaza pool: centre of (6,6) = (480, 260) px, probed 10 design units lower = (480, 265) px, expected sky 0x7CC8F8.
- Board bottom vertex: project(13,13) = y 455 px (0.843 x 540). Probes (100, 500) and (860, 500) lie below
  0.84 x 540 = 453.6 px and 444 px from the centre, outside the glow, so they are `backdrop` 0x241C5E.

Old-code run (before the rewrite): 5 of 5 new tests failed (the old painter left those pixels transparent).
The roof probe first read 0x1E1646 (the lamp pole, ink) at the roof centre (480, 62), so the probe moved off-centre.

## Self-check (review-rules part A)

1. Host setups: the static layer is built for every size the TV and phones use; `paints under every look without an error`
   (TV 1920x1080, phone 360x640 and 640x360, under every look) passes.
2. Kept state: the static image is built once per size and dropped with the cache (existing cache tests pass).
   Nothing new starts or ends.
3. New state with the pause menu, away players, "Get ready", dropped link, results, leaving: not applicable; the static
   layer does not depend on game state.
4. Files: only the three allowed files.
5. Stops: none.
6. Looks: the existing look-by-size test runs the static layer under every look at three sizes. No fixed pixel height.

## Questions

1. The brief names `city_painter_test.dart` for the new tests, while the shared rules ask for a new test file. The
   allow-list has no new file, so I put them in `city_painter_test.dart`. Say if you want them moved.
2. The glow radius: I read "62% radius" as CSS farthest-corner (62% of the stage's half diagonal), fading to backdrop.
   If you meant 62% of the screen's half diagonal, the constant changes but nothing else does.
3. The Plaza probe is the fountain pool (sky), not the Plaza's centre tile: the pillar stands on the centre pixel.

## Suggestions

- `CityPainter.board` is no longer read by `paintStatic` (the districts come from `cityDistrictBlocks`); it only drives
  `shouldRepaint`. Remove it with the constructor in a later job, when callers can change.
- The checker tops are filled with no outline between tiles, so the overlay's tile outlines are the only edges. Look at
  it on the TV box before the owner signs off.
- The Cog Hill lamp pole stands on the board's top corner, which is also the board's apex, so it sits over the
  roof centre. Worth a look at the TV frame.

## Hand-over

- Done: board, districts, trees, Plaza and glow in `paintStatic`; five new tests; the old constants and helpers removed.
- Open: a device look check (glow strength, slab colours, lamp pole placement); overlay roads and tokens are other jobs.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

map3 s1: static layer draws the 13x13 iso board with districts and Plaza

Paint the cached static layer as the 13x13 iso board: a backdrop with a glow,
a slab with a checker top and ink outline, four corner districts, trees and
the Centre Plaza. Roads stay in the overlay. Remove the district, lane and
plaza-scale constants that only the old static layer used. Five new tests
render the layer and probe pixels; they failed on the old code.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

map3 s1 done: the cached static layer is the 13x13 iso board with 4 districts, trees and the Plaza; open: device look check of the glow and slab, and the lamp pole placement on the TV frame.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
