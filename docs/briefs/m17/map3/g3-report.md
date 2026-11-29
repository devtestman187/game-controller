# map3 g3 report

tests-first: exempt for the fill tests (behaviour already correct). The clamp test could NOT be made to fail without the clamp: on every road tile 0-4 of all 8 roads, open and closed, on the TV, tablet and phone frames, the pill and its 4-unit shadow already stay inside the stage. The vertical clamp is therefore a guard that changes nothing today.

## Files changed
- packages/party_host/lib/src/city/art/city_gate.dart: `_markerRect` also clamps vertically (pill top and bottom plus the sticker drop); `_tick` bare numbers are named private consts (same drawing); docs say the tail reaches the tile and the pill clears the tokens on the tile and the one before it.
- packages/party_host/test/city/art/city_gate_test.dart: new tests for the stage containment (with shadow), the below-tile cover set, the outward-by-half-width rule, and the closed/open pill fill pixels; token-cut doc reworded.
- packages/party_host/test/city/art/city_tiles_test.dart: probe above centre is 4 px (was 8; a tile's diamond is 15 px centre to corner at 0.5 px per unit).
- packages/party_host/test/city/art/city_marks_test.dart: the two 12 px tests say font 12 px, cap height 8.4 px (0.7 of the font); numbers unchanged.

## Findings (not hidden)
A below-tile pill (gx+gy > 12) does reach into other tiles. All on the Pepper Park side, found on some frame; pinned in `_knownBelowTileCovers` so a new one fails:
- pepper-park tile 0 covers house 11,12
- pepper-park tile 1 covers houses 11,11, 11,12, 12,11
- pepper-park tile 3 covers road tile 9,10 (tile 0 of the same road)
- pepper-park-lane tile 3 covers road tiles 9,10 and 8,10 (lane tile 0 is 8,10)
- pepper-park-lane tile 4 covers road tiles 8,10 and 7,10
The pill never covers the Plaza name, a token head of the gate's tile or the previous tile, or the Bolts strip (existing test, still green). The Plaza name rect is exposed by the test's own constants, not by cityMarks.
The outward-by-half-width rule holds for gx != gy: the centre is half the width outward, or just outward when a stage edge moved it.

## Computed values
Fill probe: pill left + 0.2 of its height, pill centre y; tolerance 24 per channel (same as city_tiles_test). Edge slack 0.001 logical px. No other computed expectations.

## Questions
1. Should the Pepper Park below-tile overlaps (above) be fixed in a later job? They are listed, not hidden.

## Commit message
map3 g3: vertical clamp for the gate marker, named tick consts, fill tests

Clamp the marker pill (and its sticker shadow) inside the stage vertically;
a no-op on every current road tile and frame. Name the tick's numbers. Add
tests for stage containment, the outward rule, the known below-tile covers
and the pill fills. Probe in city_tiles_test is 4 px; marks test names say
cap height.

## Status row
g3: vertical clamp, tick consts, fill/containment/outward tests done; open: Pepper Park below-tile pills cover some house/road tiles (pinned in test).

## Delete
- none
