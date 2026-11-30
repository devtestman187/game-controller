# hud4c f3 report

STATUS: stopped at do 2 — the real-font measurement finds clashes (the finding).

## Files
- packages/party_host/test/city/city_hud_real_font_test.dart (new): three tests with `setUpAll(loadLookFonts)`, at TV 960x540@2.0, tablet 960x600@1.333, phone 1200x540@0.667, all looks, 8 seats. (a) phone Plaza pill left >= x of 526 units; (b) no HUD rect (title, dial, legend, locked, timeUp) meets any name pill or any gate marker (every road, tile 0-4, open and closed); (c) phone Plaza pill clears legend and locked. Assertions as written; all three skipped (`skip: true` through `_isPlazaClashOpen` / `_isClashOpen`, reason in the doc comment, since testWidgets takes a bool).
- packages/party_host/lib/src/city/art/city_marks.dart: only the `_plazaPhoneCenter` comment: center is 672, the test measures the clearance with Fredoka; the "measured" claim and the 288 figure are gone.

## Clashes with Fredoka (menu and tv looks; phone host 1200x540@0.667)
Computed values, px in the map slot:
- Plaza name pill `Rect(241.9, 368.2, 373.0, 405.8)` meets legend `Rect(81.0, 347.1, 251.6, 401.6)`: 9.7 px overlap. Plaza left 241.9 vs required 254.47 (526 units); so the old "about 288 wide, left edge 528" claim was wrong: the pill is 131 px wide.
- Gate marker `Rect(526.3, 168.0, 677.5, 190.5)` meets timeUp caption `Rect(663.2, 155.5, 757.5, 180.7)`.
- Gate marker `Rect(532.5, 168.0, 671.3, 190.5)` meets the same caption (open/closed pair of one tile).
- The locked-in pill is not met by the Plaza pill. No clash at the TV or tablet frames. The first run of check (b) stopped at the first failure, so a collecting run was used to list every pair above (temporary code, removed).

## Checks
tools/mine.sh: ok (format, analyze, tests; 3 skipped).

## Questions
1. Which road and tile the two gate markers belong to was not printed.
2. Fix is a HUD move (Plaza center or caption), out of scope here; then remove the two skips.

## Commit message
hud4c f3: real-font HUD clearance test, finds two clashes

Adds city_hud_real_font_test.dart measuring HUD rects against name pills
and gate markers in Fredoka at the TV, tablet and phone frames. On the
phone the Plaza pill meets the legend card, and two gate markers meet the
timeUp caption; the tests are skipped with the clashes in the report.
Corrects the _plazaPhoneCenter comment.

## Status row
hud4c f3: real-font clearance test added (skipped); open: phone Plaza pill vs legend card (9.7 px) and gate markers vs timeUp caption.

## Delete
- none
