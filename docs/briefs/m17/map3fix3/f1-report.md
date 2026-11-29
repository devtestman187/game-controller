# map3fix3 f1 report

## Files
- packages/party_host/lib/src/city/art/city_gate_art.dart: the hanging plank's drop now uses the plank's length (u-extent, 0.6 of an edge) instead of its width; comment fixed; new `_poleCorners` helper used by `cityGateSignPoints` and `_paintPole`.
- packages/party_host/test/city/art/city_gate_test.dart: new pixel-probe test (sign red, "!" bar paper, hanging plank woodDark, drop >= 6 units); "centre" -> "center" in names, comments and locals.

## Checks
- tools/mine.sh: OK, 12 tests, format/analyze clean.
- Probes proven by temporarily skipping each element: no hanging plank -> plank probe failed (line 407); no triangle -> sign probe gap 219 (line 405); no "!" -> bar probe gap 169 (line 406). All restored.

## Computed values
- Sign probe: 9 units left of and 3 up from the pole top (inside the triangle, clear of the "!").
- Bar probe: pole top minus (9 + 0.2*11 = 11.2) units. Plank probe: free end's middle, 4 units above its bottom edge. Tolerance 24 per channel.
- Drop = edge length * 0.6 * 0.4, asserted >= 6 units * unit.

## Notes
- The test mirrors the art constants (plank shares, glyph lift) like the existing tests do.
- `centreOf` (public, used elsewhere) and `colourGap` were not renamed.
- I wrote the fix before the probes (tests-first was exempt); I proved each probe by skipping afterwards.
- A probe below the free end found non-backdrop (water), so I dropped that assertion.

## Commit message
map3fix3 f1: visible hanging plank, one pole corner helper, probes

The hanging plank dropped by its width, so it was barely visible; it now
drops 40% of its length. cityGateSignPoints and _paintPole share
_poleCorners. New pixel probes check the sign, the "!" bar and the plank.
US spelling in the gate test.

## Status row
Gate art: hanging plank visible, pole corners shared, pixel probes for sign, "!" and plank done; anchors unchanged.

## Delete
- none
