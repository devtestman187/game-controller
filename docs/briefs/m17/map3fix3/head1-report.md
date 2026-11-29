PASS — head1: gate head test un-skipped and extended, tile-0 gate renders added. No lib clash found.

## Files changed
- `packages/party_host/test/city/art/city_gate_head_test.dart`: skip, `_skipReason`, tail geometry and `_tailShare` removed. 7 tests, all strict, all pass.
- `packages/party_host/test/city/art/city_render_fixture.dart`: `gateTile0Shots`, the closed gate on tile 0 of `cog-hill` and of `lantern-ridge-lane`. `gateStateFor` already left the token on tile 0 with nothing built.
- `packages/party_host/test/city/art/city_render_test.dart`: one test per frame that renders both tile-0 shots.
- `city_token_tile_test.dart`: not touched.

## What the head test checks
Per frame (tv, tablet, phone), road (8), gate tile 0-4, other roads' tokens on tile 0-5:
1. Pill with its sticker shadow (open and closed) misses every token head and its seat ring (ring radius 1.24 × head radius, applied to all tokens). The head radius is 30 units.
2. The closed sign (pole rect, triangle, which holds the "!") misses the head of the gate road's own token, on tile `max(0, tile-1)`. For tile 0 that is the standing token. Other roads' tokens are not asserted.
3. The rect is the same on every call, sits at tile center + table anchor, lies inside `stage.rect`, and its shadow ends above y 925.
4. The pill misses the Plaza pill, the district name pills (TV/tablet), the HUD rooms and the roof zones. The pill and the name pills both include their sticker shadow.
5. Phone frame: every badge digit is 12 physical px or more (`cityBadgeFontPx × ratio`). Every badge disc (`cityBadgeRect`) misses the gate pill and the Plaza pill.
6. Phone frame: no token head, ring or badge on any road tile 0-5 covers the Plaza pill.

## Computed values
- Other roads' tokens overlapping a sign: 75 hits in total. They are summed over 3 frames, 8 roads, tiles 0-4 and others on tiles 0-5, so the same overlap is counted once per `others` tile. This is expected, because tokens are painted over the gate art.
- Head radius 30 × unit. Unit is 0.5 on all 3 frames: min(960/1920, 540/1080) = 0.5, min(960/1920, 600/1080) = 0.5, min(1200/1920, 540/1080) = 0.5.
- States: 3 frames × 8 roads × 5 tiles × 6 others × 2 (open/closed) = 1440 pill states.

## Decisions to review
- Roof zone: the brief says "district blocks expanded 70 units up". I used the convex hexagon around the 2x2 block diamond and the same diamond lifted 70 units, the same shape `gate_anchor_search_test.dart` uses. A plain bounding box expanded 70 up is looser and failed 7 phone cases (cog-hill tile 2, pepper-park tile 2, cog-hill-lane tile 0 and 1, pepper-park-lane tile 1 and 2). I judged those false positives, because the table was built against the hull.
- Render names: the brief names `gate-tile0-{tv,tablet,phone}`. I wrote the corner road as `gate-tile0-<frame>.png` and the lane as `gate-tile0-lane-<frame>.png`, one PNG per shot, because one board holds one gate.

## Checks
- `tools/mine.sh`: OK, 20 tests, format and analyze clean on party_host (7 head tests, 13 render tests).
- PNG file list with sizes: not produced. My tools can't list `E:/AI/m17-scoping/map3-renders` (outside the workspace). The render test wrote all 30 names there. The 24 old ones are `{tv,tablet,phone}-{2,4,6,8}p`, `gate-{upper,lower,edge}-<frame>` and `gate-centre-<frame>`. The 6 new ones are `gate-tile0-<frame>` and `gate-tile0-lane-<frame>`. The driver should run `ls -l` there.

## Questions
1. Should the roof check be the looser bounding box? It would fail on the 7 phone cases above and need a table change.
2. Are the lane-shot names OK?

## Commit message
head1: un-skip gate head test, extend it, add tile-0 gate renders

The gate head test now runs with no skip and checks the pill (open and
closed) against every token head and ring, the sign against its own road
token, the table anchor, the stage and strip limits, the name pills, roofs,
HUD rooms and the phone badges. The fixture gets tile-0 gate shots and the
render test writes gate-tile0 PNGs for the corner road and the lane.

## Status row
head1 done: gate head test un-skipped and strict, passes on all 3 frames; tile-0 gate renders added; open: owner review of the 30 PNGs.

## Delete
- none
