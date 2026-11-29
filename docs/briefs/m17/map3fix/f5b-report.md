## Summary

STATUS: stopped. Three tiles cannot be cleared on any frame (brief step 3). The strict test stays strict and fails on them.

- city_gate.dart: the pill and tail are now placed by a search (`_place`). It starts at the spec place (115 units, below when gx+gy > 12, pushed outward by half the width). If the pill or tail covers a head of the brief's head set, it tries every mix of extra lift and sideways push (4-unit steps, at most 100 steps in all), cheapest first, then the same on the tile's other side. The tail slants from the pill to the tile. New public `cityGateMarkerTail` (the test needs the tail triangle). Pill stays inside the stage.
- city_gate_test.dart: the clearance test now uses the full head set (every tile 0-5 of every other road and lane, tiles 0..g-1 of the gate's road; raise 27, radius 30) against the pill and the tail triangle, on all 40 tiles and 3 frames, and lists every miss.

## Tiles that cannot be cleared (all three frames, closed and open)

Within 400 units of extra lift and push, either side of the tile:
- pepper-park tile 2 (8,9): tail covers pepper-park tile 0 (9,10) on TV and tablet; lane tile 0 (8,10) on the phone host.
- pepper-park-lane tile 2 (7,9): tail covers lane tile 0 on TV and tablet; lane tile 1 on the phone host.
- pepper-park-lane tile 3 (7,8): pill covers pepper-park tile 0 (also lane tile 0 on the phone host); tail covers pepper-park tile 2 and lane tile 0 on TV and tablet, lane tiles 1 and 2 on the phone host.

Cause: the heads at (0,+33), (±60,+3) of the tile wall in the tail on the pepper-park side (the gaps are about 7 units), and the way up is blocked by (0,-87) and the pill. All of these need a head on tile 0 or 1 of the same road while the gate stands on tile 2 or 3.

## Gate on (4,4) (cog-hill tile 3) with heads on (3,3) and (4,2): clears on all three frames

Pill centre against the tile centre, in stage units (default is dx +122/+142/+271 and dy -115):
- TV 960x540@2.0: dx -94, dy -135 (width 245).
- Tablet 960x600@1.333: dx -62, dy -163 (width 284).
- Phone 1200x540@0.667: dx -69, dy -171 (width 542).

## Tiles that moved from the spec place (closed pill; dy -115 above, +115 below; dx = ±half width except as noted)

Computed values are for TV / tablet / phone host. Only changes are listed.
- cog-hill 2: dy -183/-171/-259, dx 70/66/99 (sideways pushed to the other side). cog-hill 3: see above. cog-hill 0 and 4: phone only, dy -167.
- candy-harbour 4: dy -255/-267/-323. candy-harbour 3: tablet dy -223, phone dy -283. candy-harbour 2: phone dy -167.
- pepper-park 3: dx 226 on all frames (pushed past the default 122/142/271 on TV and tablet).
- lantern-ridge 1: dy -135 (TV, tablet), phone -167. lantern-ridge 3 and 4: dy -183/-171/-259.
- cog-hill-lane 2: TV dy -183, phone dx 303. cog-hill-lane 3: dx 270/290/363. cog-hill-lane 4: dy -163/-163/-171.
- candy-harbour-lane 1 and 4: phone only, dy +203.
- pepper-park-lane 4: dx -226 (TV, tablet), phone dy +119.
- lantern-ridge-lane 1: dx -38/-38/-43 (default would be about -122). lantern-ridge-lane 4: dx -38 (TV), dy -147 (tablet), dy -231 (phone). lantern-ridge-lane 2 and 3: phone dy -167.
- Everything else is at 115 and half-width outward.

## Other tests now failing (they encode the old place; not touched)

- "a below-tile gate marker pill covers only the tiles listed as known": the set of covered tiles changed.
- "the gate marker pill sits half its width outward ...": the pill is now pushed further or the other way on the tiles above.
Both need a decision (new known list; a new rule for the push) once the three tiles are settled.

## Problems for the driver

1. city_gate.dart is about 480 lines: over the 400 limit. The search (`_place`, `_placementAt`, `_inStage`, `_headsToClear`, `_headHit`) belongs in a new file such as city_gate_placement.dart. I could not create one (allow: lists two files).
2. The search is run on every paint and every call of `cityGateMarkerRect`; early exit makes it cheap except on the three infeasible tiles.
3. Plaza name and Bolts strip are not in the search (the constants are private to city_marks.dart); the test checks them and passed on them (no failure listed for them).
4. Scratch files `tmp_covers.txt` and `tmp_dump.txt` sit in the repository root (my debug output; the shell refused `rm`). Delete them.

## Self-check

1. Hosts: TV, tablet and phone host frames in the test; joined phone and older peer are untouched.
2. Kept state: none.
3. Pause, away, results: painted marker only.
4. Stayed inside allow: (plus the two scratch files in the root).
5. Stopped on: pepper-park tile 2, pepper-park-lane tiles 2 and 3 cannot be cleared; city_gate.dart is over the size limit and needs a split file.
6. Looks: geometry in stage units; no fixed pixel height.

## Commit message

f5b: gate marker search clears token heads (3 tiles still blocked)

Pill and tail are placed by a search that starts at the spec place and
moves by lift and sideways push until no token head of any road is
covered. Test uses the full head set on all frames. Three pepper-park
tiles cannot be cleared; two older placement tests need new expectations.

## Status row

map3fix f5b: gate placement search clears 37 of 40 tiles incl. (4,4) on all frames; open: pepper-park 2, pepper-park-lane 2 and 3 cannot clear, city_gate.dart needs a split (about 480 lines), two old placement tests need new expectations.

## Delete

- none
