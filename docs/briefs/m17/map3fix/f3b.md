job: map3fix f3b — Plaza name pill smaller, just above the fountain, tokens drawn above every name pill
stop: do not touch district pill text, the gate marker, the Bolts strip, or ui/city_stop_view.dart. The HUD stays deferred (batch hud4c); keep its rooms empty. Do not move the pill away from the fountain to dodge heads.
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/map3fix/f3-report.md (first run stopped: head-centre geometry) · packages/party_host/lib/src/city/art/city_marks.dart:15-60,100-215 · packages/party_host/lib/src/city/art/city_overlay_painter.dart:62-90 · packages/party_host/test/city/art/city_marks_test.dart · packages/party_host/test/city/art/city_overlay_painter_test.dart:150-269
Owner decision 2A: "the Plaza name pill becomes smaller and sits just above the fountain." Review: "tokens always draw above all name pills". Driver decision on the stop: both hold together. The pill sits just above the fountain (pill bottom about at the star top, y about 468; centre about y 440; about 200 units wide on TV and tablet), and because tokens are painted AFTER the pill a token standing in that area covers the pill, never the other way round. Do not try to keep the pill clear of every head: that is impossible there (f3-report).
Must-have item 4 (verbatim): "Names: districts, "Centre Plaza", and the gate label. On the phone-host frame only the "Centre Plaza" name shows."
Must-have item 3 (verbatim, part): "standing on tile centres."
changes: _plazaCentre · _plazaUnits · _plazaPhoneUnits · cityNamePillRects (new: each name pill's Rect on screen)
model: sonnet
turns: 80
expected-min: 35
touch-target: exempt painted map labels, not an interactive control
do:
1 city_marks.dart: Plaza font so the pill is about 200 stage units wide on TV and tablet (text at least 12 px physical); centre it so the pill's bottom sits just above the fountain top. Phone host: the Plaza stays the only name, same place, may be bigger.
2 Add public cityNamePillRects(CityStage stage, {required bool phone, required double pixelRatio}) returning the pill rects, the single source paintCityNames uses (the lamp job tests against it).
3 city_overlay_painter.dart paint(): call paintCityNames BEFORE _paintTokens. The gate marker stays last.
4 Tests: (a) paint order: a token standing under the Plaza pill's rect is painted over it (pixel at the head is the token colour, on TV 960x540@2.0, tablet 960x600@1.333 and phone 1200x540@0.667); (b) the Plaza pill is at most about 210 units wide on the TV and its bottom is within 60 units above the fountain top; (c) it stays inside the stage on all 3 frames. Update marks tests that pinned the old centre.
5 Run dart analyze and dart format on your files.
allow: packages/party_host/lib/src/city/art/city_marks.dart · packages/party_host/lib/src/city/art/city_overlay_painter.dart · packages/party_host/test/city/art/city_marks_test.dart · packages/party_host/test/city/art/city_overlay_painter_test.dart · packages/party_host/test/city/art/city_map_view_test.dart · packages/party_host/test/city/art/city_frame_test.dart
check: format analyze
report: docs/briefs/m17/map3fix/f3b-report.md
