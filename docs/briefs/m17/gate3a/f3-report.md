# gate3a f3 report

tests-first: exempt test-only fix of existing tests.

## Files changed
- packages/party_host/test/city/city_stop_gate_pick_test.dart: the frames carry their scale and device size, the tap-target check is corrected, the frame loop runs in both looks.

## What was done
1. Frames are now `(device, frame, scale)`: 800x360 -> 1200x540 at 0.667, 1280x800 -> 960x600 at 1.333, 1920x1080 -> 960x540 at 2.0. The real `HostFrame` computes `min(w/960, h/540)`, so a device of frame x scale gives back the frame. The test asserts `HostFrameInfo` scale (0.001) and frame size (1 px) equal the table's.
2. Tap target: `tester.getRect` is in device px, and the device pixel ratio is 1 (pumpHost), so it is already real dp. The old `rect.height * scale` counted the scale twice. The check is now `_isTapTarget(rect)`: height and width >= 48 - 0.05. A new plain test shows 24x24, 48x24 and 24x48 fail and 48x48 passes. I did not divide by the scale: that would be wrong here, since the FittedBox has already applied it.
3. The frame loop runs under `forEachLook` (menu, then TV) with `pumpHostLook`; overflow and tap checks run in each look. The other two cases use the menu look at the first frame, as before.

## Computed values
- Scales: 800/960=0.833, 360/540=0.667 -> 0.667; 1280/960=1.333, 800/540=1.481 -> 1.333; 1920/960=2, 1080/540=2 -> 2.0.
- Tap minimum: 48 - 0.05 = 47.95 dp.

## Checks
- tools/mine.sh: format, analyze, 6 tests in packages/party_host PASS (1 new helper test, 3 frames x both looks, 2 unchanged cases).
- No real defect showed in the panel: every card is >= 47.95 dp in all three frames and both looks, with no overflow.

## Questions / suggestions
- The brief says "dp = px / scale". With a real HostFrame and dpr 1 the rect is already in dp, so no conversion; the old multiplication was the bug. stop_view_test.dart:236 multiplies by the scale because it fakes HostFrameInfo without a FittedBox, so there it is right.
- Dropped the `host_harness.dart` import (now unused; `pumpHostLook` comes from all_looks.dart).

## Commit message
gate3a f3: gate pick test uses real frame scales and both looks

The frames now carry device size and scale, and the test asserts the
scale HostFrame reports. The tap-target check no longer multiplies a
device-px rect by the scale; a 24 px card fails it. The frame loop runs
in the menu and TV looks.

## Status row
gate3a f3: gate pick test checks real frame scales, true 48 dp tap targets and both looks; nothing open.

## Delete
- none

## Self-check (review-rules part A, added by the driver after review)

1. Setups: test-only change to the gate pick tests; no host variant changed.
2. Kept state: not affected.
3. Pause, host away, "Get ready", a dropped link: not affected.
4. Stayed in the allowed file.
5. No stop was needed.
6. Looks and frames: as the job's tests say (f3 runs every look at the three device sizes); f1 has no UI.
