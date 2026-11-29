# map3 wave4 review: f1, f2, o1

## Summary

needs Claude
Counts: must 2 · should 7 · could 5
1. o1 not finished: the overlay is never told it is on the phone frame, so the phone shows all four district names (must-have 4).
2. CityOverlayPainter's constructor takes six parameters; G3 allows five.
3. f2's phone-text test asserts 8.4 physical px, not the brief's 12 px; f1's probe reasoning has an arithmetic error.

## Findings

- **must** packages/party_host/lib/src/city/art/city_map_view.dart:94 CityMapView builds the overlay without `phone:`, so on the phone-host frame all four district names show; must-have 4 is unmet, and o1-report.md Question 1 shows the worker saw this and did not stop → take the phone flag from the host frame (or the source the owner names) and pass it as `phone:`, with a widget test at phone size.
- **must** packages/party_host/lib/src/city/art/city_overlay_painter.dart:40 The constructor has six parameters (layout, scene, look, minTokenDiameter, phone, pixelRatio), over the G3 limit of five → group minTokenDiameter, phone and pixelRatio into one value object.
- **should** packages/party_host/test/city/art/city_overlay_painter_test.dart:165 The 8-player test is named "the 4 corner roads and their 4 lanes", but its pixel probe (line 169) checks only two lanes and no corner tile; the 40 comes from call counts → rename it, or probe all four lanes and the corners.
- **should** packages/party_host/test/city/art/city_marks_test.dart:203 The phone Plaza text test asserts ink ≥ 8.4 physical px (12 × 0.7), but the brief says text height ≥ 12 px physical; line 217 weakens the floor case the same way → decide the wording, then either measure the font against 12 or fix the test.
- **should** packages/party_host/test/city/art/city_props_test.dart:108 The lamp test was required to fail without the lamp; f2-report.md says it is argued, not run → run it once against a lamp-less paint and record the result.
- **should** packages/party_host/test/city/art/city_tiles_test.dart:34 The "above" probe is 8 px, not the brief's 8 units, and f1-report.md does not list this change under Decisions → use 4 px to match the brief, or list it as a decision.
- **should** f1-report.md:28 The stated reason for the 2 px probe is wrong: 8 units at 0.5 px per unit is 4 px, inside the 4.2 px slab, not 8 px below it → correct the rationale; the 2 px probe still works.
- **should** packages/party_host/lib/src/city/art/city_scene.dart:223 A doc line runs past 120 columns (dart format does not wrap comments) → rewrap the comment.
- **should** packages/party_host/lib/src/city/art/city_map_view.dart:21 A doc line runs past 120 columns → rewrap the comment.
- **could** packages/party_host/lib/src/city/art/city_overlay_painter.dart:69 `tokenRadius` is a public getter that only tests read (city_overlay_painter_test.dart:218, city_map_view_test.dart:102-106), a test hook in lib/ → assert the head size from pixels, or keep it documented as the view's contract.
- **could** packages/party_host/test/city/art/city_overlay_painter_test.dart:231 The test name says "shut or open", but only the shut gate is painted and checked → rename it, or add the open case.
- **could** packages/party_host/test/city/art/city_overlay_painter_test.dart:257 The strip test checks only that the paragraph count rises; it does not check one card per player with its Bolts → assert `scene.strip` or the per-player numbers.
- **could** docs/briefs/m17/map3/o1-report.md:9 The report says city_tokens.dart was "emptied to a two-line stub", but no such file exists now (Glob finds nothing; no references remain) → correct the line; the file is gone.
- **could** docs/briefs/m17/map3/o1-report.md:1 The report has no Summary block (run-findings.md notes the same) → add one at the top.

## Decisions to confirm

- o1: where the phone-host flag comes from. The brief names no source, the worker did not stop, and the must-have depends on it.
- f1: the probe depths (2 px below, 8 px above) instead of the brief's 8 units. The two "above" guards pass on the old code, but the brief said all probes must fail there.
- f2: the phone and floor text thresholds (8.4 physical px) instead of the brief's 12 px; the worker's font-floor reading was not agreed with anyone.
- o1: the draw-call budget of 2510 (25% above a measured 2008); the number comes from the worker's run.
- f1 and o1: new tests went into existing files because the briefs named them; G9 asks for new files.
- f2: `_maxStripCards = 8` fits only because 8 × 214 + 7 × 16 = 1824 < 1920; the layout's fit is not checked by a test.

## Could not check

- I ran no tests, analyze or format (read-only job). The worker counts (84 and 62 tests; 2008 and 1988 calls) are not verified.
- Whether the lamp test and the "above" guards fail on the old code: not run.
- Whether the gate marker never covers tokens: geometry not checked; city_gate_test.dart:132 (unchanged in this wave) claims marker clearance.
- Whether o1 wrote its tests before the code: no history is visible in the review range.
- Docs: the job touched no docs except its reports; docs/briefs/m17/map3/city-map-spec.md was not compared with the new behaviour.

## Commit message — a draft

Add the wave4 review of map3 f1, f2 and o1

Review only: no code changed. Records the findings on the three wave-4
jobs: the phone-frame flag is not wired (must-have 4), the overlay
constructor has six parameters (G3 limit five), and the phone text
threshold is 8.4 px where the brief says 12 px.
Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row

map3 wave4 review: done. Open: phone flag not wired to the overlay (must), overlay constructor over the parameter limit (must), phone text threshold and the lamp test unproven (should).

## Delete

- none
