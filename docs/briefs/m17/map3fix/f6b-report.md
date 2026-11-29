# map3fix f6b report: district lamps clear of the name pills

## Summary

STATUS: done. `cityNamePillRects` is in `city_marks.dart` (the f3b stop from f6 no longer applies). Lamp pole is now 0.5 tile; Cog Hill's pill centre moved right of its lamp. `tools/mine.sh` passes: 104 tests, format and analyze clean on packages/party_host.

Changes:
- `city_props.dart`: `_lampHeightTiles` 0.9 → 0.5, with the reason in its doc comment.
- `city_marks.dart`: Cog Hill's pill centre (`_districts`) from (960, 66) → (1120, 66); doc comment says why. No other pill, text, colour or the Plaza changed.
- `city_marks_test.dart`: the four lookups of the Cog Hill pill's centre moved from (960, 66) to (1120, 66) (two TV/menu checks, the phone "no Cog Hill pill" check, and the small-stage ink-row check). Assertions unchanged.
- `city_props_test.dart`:
  - new group `district lamps and name pills`: for TV 960x540@2.0 and tablet 960x600@1.333, each district's pole (sampled at 11 points) and disc are more than their radius from every rect from `cityNamePillRects`, and the disc lies inside the stage; plus a phone check that only the Plaza pill is returned.
  - test constant `_lampHeightTiles` 0.9 → 0.5, the lamp constants `_lampPoleUnits` and `_lampDiscUnits` added for the new group.
  - the existing "colour family" test moved its roof sample point from (block + 1.6, +1.5) to (+1.3, +1.8) for all four districts. Reason: at 0.5 tile the Pepper Park lamp disc covers the old sample (about 6.7 px from the disc centre, radius 7 px). The expected colour and tolerance are unchanged.

## Decisions

- Cog Hill centre x = 1120, not the brief's "about 190 wide" estimate. The test font is Ahem (one em per glyph), so "Cog Hill" at 26 units is about 208 wide plus 36 padding, about 244 in all, half-width about 122. At x 1080 its left edge was at about 958, inside the pole at x 960 (the test failed on it). At 1120 the left edge is about 998, which is 38 units clear of the lamp centre (required: 17). Y stays 66. The real font is narrower, so the real clearance is larger.
- Lamp height 0.5 for all four districts (the brief's decision).
- The phone frame check uses the TV size (960x540), since the phone size is not in the brief; `cityNamePillRects` ignores the frame size for the phone list anyway, so it only checks the count.

## Checks

- `tools/mine.sh`, final run: OK 104 tests, 4 files formatted, 1 package analyzed and tested.
- Clear test fails on the old height: set `_lampHeightTiles` to 0.9 in both `city_props.dart` and `city_props_test.dart`, and `tools/mine.sh` failed on `candy-harbour pole on the TV` and `candy-harbour pole on the tablet`. Both then restored to 0.5 and the final run passed.
- Hand check of the old 0.9 failure: the Candy Harbour disc top at y 412 (base 520 − 108), radius 14 → 398 to 426, while its pill is about 388 to 432 and spans x 1478 to 1852 in Ahem. The disc sits inside the pill, as the test found.
- Pill-rect sizes were not printed; the Ahem estimates above come from the font metrics and the padding constants, not a measurement.

## Self-check (review-rules part A)

1. Host setups: TV and tablet are checked by the clear test (both frames); the phone frame (no district pills) by "draws no district pill on the phone frame, only the Plaza". Other host setups do not draw district pills here.
2. Kept state: none; the lamp and pills are pure geometry drawn each frame.
3. Combination with the pause menu, host away, a player away, "Get ready", dropped link, results, leaving: not affected; the lamps and pills are static map art.
4. Changed files are all in `allow:`.
5. Nothing stopped.
6. Looks: the TV and the menu look share the geometry; `city_marks_test.dart` runs both looks (`menu` and `tv`) for the Cog Hill pill check. The clear test runs on TV and tablet sizes.

## Questions

1. The Ahem test font makes the Cog Hill pill about 244 units wide, not 190. Should the brief's width estimate be updated, or does the real font matter more for the pill's position? I chose 1120 for the Ahem width.
2. The existing colour test's roof sample is now at (1.3, 1.8) tiles. If the review prefers the old sample, the lamp would have to move or the lamp disc be drawn differently; I did not weaken the test.

## Suggestions

- Print the four pill rects once on the TV and tablet to record real widths in this doc, so the next pill change can use measured numbers.

## Hand-over

- Files changed: `city_props.dart`, `city_marks.dart`, `city_props_test.dart`, `city_marks_test.dart` (all in `allow:`). This report.
- Nothing staged or committed.

## Commit message — a draft

map3fix f6b: keep district lamps clear of the name pills

Shorten the district lamp poles from 0.9 to 0.5 tile so the lamp disc clears
the name pills on the TV and tablet; a taller pole ran into them. Move Cog
Hill's pill centre right of its lamp (x 1120) so the pole and disc stand beside
it. Add a clearance test per district on both frames, and move the roof sample
of the colour test clear of the lowered lamp disc. The Plaza pill, the pill
text and the lamp colours are unchanged.

## Status row

map3fix f6b (district lamps clear of the name pills): done. Lamp pole 0.5 tile; Cog Hill pill centre moved to x 1120; clearance test on TV and tablet passes (fails at 0.9). Open: real-font pill widths not measured on a device.

## Delete

- none
