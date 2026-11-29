job: map3fix f5 — gate pill and tail vs neighbouring lanes: render, test, move if needed
stop: no pothole or ferry art; do not change gate state or the Bolts strip. The HUD stays deferred (hud4c).
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/art/city_gate.dart:25-60,100-215 · packages/party_host/test/city/art/city_gate_test.dart:60-130,160-250 · packages/party_host/test/city/art/city_render_test.dart:25-60,150-175 · docs/briefs/m17/map3/REVIEW.md:24,26
Must-have item 5 (verbatim): "The gate is one broken bridge, on any road tile 0-4 including lanes, drawn with a bigger marker that never covers tokens. Do not draw pothole or ferry art."
Spec line 49 (part): "The pill sits 115 units from the tile: above it when gx+gy <= 12, below it when gx+gy > 12 (clears token heads, the phone pill and the Centre Plaza name), pushed outward (away from the board centre) by half its width and clamped inside the stage. PROVISIONAL ... so it clears the Plaza and neighbouring tokens even on a lane tile." Owner: the pill stays at 115 / below the tile when gx+gy > 12 unless it must move. Review must (REVIEW.md:26): the test checks only tiles tileIndex and tileIndex-1, but the spec needs every head on any road or lane.
changes: _tokenHeads (test: every road and lane tile) · cityGateMarkerRect · _liftUnits · centre-gate render shots
model: sonnet
turns: 80
expected-min: 40
touch-target: exempt painted map marker, not a control
do:
1 Render shots in city_render_test.dart: a centre-line gate at (4,4) with tokens on (3,3) and on lane tile (4,2) (find the cells in city_grid and cityRoadCells), saved as gate-centre-<frame>.png at TV 960x540@2.0, tablet 960x600@1.333, phone host 1200x540@0.667. Tokens stand on last-built-tile rule (index = built-1).
2 city_gate_test.dart: replace the two-tile token cut with every road and lane tile's token head (heads as the painter draws them at tile centres): for gates on each road tile 0-4 incl. the centre line and a lane, at all 3 frames, neither the gate pill nor the tail covers any token head on ANY road or lane. Run it first; it may already pass.
3 If it fails, move the pill (lift, side or tail) minimally in city_gate.dart; keep 115 and the below-rule unless a head is covered. Update the doc comment. In the report say per frame whether the gate at (4,4) with heads on (3,3) and (4,2) clears, and whether any deviation from the spec's 115 remains.
4 Run dart analyze and dart format on your files.
allow: packages/party_host/lib/src/city/art/city_gate.dart · packages/party_host/test/city/art/city_gate_test.dart · packages/party_host/test/city/art/city_render_test.dart
check: format analyze
report: docs/briefs/m17/map3fix/f5-report.md
