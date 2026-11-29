job: map3fix f5b — gate pill and tail clear every token head that can stand on a road or lane; move the pill where needed
stop: no pothole or ferry art; do not change gate state, the Bolts strip, the Plaza name or ui/city_stop_view.dart. The HUD stays deferred (hud4c). Do not loosen the test to pass.
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/map3fix/f5-report.md (first run: strict test written, art unchanged, stopped) · packages/party_host/lib/src/city/art/city_gate.dart:25-60,100-215 · packages/party_host/test/city/art/city_gate_test.dart:60-130,160-250 · packages/party_host/test/city/art/city_render_test.dart (gate-centre shot, already there)
Must-have item 5 (verbatim): "The gate is one broken bridge, on any road tile 0-4 including lanes, drawn with a bigger marker that never covers tokens. Do not draw pothole or ferry art."
Spec line 49 (part): "The pill sits 115 units from the tile: above it when gx+gy <= 12, below it when gx+gy > 12 ... pushed outward (away from the board centre) by half its width and clamped inside the stage. PROVISIONAL ... so it clears the Plaza and neighbouring tokens even on a lane tile." Owner: the pill stays at 115 / below the tile when gx+gy > 12 unless it must move; the pill and tail cover no token head on ANY road or lane at TV 960x540@2.0, tablet 960x600@1.333 and phone 1200x540@0.667.
Driver decisions (answers to f5-report): option (a) for the head set, and a slanted tail plus a larger lift are allowed where needed. Head set = every head that can occur: for a gate on road R tile g, a head on any tile 0-5 of every OTHER road and lane road, and on tiles 0..g-1 of R (a token stands on its last built tile, so none is on R's tile g or beyond), at the painter's head raise and radius. Must include the case: gate on (4,4) (cog-hill tile 3) with tokens on (3,3) (cog-hill tile 1) and lane tile (4,2) (cog-hill-lane tile 0).
changes: _tokenHeads (test: all heads that can occur) · cityGateMarkerRect · _liftUnits · _markerRect
model: sonnet
turns: 80
expected-min: 40
touch-target: exempt painted map marker, not a control
do:
1 city_gate_test.dart: write that test (pill rect and tail triangle against that head set, for gates on every road and lane tile 0-4, at the 3 frames). Run it first and list the failing tiles.
2 city_gate.dart: fix by moving the pill and tail minimally, nothing more: first try sideways push and a slanted tail so the tail runs between heads (on the centre line about 40-60 units sideways clears (3,3) and (4,3)/(3,4)); raise the lift above 115 only on tiles where the pill itself would cover a head (a head at 87 above the tile needs about 135+). Keep 115 and the below-rule everywhere it clears. Clamp inside the stage. Update the doc comments.
3 If some tiles cannot be cleared on a frame, stop and list them (tile, frame, head) in the report; do not weaken the test.
4 Report per frame whether (4,4) with heads on (3,3) and (4,2) clears, and which tiles deviate from 115 and by how much.
5 Run dart analyze and dart format on your files.
allow: packages/party_host/lib/src/city/art/city_gate.dart · packages/party_host/test/city/art/city_gate_test.dart
check: format analyze
report: docs/briefs/m17/map3fix/f5b-report.md
