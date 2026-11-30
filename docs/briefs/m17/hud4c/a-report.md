# hud4c a report

## Summary
- New `CityHud` (title pill, timer dial, legend card, locked-in pill, "Time is up" caption) and `cityHudRects` / `CityHudRects` in `city_hud.dart` (295 lines); `CityHudDial` and `CityHudTile` (legend tile painter) in `city_hud_dial.dart` (227 lines).
- `ShopText.stopTitle`, `ShopText.lockedCount`, plus `ShopText.legendBuilt` / `legendUnbuilt` (the two legend row words; added so no string sits in the widget).
- New test `test/city/city_hud_test.dart`: 5 tests. `tools/mine.sh`: format, analyze, party_host tests OK (93 tests in the package).
- Keys: cityHudTitle, stopTimer, cityHudLocked, stopTimeUp are on the Text; cityHudLegend on the card; cityHudLegendBuilt / cityHudLegendUnbuilt on the row Texts.
- The HUD is not mounted anywhere yet (the brief names no wiring).

## Decisions
- Caption pill (`timeUp`): 260 units wide, 16 units under the dial, 38 units tall, or 1.4 x its floored font when taller (phone: about 50). The spec gave only y 232..270 (TV); the TV result is exactly that. It meets no tile (tested).
- Legend tile moved into `CityHudTile` in city_hud_dial.dart (the only other allowed file) to keep city_hud.dart under 380.
- "Inset 0.09" read as each corner moving 18% toward the center (`_insetShare`), i.e. 9% per edge.
- Row words live in ShopText (two extra constants beyond the brief).
- The map's own phone test is copied (`cityTileDesignUnits * unit * pixelRatio < cityPhoneTileMaxPx`).

## Computed test values
Expected rects are the spec numbers times `stage.unit` plus `stage.origin` (title 48,36 640|720 x 82; dial centre 1782,126 radius 90|110; legend 48,780 360|470 x 150; locked right edge 1860, top 830, 420|460 x 64). Strip top 930 units. Fonts: digits >= 24 physical px, the rest >= 12, at TV 2.0, tablet 1.333, phone 0.667 (view dpr 1). No other computed values.

## Self-check (review-rules part A)
1. Hosts: frames TV / tablet / phone host in the rect tests and the font test; a joined phone or older peer: n/a, the HUD takes plain values.
2. State: pure display of values given; reveal vs choosing covered by "the reveal shows 0 and Time is up".
3. Pause menu, host away, results etc.: not wired here; reveal covered; IgnorePointer.
4. Stayed in allow:.
5. No stop needed.
6. Both looks (menu and TV) via forEachLook in the widget tests; sizes are stage-scaled, no fixed pixel heights.

## Hand-over
Wire `CityHud` into CityStopView and drop the timer Text from StopSeatColumn in the next job; move the phone Plaza pill (SPEC) there too.

## Commit message
hud4c a: CityHud widget with title, dial, legend, locked-in pill

New CityHud draws the build stop HUD inside the map's stage; cityHudRects
places each piece from the spec rooms, so tests show none meets a board
tile, the Bolts strip or another piece at TV, tablet and phone frames.
Adds ShopText.stopTitle, lockedCount and the two legend words.

## Status row
hud4c a: CityHud widget, rects and tests done; open: mounting it in CityStopView, timer Text removal, phone Plaza pill move.

## Delete
- none
