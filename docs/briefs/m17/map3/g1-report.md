# map3 g1 report: city_grid.dart (13x13 tables and iso stage maths)

## Summary

- New `packages/party_host/lib/src/city/art/city_grid.dart`: `CityCell` typedef, the five constants
  (`cityGridSide`, `cityStageWidth`, `cityStageHeight`, `cityTileUnits`, `cityBoardCentreY`),
  `CityStage` (`fit`, `unit`, `origin`, `rect`, `tileWidth`, `project`, `centreOf`, `diamond`),
  the tables `cityRoadCells`, `cityDistrictBlocks`, `cityRoadIds`, and `citySeatOf`, `isCityPlazaCell`.
- New `packages/party_host/test/city/art/city_grid_test.dart`: 13 tests, all passing.
- Tables copied from the spec (b) in `city-map-spec.md`; the 40 outside tiles, 8 Plaza ends and step
  adjacency are checked by the tests, not only by eye.
- Nothing imports the new file. `city_layout.dart`, painters and scene are untouched.
- Tests-first: exempt. New file, no base behaviour to pin.

## Files changed

- `packages/party_host/lib/src/city/art/city_grid.dart`: new, the grid tables and iso stage maths.
- `packages/party_host/test/city/art/city_grid_test.dart`: new, layout golden and projection tests.
- `docs/briefs/m17/map3/g1-report.md`: this report.

## Checks

- `tools/mine.sh` (run once, no fixes needed after it): `OK 13 tests packages/party_host`,
  `RESULT: ok: 2 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`.
  The format step rewrote the new files (line wrapping only); the file was then analyzed and tested
  clean.
- Projection values computed by hand and asserted in the tests:
  - 1920x1080: unit 1, origin (0,0); project(0,0) = (960, 130) since oy = 520 - 13*120/4 = 130;
    project(13,13) = (960, 130 + 26*30) = (960, 910).
  - 960x540: unit 0.5; project(0,0) = (480, 65); tileWidth 60.
  - 960x600: unit min(0.5, 0.556) = 0.5; origin (0, (600-540)/2) = (0, 30); rect (0,30,960,540).
  - 1200x540: unit min(0.625, 0.5) = 0.5; origin ((1200-960)/2, 0) = (120, 0).
  - centreOf(0,0) = project(0.5,0.5) = (960, 160); diamond(0,0) = (960,130), (1020,160), (960,190),
    (900,160); diamond(0,0,1).first = (960, 10).

## Decisions

- `cityRoadIds` is built from `CityRules.standard.corners` and `laneSuffix` (rules.dart), so the
  seat order follows the rules rather than a second copy of the ids. The cell tables are keyed by
  literal ids, and a test checks their keys equal `cityRoadIds`.
- Lane cells follow the spec exactly, including the seat order (corners, then lanes), so
  `citySeatOf('cog-hill-lane') == 4`.
- Projection constants are named: the half-tile steps are derived from `cityTileUnits` (/2, /4),
  the stage centre from `cityStageWidth / 2`, and the board rise divisor 4 is `_boardRiseDivisor`.
- `CityStage` has one private constructor; `fit` is the only public way to make one.
- Plaza bounds `_plazaFirst = 5`, `_plazaLast = 7` are private constants.

## Self-check (review-rules part A)

1. Host setups: N/A, pure geometry with no host. Covered by the projection tests at each frame size.
2. Kept state: none; the file holds only constants and an immutable value object.
3. Combination with pause, away, Get ready, dropped link, results, leaving: N/A, nothing runs.
4. Stayed in the two allowed files plus this report.
5. Nothing overstepped; no other file touched.
6. Looks: the TV (960x540), tablet (960x600) and phone host (1200x540) sizes are each asserted;
   no fixed pixel heights are used for any look-sized element.

## Questions and suggestions

1. The brief says "dart:ui only", but the file imports `../rules.dart` (for `CityRules.standard`).
   It is the only non-dart:ui import; say if the ids should be literals instead.
2. `cityBoardCentreY` and the rise are the only place the 13x13 board size is tied to the stage; a
   future board size change needs `cityGridSide` and the tables updated together. The golden
   test covers the current tables only.
3. The spec's Option B (6 outside tiles) would change every table and the golden test; not built.

## Commit message — a draft

Add the City Rush 13x13 grid tables and iso stage maths

city_grid.dart holds the road, district and Plaza cell tables from the map3 spec, the seat order
of the eight roads, and the 2:1 projection that scales the 1920x1080 design stage into a screen.
Pure dart:ui geometry; nothing imports it yet. The golden test pins every road cell, the 40
outside tiles, the 8 Plaza ends and the projection at the TV, tablet and phone host sizes.

## Status row

map3 g1: city_grid.dart (13x13 tables, seat order, CityStage projection) and its golden test are
done and pass mine.sh; open: nothing imports it yet (the painters and scene move onto it in later
jobs).

## Delete

- none

## Hand-over

- Files: `city_grid.dart` and `city_grid_test.dart` (new), this report.
- Open: question 1 (the rules.dart import against the "dart:ui only" brief).
