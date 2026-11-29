# map3fix3 badge1 report

## Files changed
- `city_character.dart`: new public `cityBadgeFontPx` and `cityBadgeRect`, consts `cityBadgeMinFontPhysicalPx` (12) and `cityBadgeGrownRadiusShare` (0.6); `paintCityCharacter` takes an optional `pixelRatio`; `_paintBadge` uses the helpers.
- `city_overlay_painter.dart`: passes `spec.pixelRatio` to `paintCityCharacter`.
- `city_character_test.dart`: 3 new tests (12 px physical on 3 frames x seats 1-8, phone badge rect, TV/tablet unchanged).

## Design
- Font = max(0.4 x head radius, 12 / pixelRatio), in canvas units. No phone flag needed: the 12 px floor applies to every frame.
- Disc radius = max(0.4 x head radius, 0.6 x font). The old radius equalled the font size; a grown disc with radius = font would be bigger than the head on the phone, so the grown disc uses 0.6 (digit is about 0.6 em wide, 0.73 em tall, so it fits). Where the digit is not grown the disc is as before. This deviates from the literal "radius = digit height share as now" in the brief: say if you want radius = font.
- Offset share (0.8) unchanged, so the disc center stays put; only the radius grows.
- `pixelRatio` is nullable; null means no floor. The Bolts-strip cards (`city_marks.dart:243`, outside my allow list) call without it, so they are unchanged.

## Computed values
- Phone host 1200x540@0.667: font = 12 / 0.667 = 17.991 logical px (36 stage units at 0.5 logical per unit; 12 physical px).
- Phone disc radius: old 0.4 x 30 = 12 stage units (6 logical); new 0.6 x 17.991 = 10.795 logical = 21.6 stage units. It grew by about 9.6 stage units in radius (4.8 logical).
- TV and tablet: head 60 test value gives font 24, above the floor at ratios 1, 1.333 and 2, so the font and rect are identical with and without a ratio. Real TV head 30 x unit gives font under 12/2 = 6 only if unit < 0.5; the tests assert the 12 physical px floor from the real stage unit on each frame.
- The tests-first 12 px case could not run on the base (the helper did not exist); it fails by compile error there.

## Not touched / left
- No Plaza pill, gate pill or scale change; `city_stop_view.dart` untouched. The final head test must check the grown phone badge (radius about 21.6 stage units) against the pills.
- Strip cards in `city_marks.dart` keep the old badge (no ratio passed).
- US spelling: new code uses "center"; existing public names `headCentre` parameters of `cityBadgeRect` use US `headCentre`? No: I named it `headCentre` to match the test's existing constant and the file's `headCentre` local; the file's public `foot/headRadius` are unchanged. Left British names used in other files: `cityPlayerColour`, `centreOf`, `headCentre` (local/test), `Centre Plaza` comments.

## Questions
1. Keep disc radius = 0.6 x font on the grown case (my choice) or radius = font as the brief literally says?

## Commit message
Badge digit at least 12 physical px on the phone host

Add cityBadgeFontPx and cityBadgeRect; the badge digit is
max(0.4 head, 12 / pixelRatio) and the disc grows with it (0.6 x font).
The overlay painter passes spec.pixelRatio to the character. Offset
unchanged. Tests cover 3 frames x seats 1-8.

## Status row
map3fix3 badge1: phone badge digit >= 12 physical px done with tests; open: check the grown badge against the Plaza and gate pills in the final head test.

## Delete
- none
