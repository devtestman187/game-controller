## Summary
Host phone shop panel now stays left of the Thumby side rect (frame.width - extraW .. frame.width) in a side frame; new real-HostFrame test fails on the base and passes. Measured: side rect x 960-1200 at 1200x540; base panel x 900-1200.

# stop3bfix t1 report

## Files
- packages/party_host/lib/src/ui/city_stop_view.dart: with a localPanel in a side frame, the body gets right padding of `HostFrameInfo.extraW`; otherwise unchanged (232 lines).
- packages/party_host/test/city/stop_view_thumby_test.dart (new): both looks x 3 frames in the real HostFrame; panel, map, timer and seat stay left of the side rect.

## Values
- Frames (device -> frame, scale): 800x360 -> 1200x540 @0.667; 1280x800 -> 960x600 @1.333; 1920x1080 -> 960x540 @2.0.
- 1200x540: extraW = 240, side rect x 960-1200. Base panel drawn at x 900-1200 (from the brief); the test failed there with "<= 960.5" on `panel`. After the fix the panel's right edge is at most 960.5 (the test passes in both looks).
- 960x600: extraH = 60, under the 120 px edge minimum, so the spot is corner, not strip. 960x540: corner.
- Tolerance 0.5 frame px for the scale's rounding.

## Checks
- New test failed on the base (1200, menu look, panel), passes now. stop_view_test.dart and city_stop_mount_test.dart pass (the 48 dp lock test included): 29 tests in the three files.
- tools/mine.sh: see the final answer.

## Questions
1. The brief expects strip for no frame here; 960x600 gives corner (extraH 60 < 120). The strip branch of the test's switch is therefore not reached by these frames; kept for completeness of the spot enum.
2. The existing stop_view_test.dart builds HostFrameInfo by hand; its 1200 frame with a panel now reserves 240 px too, and its assertions still pass.

## Commit message
stop3bfix t1: keep the host phone shop out of Thumby's side space

CityStopView pads its right edge by HostFrameInfo.extraW when a local
panel is shown in a side frame, so the panel, map, timer and seats stay
left of the column Thumby takes. New stop_view_thumby_test checks it in
both looks at 1200x540, 960x600 and 960x540.

## Status row
stop3bfix t1: host shop panel keeps out of Thumby's side rect (done); strip and corner get no layout, Thumby is still not drawn (open).

## Delete
- none
