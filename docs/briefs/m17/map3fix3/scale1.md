job: map3fix3 scale1 — scale the board up so the dark margin shrinks (f-c)
stop: no gate, badge, pill-size or token-art change; HUD rooms (title, timer, legend, locked-in, Bolts strip y930-1040) stay empty and untouched
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/map3fix3/MUSTHAVES.md · packages/party_host/lib/src/city/art/city_grid.dart:19-60,114-122 · packages/party_host/lib/src/city/art/city_marks.dart:40-75 (stage-unit name centers) · E:/AI/m17-scoping/city-map-spec.md:6-18 (rooms)
changes: cityTileUnits · cityBoardCentreY · cityDistricts name centers (city_marks _districts, _plazaCentre) · cityStageHeight unchanged
turns: 60
model: sonnet
expected-min: 35
tests-first: exempt layout constants change, the pinned geometry tests are the proof
touch-target: exempt board art scale grows, nothing shrinks
do:
1 city_grid.dart: raise cityTileUnits (about +8 to 10%, from 120) and move cityBoardCentreY so the board's top vertex stays at y>=70 and its bottom vertex at y<=922 (Bolts strip starts 930), the right vertex clear of the timer dial (center 1782,126 r90) and the left clear of the title pill (48,36,640x82), legend (48,780,360x150) and locked-in pill (1440,830,420x64). Pick the largest scale that meets all of that; show the numbers in the report.
2 Re-place every stage-unit constant pinned to the old board in lib: district name centers and the Plaza name center in city_marks.dart, fountain/star/lamp/prop positions if they are absolute (grep 960, 452, 468, 520, 1665, 255 in party_host/lib/src/city/art). Keep the Plaza pill's bottom just above the star top.
3 Fix every test that pins the old geometry (grep tests for cityTileUnits, 120, 520, tile centers). TV goldens and baselines under packages/party_host/test/city regenerate: say which in the report.
4 Do not draw anything in the HUD rooms; assert in a test that the board's bounding box misses the four rooms and the strip.
5 Replace British words in comments and file-private identifiers of the files you touch (center, color, gray); never rename a name used in another file. Report the list of names you left.
6 Report: old/new scale, vertex coordinates, files regenerated. Run dart analyze on changed files.
allow: packages/party_host/lib/src/city/art/city_grid.dart · packages/party_host/lib/src/city/art/city_marks.dart · packages/party_host/lib/src/city/art/city_props.dart · packages/party_host/lib/src/city/art/city_painter.dart · packages/party_host/lib/src/city/art/city_layout.dart · packages/party_host/test/city · docs/briefs/m17/map3fix3/scale1-report.md
check: format analyze
rules: docs/briefs/m17/map3fix3/MUSTHAVES.md
report: docs/briefs/m17/map3fix3/scale1-report.md
