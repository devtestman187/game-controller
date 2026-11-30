# hud4c r report

## Files changed
- packages/party_host/test/city/hud4c_render_test.dart (new): one rig. TV look, `setUpAll(loadLookFonts)`, CityStopView mounted in the host frame body at 960x540@2.0, 960x600@1.333 and 1200x540@0.667, with 4 and 8 seats. It takes a PNG from a RepaintBoundary of `open` (some seats locked: 2 of 4, 5 of 8) and `reveal`, and at 8 seats `banner` (open pick, gate banner above the map). That is 5 PNGs per frame, 15 in all, named `hud-<seats>-<frame>-<kind>.png`. They go to `HUD4C_RENDER_DIR`, default `E:/AI/m17-scoping/hud4c-renders`, made when missing. Without the folder the test still renders and checks.
- Checks per picture: every FlutterError (overflow included) is collected through `FlutterError.onError` and must be empty. `stopTimer` is found exactly once. The title, dial, legend and locked-in rects from `cityHudRects`, moved by the map slot's origin, stay inside the `stopMap` slot and do not meet the Bolts strip (y >= 930 units). `hud4c-overlap.txt` gets one line per PNG: file name and the four rects.

## Computed values
- secondsLeft 14 and game 2 (arbitrary display values); totalSeconds is the view's default 30 (stopDuration). Locked seats 2 of 4 and 5 of 8. Strip top 930 units.

## Checks
- tools/mine.sh: OK (format, analyze, 1 test).

## Questions / not verified
- I could not read E:/AI/m17-scoping/hud4c-renders (no permission for that path in this session), so I did not confirm that the 15 PNGs and hud4c-overlap.txt are there. The test ran once under mine.sh with the default folder. The test expects 15 overlap lines.
- The rig's rects skip the timeUp caption, as the brief names four rects. The mount test already covers tiles, pills and markers; this rig does not repeat them.

## Commit message
hud4c: acceptance render rig for the HUD (3 frames, 4 and 8 seats)

New test hud4c_render_test.dart mounts CityStopView at the TV, tablet and
phone host frames with 4 and 8 seats and saves PNGs of the open pick, the
reveal and (8 seats) the gate banner to HUD4C_RENDER_DIR. It fails on any
FlutterError or overflow, a stopTimer count other than 1, or a HUD rect
that leaves the map slot or meets the Bolts strip, and writes
hud4c-overlap.txt with the rects. No lib change.

## Status row
hud4c r: render rig done (15 PNGs and overlap file written by the test); side-by-side acceptance review still open.

## Delete
- none
