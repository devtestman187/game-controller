# map3fix2 report (test-only, inline batch, no runner)

Base bcfbad7a, code commit 41270d41. Nothing under packages/*/lib changed. Not pushed, tagged or built.

## What changed (packages/party_host/test/city/art/)
- city_render_fixture.dart (j1): every gate fixture is a real-play state on the 8-player board (gatePlayers 4 -> 8, so lanes hold tokens): one token per road; the gate road's token on gate tileIndex - 1 (tile 0 for a gate on tile 0, where the game leaves the token on the start tile); the gate road built to tileIndex, so the gate tile is unbuilt (fixtureSnapshot takes a `built` override); no duplicate seat tokens, no repeated Bolts card. Centre shot: gate Cog Hill tile 3 (4,4), road token on tile 2 (4,3), cog-hill-lane token on its tile 0 (4,2). New helper gateStateFor(road, tile, othersTile:, tokenTiles:). Comments at the old :27 and :44 fixed. Frames unchanged: TV 960x540@2.0, tablet 960x600@1.333, phone 1200x540@0.667.
- city_token_tile_test.dart: the "next tile" painter check is skipped for a road with nothing built (token on start tile 0, the edge shot); the rest unchanged and passing.
- city_render_test.dart: test titles only.
- city_gate_head_test.dart (j2, new): (a) passing: every gate state (8 roads x tiles 0-4) is a real-play state; (b) the strict head test, SKIPPED (fails).
- j3: all 24 acceptance PNGs re-rendered into E:/AI/m17-scoping/map3-renders/ (tv/tablet/phone-{2,4,6,8}p, gate-{upper,lower,edge,centre}-{tv,tablet,phone}).

## Head test: FAILS, committed with skip
Test: for each frame, each of the 8 roads, each gate tile 0-4, with every other road's token tried on tile 0-5 (720 states): the pill with its sticker shadow and the tail (triangle from the pill edge to the gate tile centre) must not touch any token head (radius 30 units, centre raised 0.9 radii, the painter's own geometry). Skip reason is in the file. 69 of 120 (frame, road, tile) cases fail; "by pill" or "by tail" says what covers the head. Cases (frame | gate -> covered heads):
```
phone | gate candy-harbour tile 0 -> [candy-harbour tile 0 by tail]
phone | gate candy-harbour tile 2 -> [candy-harbour tile 1 by tail]
phone | gate candy-harbour tile 3 -> [candy-harbour-lane tile 1 by tail]
phone | gate candy-harbour tile 4 -> [candy-harbour-lane tile 2 by tail]
phone | gate candy-harbour-lane tile 0 -> [candy-harbour-lane tile 0 by tail]
phone | gate candy-harbour-lane tile 1 -> [candy-harbour-lane tile 0 by tail]
phone | gate candy-harbour-lane tile 4 -> [candy-harbour-lane tile 3 by tail]
phone | gate cog-hill tile 0 -> [cog-hill tile 0 by tail, cog-hill tile 0 by tail, cog-hill-lane tile 0 by tail]
phone | gate cog-hill tile 2 -> [cog-hill-lane tile 1 by tail, cog-hill-lane tile 2 by tail]
phone | gate cog-hill tile 3 -> [cog-hill-lane tile 0 by pill]
phone | gate cog-hill tile 4 -> [lantern-ridge-lane tile 3 by tail, lantern-ridge-lane tile 4 by tail]
phone | gate cog-hill-lane tile 0 -> [cog-hill-lane tile 0 by tail]
phone | gate cog-hill-lane tile 3 -> [cog-hill tile 0 by pill, cog-hill tile 2 by pill]
phone | gate lantern-ridge tile 0 -> [lantern-ridge tile 0 by tail]
phone | gate lantern-ridge tile 1 -> [lantern-ridge tile 0 by tail, lantern-ridge tile 0 by tail, lantern-ridge-lane tile 0 by pill]
phone | gate lantern-ridge tile 3 -> [lantern-ridge tile 2 by tail, lantern-ridge tile 2 by tail, lantern-ridge-lane tile 0 by pill, lantern-ridge tile 2 by tail, lantern
phone | gate lantern-ridge tile 4 -> [lantern-ridge tile 3 by tail, lantern-ridge tile 3 by tail, lantern-ridge-lane tile 0 by tail, lantern-ridge tile 3 by tail, lantern
phone | gate lantern-ridge-lane tile 0 -> [lantern-ridge-lane tile 0 by tail]
phone | gate lantern-ridge-lane tile 1 -> [lantern-ridge tile 1 by tail]
phone | gate lantern-ridge-lane tile 2 -> [lantern-ridge-lane tile 1 by tail]
phone | gate lantern-ridge-lane tile 3 -> [lantern-ridge-lane tile 2 by tail]
phone | gate lantern-ridge-lane tile 4 -> [lantern-ridge tile 4 by tail]
phone | gate pepper-park tile 0 -> [pepper-park tile 0 by tail]
phone | gate pepper-park tile 2 -> [pepper-park-lane tile 0 by tail]
phone | gate pepper-park-lane tile 0 -> [pepper-park-lane tile 0 by tail]
phone | gate pepper-park-lane tile 2 -> [pepper-park-lane tile 1 by tail]
phone | gate pepper-park-lane tile 3 -> [pepper-park tile 0 by pill, pepper-park-lane tile 2 by tail, pepper-park-lane tile 2 by tail]
tablet | gate candy-harbour tile 0 -> [candy-harbour tile 0 by tail]
tablet | gate candy-harbour tile 1 -> [candy-harbour tile 0 by tail]
tablet | gate candy-harbour tile 3 -> [candy-harbour tile 2 by tail]
tablet | gate candy-harbour tile 4 -> [candy-harbour-lane tile 3 by tail]
tablet | gate candy-harbour-lane tile 0 -> [candy-harbour-lane tile 0 by tail]
tablet | gate cog-hill tile 0 -> [cog-hill tile 0 by tail]
tablet | gate cog-hill tile 2 -> [cog-hill-lane tile 0 by tail]
tablet | gate cog-hill tile 3 -> [cog-hill-lane tile 0 by pill]
tablet | gate cog-hill-lane tile 0 -> [cog-hill-lane tile 0 by tail]
tablet | gate cog-hill-lane tile 2 -> [cog-hill-lane tile 1 by tail]
tablet | gate cog-hill-lane tile 3 -> [cog-hill tile 0 by pill, cog-hill-lane tile 2 by tail, cog-hill tile 2 by pill, cog-hill-lane tile 2 by tail, cog-hill-lane tile 2 
tablet | gate lantern-ridge tile 0 -> [lantern-ridge tile 0 by tail]
tablet | gate lantern-ridge tile 1 -> [lantern-ridge-lane tile 0 by pill]
tablet | gate lantern-ridge tile 3 -> [lantern-ridge-lane tile 0 by pill, lantern-ridge-lane tile 1 by tail, lantern-ridge-lane tile 2 by pill]
tablet | gate lantern-ridge tile 4 -> [lantern-ridge-lane tile 2 by tail, lantern-ridge-lane tile 3 by pill]
tablet | gate lantern-ridge-lane tile 0 -> [lantern-ridge-lane tile 0 by tail]
tablet | gate lantern-ridge-lane tile 1 -> [lantern-ridge-lane tile 0 by tail]
tablet | gate lantern-ridge-lane tile 4 -> [lantern-ridge-lane tile 3 by tail]
tablet | gate pepper-park tile 0 -> [pepper-park tile 0 by tail]
tablet | gate pepper-park-lane tile 0 -> [pepper-park-lane tile 0 by tail]
tablet | gate pepper-park-lane tile 3 -> [pepper-park tile 0 by pill, pepper-park tile 2 by tail]
tv | gate candy-harbour tile 0 -> [candy-harbour tile 0 by tail]
tv | gate candy-harbour tile 1 -> [candy-harbour tile 0 by tail]
tv | gate candy-harbour tile 3 -> [candy-harbour tile 2 by tail]
tv | gate candy-harbour tile 4 -> [candy-harbour-lane tile 3 by tail]
tv | gate candy-harbour-lane tile 0 -> [candy-harbour-lane tile 0 by tail]
tv | gate cog-hill tile 0 -> [cog-hill tile 0 by tail]
tv | gate cog-hill tile 2 -> [cog-hill-lane tile 0 by tail]
tv | gate cog-hill tile 3 -> [cog-hill-lane tile 0 by pill]
tv | gate cog-hill-lane tile 0 -> [cog-hill-lane tile 0 by tail]
tv | gate cog-hill-lane tile 2 -> [cog-hill-lane tile 1 by tail]
tv | gate cog-hill-lane tile 3 -> [cog-hill tile 0 by pill, cog-hill-lane tile 2 by tail, cog-hill tile 2 by pill, cog-hill-lane tile 2 by tail, cog-hill-lane tile 2 by t
tv | gate lantern-ridge tile 0 -> [lantern-ridge tile 0 by tail]
tv | gate lantern-ridge tile 1 -> [lantern-ridge-lane tile 0 by pill]
tv | gate lantern-ridge tile 3 -> [lantern-ridge-lane tile 0 by pill, lantern-ridge-lane tile 1 by tail, lantern-ridge-lane tile 2 by pill]
tv | gate lantern-ridge tile 4 -> [lantern-ridge-lane tile 2 by tail, lantern-ridge-lane tile 3 by pill]
tv | gate lantern-ridge-lane tile 0 -> [lantern-ridge-lane tile 0 by tail]
tv | gate lantern-ridge-lane tile 1 -> [lantern-ridge-lane tile 0 by tail]
tv | gate lantern-ridge-lane tile 4 -> [lantern-ridge-lane tile 3 by tail]
tv | gate pepper-park tile 0 -> [pepper-park tile 0 by tail]
tv | gate pepper-park-lane tile 0 -> [pepper-park-lane tile 0 by tail]
tv | gate pepper-park-lane tile 3 -> [pepper-park tile 0 by pill, pepper-park tile 2 by tail]
```
Reading: (1) a gate on tile 0 always has its own road's token on the gate tile and the tail tip lands on it (all roads, all frames, real play). (2) The gate road's own token one tile back is hit by the tail on many tiles. (3) Neighbour-lane tokens near the centre-line gates are hit by the pill (cog-hill tile 3 and cog-hill-lane tile 3, lantern-ridge tiles 1/3/4, pepper-park-lane tile 3). The three owner shots (cog-hill 2, pepper-park 2, edge) show no overlap only where the fixture's lane token happens to sit clear; the centre shot (cog-hill 3 with lane token on (4,2)) is a failing case on all 3 frames (cog-hill-lane tile 0 by pill). Caveat: the test assumes scale 1 (pixelRatio = frame ratio, head radius 30 x unit); the lib's 24 dp minimum head cannot exceed that on these frames. A fix needs a lib change (city_gate.dart placement) and is for the next batch; then remove the skip.

## Checks
- flutter test of city_gate_head, city_render, city_token_tile: passed (head test skipped); dart analyze test/city/art clean.
- Uncached `bash tools/check.sh --no-cache`: All checks passed (854s, 0 cached), on tip 41270d41.
- RELEASE-NOTES.md: content unchanged (test-only), one STATUS line added. job-metrics/agent-cost: not applicable (inline batch, no runner, no workers, no waiters).
- Fixed, unverified: none (no app change). Failure class: none. Proposed lessons: 0.
- Tool calls: driver about 40, waiters 0. Hand-fixes: 0.
- Owner decision needed: the gate marker placement does not clear real-play heads in 69 of 120 cases; the PNGs now show real states, judge them, then a lib batch fixes placement and removes the skip.

## Process sweep
ORPHAN 59740 flutter_tester 133653s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
no background command of mine is still running
