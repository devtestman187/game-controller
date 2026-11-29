job: map3fix f6 — district name pills must not hide the street lamps on the TV or tablet
stop: do not change lamp colours, pill text, the Plaza pill (f3 did it) or the HUD (hud4c).
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/art/city_props.dart:36-60,150-185 · packages/party_host/lib/src/city/art/city_marks.dart (cityNamePillRects, added by f3) · packages/party_host/test/city/art/city_props_test.dart:100-150
Review: on TV and tablet the left and right lamps are hidden behind the district name pills (only the pole stub shows); the top lamp sits near the stage edge (disc y=22 of 1080); tall lamps look like antennae. Fix: shorten the poles (_lampHeightTiles 0.9) or move the pills. Prefer shorter poles; if that cannot clear a pill, move only that district's pill centre in city_marks.dart.
Must-have item 4 (verbatim, part): "Names: districts, "Centre Plaza", and the gate label." Spec line 62: "1 lamp each".
changes: _lampHeightTiles · _lampPoleUnits · _districts (pill centres, only if needed)
turns: 35
expected-min: 20
tests-first: exempt the clear test must fail on the old 0.9 height; check by computing it against that height in your head and say so in the report
do:
1 Shorten the lamp pole so the whole lamp (pole and disc) is outside every district name pill on TV 960x540@2.0 and tablet 960x600@1.333 (use cityNamePillRects and the lamp's projected disc and pole top). Keep the lamp whole and inside the stage.
2 Test in city_props_test.dart: for each of the four districts the lamp disc and pole are not inside any district pill rect, on both frames; the phone frame has no district pills.
3 Run dart analyze and dart format on your files.
allow: packages/party_host/lib/src/city/art/city_props.dart · packages/party_host/lib/src/city/art/city_marks.dart · packages/party_host/test/city/art/city_props_test.dart · packages/party_host/test/city/art/city_marks_test.dart
check: format analyze
report: docs/briefs/m17/map3fix/f6-report.md
