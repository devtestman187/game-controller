job: map3fix f6b — district name pills must not hide the street lamps on the TV or tablet
stop: do not change lamp colours, pill text, the Plaza pill or the HUD (hud4c).
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/map3fix/f6-report.md (first run: geometry table, stopped for lack of cityNamePillRects) · packages/party_host/lib/src/city/art/city_props.dart:36-60,150-185 · packages/party_host/lib/src/city/art/city_marks.dart (cityNamePillRects, added by f3b) · packages/party_host/test/city/art/city_props_test.dart:100-150
Review: on TV and tablet the left and right lamps hide behind the district name pills (only the pole stub shows); tall lamps look like antennae. Driver decision from the f6 geometry: shorten every pole to about 0.5 tile (Candy Harbour and Lantern Ridge then clear their pills; Pepper Park is already clear), and for Cog Hill move only that district's pill centre sideways so the pole and disc stand beside the pill (lamp at x 960, pill about 190 wide: centre it right of the lamp, at least a pole width plus the disc radius of clearance), still inside the stage.
Must-have item 4 (verbatim, part): "Names: districts, "Centre Plaza", and the gate label." Spec line 62: "1 lamp each".
changes: _lampHeightTiles · _districts (the Cog Hill pill centre)
turns: 35
expected-min: 20
tests-first: exempt the clear test must fail on the old 0.9 height; say in the report how you checked that
do:
1 city_props.dart: set the pole height as decided; keep the lamp whole and inside the stage.
2 city_marks.dart: move the Cog Hill pill centre only.
3 Test in city_props_test.dart: on TV 960x540@2.0 and tablet 960x600@1.333, for each of the four districts the lamp's pole and disc lie outside every pill rect from cityNamePillRects; the phone frame has no district pills.
4 Run dart analyze and dart format on your files.
allow: packages/party_host/lib/src/city/art/city_props.dart · packages/party_host/lib/src/city/art/city_marks.dart · packages/party_host/test/city/art/city_props_test.dart · packages/party_host/test/city/art/city_marks_test.dart
check: format analyze
report: docs/briefs/m17/map3fix/f6b-report.md
