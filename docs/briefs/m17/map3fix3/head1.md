job: map3fix3 head1 — un-skip and extend the gate head test, add the tile-0 gate render, re-render every acceptance PNG
stop: no lib change except a real clash you report; the test must pass with no skip
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/map3fix3/MUSTHAVES.md · packages/party_host/test/city/art/city_gate_head_test.dart (161 lines) · city_render_fixture.dart · city_render_test.dart (149 lines; renders to MAP3_RENDER_DIR default E:/AI/m17-scoping/map3-renders) · city_marks.dart:cityPlazaPillRect · city_character.dart:cityBadgeFontPx · city_gate.dart:cityGateMarkerRect
changes: city_gate_head_test.dart (skip removed, tail checks removed) · city_render_test.dart (gate-tile0-{tv,tablet,phone} shots) · city_render_fixture.dart (tile-0 gate state)
turns: 80
model: sonnet
expected-min: 50
tests-first: exempt the extension pins behaviour the previous jobs already built; run it first and report any clash
do:
1 head test (REPAIR of a parked attempt: its sign check demanded every neighbour token clear; wrong. The sign must clear the gate road's OWN token (tile max(0,tile-1)) and, for tile 0, the standing token; other roads' tokens may overlap the sign because tokens are painted over gate art, list those counts in the report only. The pill, roofs and badge checks stay strict; anchors2 fixed the table): remove _skipReason and the skip, the tail geometry and _tailShare. For every road (8), gate tile 0-4, all 3 frames, other roads' tokens on every tile 0-5 (gateStateFor othersTile) and open and closed: assert the pill with its sticker shadow misses every token head and ring (r 30 / 37), and that the gate sign (pole, triangle, "!") misses every token head including the token standing on tile 0 and the one a tile back.
2 Extend with: pill misses cityPlazaPillRect of its frame and (TV/tablet) the district name pills; pill sits inside the stage and above y 925; pill rect is identical for every call at one (road, tile, frame) and equals the table anchor; phone badges: badge disc (cityBadgeFontPx >= 12 physical, rect from city_character) of every token misses the pill and the Plaza pill, in the phone frame; Plaza pill is covered by no token head, ring or badge on the phone frame; pill misses roofs (district blocks expanded 70 units up) and the HUD rooms.
3 Fixture: gate on tile 0 as real play leaves it (token on tile 0, nothing built). Render tests: gate-tile0-tv / -tablet / -phone PNGs (closed gate on tile 0 of a corner road and a lane), added to city_render_test.dart; the render test regenerates ALL PNGs into E:/AI/m17-scoping/map3-renders (24 old names plus the new ones); run it and list the files with sizes.
4 If a check fails because of lib, do NOT fix lib: report the exact failing cases (frame, road, tile) in the report and keep the test strict (mark the report `FAIL` in its first line).
5 US spelling in comments and private names of files you touch. dart analyze on changed files.
allow: packages/party_host/test/city/art/city_gate_head_test.dart · packages/party_host/test/city/art/city_render_test.dart · packages/party_host/test/city/art/city_render_fixture.dart · packages/party_host/test/city/art/city_token_tile_test.dart · docs/briefs/m17/map3fix3/head1-report.md
check: format analyze
rules: docs/briefs/m17/map3fix3/MUSTHAVES.md
report: docs/briefs/m17/map3fix3/head1-report.md
