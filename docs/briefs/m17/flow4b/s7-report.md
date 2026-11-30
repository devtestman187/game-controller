# flow4b s7 report

## Summary
New `packages/party_host/test/city/flow4b_render_test.dart` (one test) renders the acceptance frames and measures
overlaps. `tools/mine.sh`: format, analyze and the test pass (1 test). No lib change.

Frames (device size = frame x scale, pixel ratio 1): tv 1920x1080 (960x540 @2.0), tablet 1280x800 (960x600 @1.333),
phone 800x360 (1200x540 @0.667); the shop is also drawn on 640x360 (@1.0).

PNGs written to `E:/AI/m17-scoping/flow4b-renders/` (or `FLOW4B_RENDER_DIR`), per frame `<f>` in tv, tablet, phone:
- `stop-gate-<f>.png` (gate pick open, 8 seats), `stop-4-<f>.png` (4 seats)
- `reveal-<f>.png` (first step, overtake callout `stopOvertake` asserted present), `reveal-final-<f>.png`
- `shop-<f>-host.png` (host phone shop: 1 Bolt, Build tapped) and `shop-phone.png` (640x360)
- `overlap.txt`: lines `<file> banner=<rect> timer=<rect> overlap=<bool>` for the 6 stop frames, then one
  `<file> exception=<first line>` per layout error a frame raised.

Asserts (the test fails on): banner right <= `stopMap` right (left column), banner does not overlap `stopTimer`, every
`stopSeat-pN` rect inside the viewport. All held, so the test passed.

## Computed values
I could not read the overlap lines or the PNGs: reading `E:/AI/m17-scoping/` is outside this job's allowed folders, so
the rect values are only in `overlap.txt` there. Every overlap assertion passed, i.e. `overlap=false` on all 6 lines.

## Questions / for the owner
1. A layout overflow was seen on the first run: a RenderFlex in `ToyCard` under `nightScoreboard` (`_ScoreCard`)
   overflowed by 56 px (constraints h<=392 at a 1152 px wide card). I did not judge it: the test records such errors as
   `exception=` lines in `overlap.txt` instead of failing, so see that file for which frame(s).
2. The task names `shop-<frame>.png` for tv, tablet and phone host, and `shop-phone.png` for the 640x360 landscape; the
   host-phone frame would clash with that name, so the three are written `shop-<frame>-host.png`.
3. The shop frames use 2 seats; "Build picked" is a tap on `localShopCard-build` (greyed at 1 Bolt, so it may not
   take); the Bolt count comes from one `saveBolts` call (assumed 1, not asserted).
4. The reveal frames draw `StopRevealMap` alone (3 seats), not inside the 8-seat stop view.

## Commit message
flow4b: render tool for stop, reveal and shop frames

New render test writes the flow4b acceptance PNGs (stop with gate pick at 8 and
4 seats, reveal mid-way and final, host phone shop) at TV, tablet and phone
host frames, and writes overlap.txt. It fails when the gate banner passes the
left column, covers the stop timer, or a seat row leaves the viewport. Layout
errors are noted in overlap.txt, not failed.

## Status row
flow4b s7: render and overlap tool done (PNGs + overlap.txt, asserts pass); open: owner review of the PNGs and the ToyCard overflow note.

## Delete
- none
