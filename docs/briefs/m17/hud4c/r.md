job: hud4c r — acceptance render rig for the HUD: 3 frames, 4 and 8 seats, open, reveal and gate banner, failing on any overflow
stop: no lib change; no change to existing tests; the rig writes PNGs outside the repo only through an environment variable; no protocol, wire or snapshot change (MatchSnapshot.version stays 2, maxCards stays 6); American English
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/hud4c/SPEC.md (Frames, The four pieces) · packages/party_host/test/city/city_hud_mount_test.dart:60-200 (the mount rig: boardFor snapshot, seats, banner, _pump at the three frames) · packages/party_host/test/city/flow4b_render_test.dart:60-110,300-344 (how a PNG is taken from a RepaintBoundary and the render dir is made, how an overflow fails the test) · packages/party_host/test/support/toy_fonts.dart
changes: hud4c_render_test (new test file, no lib change)
model: sonnet
turns: 60
expected-min: 35
tests-first: exempt a render rig; it passes when the renders are clean
touch-target: exempt non-interactive display
do:
1 New test file packages/party_host/test/city/hud4c_render_test.dart (setUpAll(loadLookFonts), TV look, forEachLook is not needed): mount CityStopView directly in the host frame body with no local shop panel, as city_hud_mount_test.dart does, at the TV, tablet and phone host frames (960x540@2.0, 960x600@1.333, 1200x540@0.667) with 4 and 8 seats, and take a PNG of each from a RepaintBoundary: open pick with some seats locked (hud-<seats>-<frame>-open.png), the reveal (the static map with reveal set: hud-<seats>-<frame>-reveal.png) and, at 8 seats, with the gate banner above the map (hud-8-<frame>-banner.png). Files go to the folder named by the environment variable HUD4C_RENDER_DIR, default E:/AI/m17-scoping/hud4c-renders, made when missing (as flow4b_render_test.dart does; without the folder the test still renders and checks).
2 The test fails on any FlutterError or overflow reported while pumping (collect FlutterError.onError and expect none), on a stopTimer count other than 1, and on a HUD rect (from cityHudRects, moved by the map slot's origin) meeting the Bolts strip band or leaving the slot. Add a line per PNG to hud4c-overlap.txt in the same folder: file name and the four HUD rects.
3 Run it once with the default folder so the PNGs exist, then run dart analyze on the file and fix every info.
allow: packages/party_host/test/city/hud4c_render_test.dart
check: format analyze
report: docs/briefs/m17/hud4c/r-report.md
