job: map3fix f3 — Plaza name pill smaller, just above the fountain, tokens above every name pill
stop: do not touch district pill text, the gate marker, the Bolts strip, or ui/city_stop_view.dart. The HUD stays deferred (batch hud4c); keep its rooms empty.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/art/city_marks.dart:15-60,100-215 · packages/party_host/lib/src/city/art/city_overlay_painter.dart:62-90 · packages/party_host/lib/src/city/art/city_stage.dart (project, centreOf) · packages/party_host/test/city/art/city_marks_test.dart · packages/party_host/test/city/art/city_overlay_painter_test.dart:150-269
Owner decision 2A: "the Plaza name pill becomes smaller and sits just above the fountain." Side-by-side review: the pill (about 320 units, y 550-590, below the fountain) hides the seat-7 token; fix: about 200 wide on the TV, just above the fountain, never over a token head, "draw tokens above the pill".
Must-have item 4 (verbatim): "Names: districts, "Centre Plaza", and the gate label. On the phone-host frame only the "Centre Plaza" name shows."
Must-have item 3 (verbatim, part): "standing on tile centres."
changes: _plazaCentre · _plazaUnits · _plazaPhoneUnits · paintCityNames (now painted before the tokens) · cityNamePillRects (new: each name pill's Rect on screen)
model: sonnet
turns: 80
expected-min: 35
touch-target: exempt painted map labels, not an interactive control
do:
1 city_marks.dart: Plaza font so the pill is about 200 stage units wide on TV and tablet (text still at least 12 px physical); centre it just above the fountain top, clear of every road tile where a token can stand (all four roads, Plaza tiles included). Phone host: the Plaza stays the only name, same placement, may be larger but never over a token.
2 Add public cityNamePillRects(CityStage stage, {required bool phone, required double pixelRatio}) returning the pill rects, the one source paintCityNames uses (the lamp job tests against it).
3 city_overlay_painter.dart paint(): call paintCityNames BEFORE _paintTokens (tokens above every pill). The gate marker stays last.
4 Tests: (a) the Plaza pill on TV 960x540@2.0, tablet 960x600@1.333 and phone 1200x540@0.667 does not intersect any token head circle on any road tile index 0-5 (cell centres, head radius as the painter); (b) pill width at most about 200 units on the TV; (c) paint order: a token standing under a pill's rect is painted over it (the pixel at the head is the token colour). Update marks tests that pinned the old centre.
5 Run dart analyze and dart format on your files.
allow: packages/party_host/lib/src/city/art/city_marks.dart · packages/party_host/lib/src/city/art/city_overlay_painter.dart · packages/party_host/test/city/art/city_marks_test.dart · packages/party_host/test/city/art/city_overlay_painter_test.dart · packages/party_host/test/city/art/city_map_view_test.dart · packages/party_host/test/city/art/city_frame_test.dart
check: format analyze
report: docs/briefs/m17/map3fix/f3-report.md
