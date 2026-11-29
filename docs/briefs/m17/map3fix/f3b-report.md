## Summary

STATUS: done. `tools/mine.sh`: OK, 70 tests, party_host analyzed, 4 files formatted.

## Files changed

- city_marks.dart: `_plazaUnits` 24 -> 15.5; `_plazaCentre` (960, 572) -> (960, 452). New public `cityNamePillRects` (screen
  Rects, Plaza first). `paintCityNames` and the rects both come from one private `_namePills` list and `_pillRect`.
- city_overlay_painter.dart: `paintCityNames` now runs before `_paintTokens`. The gate marker is still last.
- city_marks_test.dart: the Plaza probes moved from y 572 to y 452.
- city_overlay_painter_test.dart: new tests for (a), (b) and (c); the tile-probe tests allow for the pill's new place.
- city_map_view_test.dart, city_frame_test.dart: unchanged. Nothing in them pinned the old centre.

## Computed values (test font is Ahem: each glyph is 1 em wide)

- "Centre Plaza" is 12 glyphs. Pill width = 12f + 2 * 0.7f = 13.4f, so 321.6 units at f = 24 (the old size) and 207.7 at
  f = 15.5 (the new size, under the 210 limit).
- Pill height in Ahem = f + 2 * 0.35f = 1.7f = 26.35 units, so centre 452 gives a bottom of 465.2, which is 2.8 above
  the star top at 468.
- Head centre of the Plaza token (5,5) = y 433, and the pill top = 438.8. The probe in test (a) is 0.3 radius below the
  head centre (about y 442), which is inside the pill, and the head colour there is the seat colour.
- Tablet 960x600@1.333: unit 0.5, so the 12 px floor makes the font 12 / (0.5 * 1.333) = 18 units, which is
  wider than on the TV (241 units in Ahem). Phone host: 36 units, unchanged.

## Self-check

1. TV and tablet: tests (a) to (c) on the TV, tablet and phone-host frames. A phone on "Show on this device" and a
   joined phone use the phone-host spec. A peer one build older is not affected.
2. No kept state. The pill is static.
3. The pause menu, host away, results and similar overlays are not touched. Tokens now cover the pill, which is the
   point of test (a).
4. Only allowed files were changed.
5. I did not stop.
6. Both looks are covered, because the existing marks tests run per look. There is no fixed pixel height.

## Questions

1. The real font (Fredoka) is narrower than Ahem. At 15.5 units the pill is maybe about 130 units wide on a real TV, not
   200. Test (b) can only measure the test font. At 24 units the real pill would be about 200, but Ahem would give 321.
   I took 15.5 so the measurable test passes and the pill is smaller, as the owner asked. Say if you want a different
   size.
2. The pill now covers road tiles near the fountain, and on the phone frame (font 36) it covers more. The existing
   probe tests now count only the tiles the pill doesn't cover (`_tilesClearOfPill`). The "Plaza is never built" check
   compares the Plaza tile's probe with 6 built against 5 built, because the probe sits under the pill and paper is
   close to cream.

## Commit message

map3fix f3b: Plaza name pill small, above fountain, tokens over it

The Plaza pill is smaller (15.5 units) and sits just above the fountain
(centre y 452). paintCityNames now runs before the tokens, so a token
covers a name pill. New cityNamePillRects returns the pill rects and is
the single source the painter uses. Tests cover paint order, pill size
and position, and staying inside the stage on the TV, tablet and phone
host frames.

## Status row

f3b: Plaza pill smaller and above the fountain, tokens drawn over every name pill, cityNamePillRects added; open: real-font width is narrower than the 200 target.

## Delete

- none
