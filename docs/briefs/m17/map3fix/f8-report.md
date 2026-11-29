# f8 report

STATUS: stopped on step 1 (Plaza probe); step 2 done.

## Files changed
- packages/party_host/lib/src/city/art/city_props.dart: new public `cityLampSpec` (heightTiles 0.5, poleUnits 6.0, discUnits 14.0); the painter uses it. `_lampCentreUnits` stays private. Drawing unchanged.
- packages/party_host/test/city/art/city_props_test.dart: the three copied lamp constants removed; the tests use `cityLampSpec`.
- packages/party_host/test/city/art/city_overlay_painter_test.dart: unchanged (net), see below.

## Step 2 proof
With `heightTiles: 0.9` the clearance tests fail on the TV and the tablet (`keeps every district lamp clear of every name pill`, 2 failures). Restored to 0.5.

## Step 1: stopped, no probe point exists
Menu/TV look, 960x540: Plaza tile (cog-hill index 5) centre (480, 230), tile width 60 (diamond x 450-510, y 215-245).
cityNamePillRects(phone: true, pixelRatio: 1).first = (359.4, 210.7, 600.6, 241.3), which covers the whole diamond but its bottom tip (y 241.3-245).
The only free point I found, (480, 243.2), reads 0x211a58 (dark, not tray 0x3d3592 or cream 0xffefd0): outline/shadow, so it cannot show the tile fill. 6 px above (inside the pill) it reads paper 0xfff6e3.
So no point of the Plaza tile outside the phone pill shows its fill; the check cannot be made as briefed with a single probe. Also the brief says "expect the renders to differ", but lib draws the Plaza as 5 built, so 6 vs 5 must be equal; a probe test would assert equal and not-cream.
Options: compare the whole tile bounding box outside the pill rects (still only ~4 px of tip), or change what the pill covers (a draw change, forbidden), or test the Plaza rule another way (e.g. a recording canvas counting tile fills, as _CountingCanvas already does).

## Questions
1. Which option for step 1? I suggest the counting-canvas route (count of tile fills with 6 built equals with 5 built).
2. Should the test expect equal (lib behaviour) rather than "differ"?

## Commit message
f8: share the lamp geometry between painter and test

Expose cityLampSpec from city_props.dart and use it in the lamp
clearance test, so a taller pole now fails the test (proved at 0.9).
The Plaza-tile probe is not done: the phone pill covers the tile.

## Status row
f8: lamp geometry shared (cityLampSpec) and proved at 0.9; open: Plaza-tile probe, no point outside the phone pill.

## Delete
- none
