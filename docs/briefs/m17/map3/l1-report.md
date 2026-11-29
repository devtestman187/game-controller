# map3 l1 report

## Changes
- `city_layout.dart`: `CityLayout` now sits on `CityStage.fit(size)` (new field `stage`). `tileCenter`/`tileRect`/`districtRect`/`plazaCenter`/`tileSize` are iso: centres from `cityRoadCells`, rects are the bounds of the diamond, `districtRect` is the bounds of the 2x2 house block (a lane takes its corner's block), `plazaCenter` = centre of (6, 6), `tileSize` = `stage.tileWidth`. The spoke geometry and `cityInsetShare`, `cityTileFitShare`, `cityDistrictPadShare` are gone. `compute(size, board, rules)` keeps the road-length ArgumentError and refuses a district that is not a corner/lane. Added `cityHudRooms` (4 stage-unit rects, spec (a)) and `cityScreenRect(stage, room)`.
- `city_painter_test.dart`: CityLayout group rewritten (tiles inside screen for 2..8 players on TV, phone portrait, phone landscape; centres equal stage centres; Plaza centre and tileSize; no road/Plaza/house diamond touches a HUD room at each frame; lane/unknown/bad-index errors); "other road length" test dropped, refusal test kept.

## Values
- Timer dial room: centre (1782,126), radius 90 -> Rect (1692,36)-(1872,216). Exact diamond-vs-rect test (nearest room point inside |dx|/hw+|dy|/hh < 1), so no value expectations beyond "false".

## Results
- tools/mine.sh: OK, 109 tests. No tile (road, Plaza, house block) touches a HUD room at the three frames.
- Bolts strip / name rects: city_marks.dart exposes none publicly (all private consts), so not tested. By the spec numbers the strip (y 930..1040) is below the legend (ends 930) and locked-in pill (ends 894): no overlap. Nothing moved.

## Questions / suggestions
- Other files (city_painter.dart etc.) still call the layout; they compiled and their tests passed, but they still draw the old way until the later batch.
- I left two stray scratch files I could not delete (rm was denied): `packages/party_host/test/city/art/group_new.txt` and `helper_new.txt`. Please delete them.

## Commit message
map3 l1: CityLayout on the iso stage, HUD rooms kept empty

CityLayout now projects the fixed 13x13 road and house cells with
CityStage. The spoke geometry and its three consts are removed.
Adds cityHudRooms (spec (a)) and tests that no tile reaches a HUD
room at the TV and two phone frames.

## Status row
l1 done: CityLayout is iso and cityHudRooms exists, tested at 3 frames; painters still draw the old layout; Bolts/name rects not checked (private in city_marks).

## Delete
- none
