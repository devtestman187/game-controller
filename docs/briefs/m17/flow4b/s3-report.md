# flow4b s3 report: phone shop (Bolt balance, road strip, cards, reason)

tests-first: the tests were written with the lib change in the same pass and were not run against the old code (the new keys and text functions do not exist there, so they cannot compile on it).

## Files changed
- `lib/src/text/shop_text.dart`: `youHaveBolts`, `needBolts` (singular "1 Bolt"), `roadFinished`, `yourRoad`, plus `roadFree` and `roadUpToHere` for the two pills (not in the brief's list, the pills need words).
- `lib/src/ui/local_road_strip.dart` (new): `LocalRoadStrip`, plain widgets plus a dashed-outline painter and a star painter; cells `localRoadCell-<i>`, pills `localRoadFree` / `localRoadUpToHere`, strip key `localRoadStrip`.
- `lib/src/ui/local_shop_card.dart`: `reason` (shown under the title on a not-enabled card, key `localShopReason`) and `isCompact` (padding 8 instead of 12).
- `lib/src/ui/local_shop_panel.dart`: `bolts`, `road`; title and balance in one wrap (`localShopBalance`); cards two to a row when the card area is under `localShopCompactHeightPx` (260); computes the reason.
- `lib/src/ui/city_stop_panel.dart`: passes `night.bolts(id)` and the strip (built tiles, token position, planned = picked build count while Build is picked and the next tile is not gated).
- `test/local_shop_panel_test.dart`, `test/city/city_stop_local_shop_test.dart`, new `test/local_road_strip_test.dart`: balance (1 and 3), reason (1 Bolt held: "Need 3 Bolts, you have 1"; 3 held: "Road is finished"), road above cards, 4 cards inside the panel and >= 48 dp in two columns, strip cells, stud, token, both pills, plan clamped before the Plaza. All run in both looks (menu and TV) and 3 frames.
- `test/city/city_stop_gate_pick_test.dart`: no net change (a temporary debug print was added and removed).

## Computed values
- Panel in the stop view: 1200x540@0.667 gives a 300 x 391 frame px panel (261 dp tall); 960x600@1.333 gives 452 frame px; 960x540@2 gives 392 frame px.
- Frame fonts: button 28, body 22 frame px. Tap floor 48/0.667 = 72 frame px.
- Test font is as wide as tall, so test cards use short words.

## Questions
1. The brief's "every card visible in landscape" is only proven in tests with short card text (test font). With the real font at 1200x540@0.667 the card area is about 166 frame px: Build with cost plus a Roadworks card with its long detail may need a little scrolling. A real render check is needed.
2. The brief says "panel height under 260": I measured it on the card area (what is left after header, strip and lock button), since the whole panel is never under 260.
3. `tokenColor` and `ownerColor` get the same color in `_localPanel` (the player's color).

## Commit message
flow4b s3: phone shop balance, road strip, reason, 2-column cards

The host phone's shop now shows "You have N Bolts" and a flat road
strip (built, planned, token, Free and Up to here pills). A greyed
card says why (need Bolts or road finished). On a short card area the
cards lie two to a row with tighter padding. Tests in both looks.

## Status row
S3 phone shop done: Bolt balance, road strip, reason, 2-column cards; open: real-font check that every card fits at 1200x540.

## Delete
- none
