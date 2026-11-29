# map3fix3 scale1 report

## Scale and vertices (design stage 1920x1080)

| | old | new |
|---|---|---|
| cityTileUnits | 120 | 129.5 (+7.9%) |
| cityBoardCentreY | 520 | 500 |
| top vertex | (960, 130) | (960, 79.125) |
| bottom vertex | (960, 910) | (960, 920.875) |
| left vertex | (180, 520) | (118.25, 500) |
| right vertex | (1740, 520) | (1801.75, 500) |

Why not larger: the brief's own limits (top >= 70, bottom <= 922) allow T up to 131 (C 496: top 70.25, bottom 921.75).
But the Cog Hill lamp sits on the top vertex, half a tile up (0.5 T) with a 14-unit disc, so its disc would leave the
stage (the existing test "keeps every district lamp clear" checks the disc is on the stage). Top >= 0.5 T + 14 and
bottom = top + 6.5 T <= 922 gives T <= 129.7; 129.5 with C 500 is the largest 0.5-step that fits (disc top y 0.4).
Clearances: right vertex x 1801.75 < 1920; timer dial (1782,126 r90) ends at y 216 and the board edge there is at
x about 1130; title pill (right edge 688, bottom 118): edge at y 118 is x about 880; legend (right 408, top 780): board
edge at y 780 is x about 679; locked-in pill (left 1440, top 830): edge at y 830 is x about 1140. Bottom 920.875 < 930.

## Re-placed constants (city_marks.dart)

Name centers (stage units): Plaza (960,452) -> (960,426); Cog Hill (1120,66) -> (1230,60); Candy Harbour (1665,410) ->
(1721,381); Lantern Ridge (255,410) -> (199,381); Pepper Park (1235,880) -> (1257,889). Candy, Lantern and Pepper are the
old offsets from the board center scaled by 129.5/120, rounded. Cog Hill: the scaled y would be about 0 (the pill would
leave the stage), so it moves right of the houses (houses end at x about 1090) and stays at y 60.
The fountain pieces are fixed design units (city_tiles.dart, not mine), so the star top moved only with the board
center: y 468 -> 448. The Plaza pill bottom is y 442 (6 above the star top) and the pill still covers a token head
standing on the Plaza end of a road (foot y 435.25, probe 18 above it, pill top 410). No absolute positions in
city_props.dart, city_painter.dart or city_layout.dart: nothing to change there.

## Tests changed (test/city/art)

- city_grid_test.dart: projection numbers (apex (960,79.125), (13,13) (960,920.875), side vertices, TV apex
  (480, 39.5625), tileWidth 64.75, diamond (960,79.125),(1024.75,111.5),(960,143.875),(895.25,111.5), raised apex
  79.125-129.5). New test: the board outline (points along its four edges) misses the title, timer, legend, locked-in
  rooms and the Bolts strip, and the lamp disc stays on the stage. A literal bounding box cannot miss them (the box of a
  diamond covers the whole stage middle), so I test the diamond's edges: this is my reading of brief item 4.
- city_marks_test.dart: name centers as above. city_overlay_painter_test.dart: _fountainTopUnits 468 -> 448.
- city_gate_test.dart: the known below-tile covers set grew by 8 entries (see Questions).
- Goldens: no golden or baseline files exist under packages/party_host/test/city, so none regenerated.

## Checks

tools/mine.sh: OK (6 files formatted, party_host analyzed and tested). dart analyze clean.

## American spelling

Done in city_grid.dart and city_marks.dart comments and file-private names (_stageCenterX, _plazaCenter, _Pill.center,
district record field center, _paintBolt parameter, "percent", "color", "centered"). Left unchanged:
cityBoardCentreY, CityStage.centreOf (public, used in other files and tests); the user-visible strings 'Centre Plaza'
and 'Candy Harbour' (f-d job); British words in comments of city_props.dart, city_painter.dart, city_layout.dart
(untouched files); tests' own identifiers and comments outside the lines I edited.

## Questions

1. city_gate_test.dart: I added 8 tiles to the "known below-tile covers" list because the gate pill did not grow with
   the board. This loosens a documented known-issue list; the gate pill anchors (city_gate.dart, not in my allow) may
   want re-placing in a later job.
2. The Candy Harbour label still says "Harbour" (f-d).

## Commit message

map3fix3 scale1: board 120 -> 129.5 units a tile, names re-placed

cityTileUnits 129.5 and cityBoardCentreY 500 shrink the dark margin: top
vertex y 79.1, bottom y 920.9, clear of the HUD rooms and the Bolts strip.
The district and Plaza name centers move with the board; the Cog Hill pill
sits right of its houses. Pinned geometry tests updated, new test checks
the board outline misses the HUD rooms. American spelling in touched files.

## Status row

map3fix3 scale1 done: board scaled +7.9% (T 129.5, C 500), names re-placed; open: gate pill anchors vs the larger board (8 new known covers), f-d spellings.

## Delete

- none
