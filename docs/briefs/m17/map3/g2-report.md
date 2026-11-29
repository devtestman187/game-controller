# map3 g2 report: city_gate.dart (broken bridge and gate marker)

## Summary

STATUS: stopped. The new gate art and marker compile and format, and two of three tests pass. The third test (every token head and the Plaza name clear of the marker, every road, tiles 0 to 4, three frames) fails on the first case, because the specified marker geometry cannot clear a token on a centre-line tile. This needs a design decision (see Questions).

What changed:
- `packages/party_host/lib/src/city/art/city_gate.dart` (new): `cityGateLastTile` (4), `paintCityGate`, `cityGateMarkerRect`, `paintCityGateMarker`. Private helpers draw the water tile, planks (closed: planks 3 and 4 missing), rails and posts (open), the pole with a red "!" sign (closed) or green pennant (open), and the pill with tail, sticker shadow, icon and text. Nothing imports the file yet.
- `packages/party_host/test/city/art/city_gate_test.dart` (new): three `testWidgets`, all new, no base behaviour to pin.
- `packages/toy_look/lib/src/toy_city_palette.dart`: added `CityPalette.gateClosedFill` (#FFD9DE) and `CityPalette.gateOpenFill` (#D5F5E3). The repo colour rule keeps colours in CityPalette, so the fills went here, not in the art file.
- `docs/briefs/m17/map3/g2-report.md`: this report.

Checks:
- `tools/mine.sh` (run twice): format applied (3 files reformatted by the script), analyze clean on both packages, one failing test: "the gate marker clears every token head and the Plaza name on every road tile and frame".
- `flutter test packages/party_host/test/city/art/city_gate_test.dart`: `+2 -1`. Passing: "a closed bridge and an open one paint different pixels on the tile", "the gate marker paints at the centre of its pill, closed and open". Failing: the geometry test, first failure at `cog-hill tile 1 open false` on the 960x540 @2.0 frame.
- Not run: `tools/check.sh` (the script runs it).

Self-check (review-rules part A):
1. Host setups: the art is the same on TV and tablet; phone host (`phone: true`) is covered by the third frame in the geometry test, which is not yet green.
2. Kept state: none. The painters hold no state; the static layer is not touched.
3. Combinations with pause menu, away, "Get ready", dropped link, results, leaving: not applicable, nothing wired in yet.
4. Stayed inside `allow:` (except the scratch file, see Delete).
5. Stop: the geometry conflict below.
6. Look: the marker and bridge are drawn in stage units through `CityStage`; no fixed pixel heights. The menu look is not drawn separately; the test uses the TV look.

Computed values:
- Frame 960x540 @2.0: stage unit 0.5 px per unit, origin (0, 0).
- Tile (3,3) (cog-hill tile 1) design centre (960, 340). Pill centre (960, 265), height 30 units (no push, the tile is on the centre line), so pill y 250 to 280.
- Token head on tile (3,2) (cog-hill tile 0, one up-right neighbour): centre (1020, 283), radius 30, so head top at 253. Head x 990 to 1050, pill x about 881 to 1039 (half width about 79 units, estimated from the font). Overlap x 990 to 1039, y 253 to 280: covered.
- Phone frame 1200x540 @0.667: font floor 12/0.667 = 18 px, so the pill is 22.5 px = 45 units high, not the 42 units the brief gives. The 1.25 line-height floor raises it.

## Questions

1. Geometry conflict (blocking): a pill 75 units above a tile, with the push only horizontal, always overlaps the head of a token on the neighbour one step up (head top at tile_y - 87, pill bottom at tile_y - 60). On the centre line (gx == gy) there is no push at all, and the tokens stacked above in that column are not cleared even at a lift of 132 units. The brief's rule "clears any token head on any road tile" cannot hold for centre-line tiles with this placement. Options for the owner: (a) the test checks only the token each player actually stands on (index max(0, tilesBuilt-1), which needs the built count passed in); (b) a larger lift plus a push that uses the full token width; (c) accept overlap with neighbour heads and move only the Plaza-name and bounds checks into the test. I have not changed the geometry or the test, because both are design decisions.
2. Signature: the brief's signatures have 6 to 8 parameters (canvas, stage, look and the named ones), above the 5-parameter guideline. `paintCityTile` already takes 6, so I kept the brief's signature. A value object for the marker (`roadId`, `tileIndex`, `open`) would cut it to 5 or fewer if wanted.
3. Pill height: the brief says 30 units (42 on phone) for the pill, but the font floor and a 1.25 line height make the phone pill 45 units. I read "pill height" as the base and let the floor enlarge it. Confirm this reading.
4. Open bridge: the brief names no water tile for the open state, so the open bridge draws only planks, rails and the pennant over the cream road tile. Confirm.
5. Test file: the brief's "at most 5 parameters" also applies to the test helpers, which are fine.

## Suggestions

- Once the geometry is settled, add a test that the marker draws at every frame and ratio the stage uses for the gate; the current pixel test covers one frame only.
- The sign's "!" and the open tick are drawn as shapes, not text, so they cannot clip at small sizes; keep that if the text floor changes.

## Commit message — a draft

Add city gate art and marker (broken bridge)

Adds city_gate.dart: the closed bridge (water tile, four of six
planks, red "!" sign) and the open bridge (six planks, rails,
green pennant), plus a gate marker pill above the tile with a tail.
The marker is pushed outward off the centre line and sized to a
12 px text floor. Nothing imports the file yet.
Adds the two marker fills to CityPalette.
Test "clears every token head" is red: the specified placement
cannot clear neighbour heads on the centre line (see report Q1).

## Status row

map3 g2 (gate art and marker, new file): art and pill drawn, colours in CityPalette, 2 of 3 tests green. Open: the marker placement clears neighbour tokens only on some tiles (report Q1), needs a design decision before the geometry test can go green; phone pill height 45 units vs 42 (Q3).

## Delete

- docs/briefs/m17/map3/.g2-mine.txt
