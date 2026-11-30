job: hud4c m — move the phone Plaza name pill clear of the new legend card
stop: no other name moves; no HUD code; no protocol, wire or snapshot change; American English
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/art/city_marks.dart:52-57 (_plazaPhoneCenter and its comment) · docs/briefs/m17/hud4c/SPEC.md ("Alongside the rest", phone Plaza pill) · tests that pin it: run grep -rn "580, 890\|plazaPhone\|cityPlazaPillRect" packages/party_host/test
changes: _plazaPhoneCenter (580,890 to 672,890) in city_marks.dart
model: haiku
turns: 35
expected-min: 20
tests-first: exempt the move is pinned by existing tests that must change with it; add one new assertion first (below) and see it fail
do:
1 In packages/party_host/test/city/art/city_marks_test.dart add a test: on the phone frame (stage fit to 1200x540 @0.667) cityPlazaPillRect(...).left is >= 526 stage units times the stage unit plus origin (the legend card ends at x 518 units). Run it: it fails.
2 city_marks.dart: set _plazaPhoneCenter = Offset(672, 890) and rewrite its comment: the pill sits right of the legend card (ends x 518) and left of the board's bottom corner, bottom just above the strip (y 930).
3 Run the tests that pin the old position (grep above; also city_gate_test, gate_anchor_search_test, city_overlay_painter_test) and update only the pinned numbers; if a test says the pill now meets a token or a tile, STOP and say so in the report (do not change anything else).
4 Run dart analyze on the changed files and fix every info.
allow: packages/party_host/lib/src/city/art/city_marks.dart · packages/party_host/test/city/art/city_marks_test.dart · packages/party_host/test/city/art/city_gate_test.dart · packages/party_host/test/city/art/gate_anchor_search_test.dart · packages/party_host/test/city/art/city_overlay_painter_test.dart
check: format analyze
report: docs/briefs/m17/hud4c/m-report.md
