## Summary
- Verdict: **needs Claude's design** (phone-host flag source; gate pill placement). The rest is one fix batch.
- Counts: **5 must**, **16 should**, **16 could**.
- HAND-FIX lines in run.log: 2. `b1` (run.log:76) and `g2` (run.log:114). Both have a proof entry in done.txt and a review report (wave2-b1-review-report.md, wave3-g2-review-report.md).
- Dropped as fixed or verdicted: slab sign (f1), lamp test and bare 16 (f2), b1 menu look (f2), strip cap (f2), strip tie-break (o1), city_tokens.dart (deleted), the six-parameter scene classes and paintCityTile/paintCityStrip (waived in REVIEW-VERDICTS).
- Top five:
  1. Phone-host names are not wired: `CityMapView` never passes `phone:` (city_map_view.dart:94), so the phone shows four district names.
  2. The gate pill covers a token head: the 115-unit lift puts the pill over the head of a token on (3,3) when the gate is on (4,4) (city_gate.dart:50).
  3. The gate token test checks only two tiles (city_gate_test.dart:74-75), which is why finding 2 passes.
  4. `CityOverlayPainter` takes six parameters (city_overlay_painter.dart:40); the G3 limit is five.
  5. Bare numbers in gate `_tick` (city_gate.dart:301-308).
- Owner-only questions: 1 (phone names), 2 (phone flag source), 3 (lift 115 vs spec 75), 4 (token-check scope).
- Fix jobs, 3 findings or fewer, no shared files:
  - A: city_map_view.dart + city_overlay_painter.dart (must 1, 2).
  - B: city_gate.dart + city_gate_test.dart (must 3, 4, 5). Placement needs Claude's design first.
  - C: city_painter.dart + city_painter_test.dart (doc lanes, doc board, A6 menu look).
  - D: city_marks_test.dart + city_tiles_test.dart (name vs 8.4 px floor, 8 px probe).
  - Design first: glow seam, gate signatures, phone flag.
- Phone-pinned: no controller_app test pins these files. party_host's `test/city/stop_view_test.dart` and `stop_view_thumby_test.dart` pin `CityMapView`.

## Findings
- **must** packages/party_host/lib/src/city/art/city_map_view.dart:94 `CityMapView` builds `CityOverlayPainter` without `phone:`, so the phone-host frame shows all four district names, which spec lines 54 and 66 drop → take the phone flag from the host frame (Open question 2) and pass it; add a phone-size widget test. (from: o1; wave4 review) — fixed (2cfcaf7d)
- **must** packages/party_host/lib/src/city/art/city_overlay_painter.dart:40 the constructor has six named parameters (layout, scene, look, minTokenDiameter, phone, pixelRatio), over the G3 limit of five, and REVIEW-VERDICTS does not waive it → group minTokenDiameter, phone and pixelRatio into one value object. (from: o1; wave4 review) — fixed (2cfcaf7d: CityPaintSpec)
- **must** packages/party_host/lib/src/city/art/city_gate.dart:50 `_liftUnits` = 115 puts a gate pill on (4,4) at y 270 to 300 on the TV frame, and the head of a token on (3,3) reaches up to y 283 at x 960, so the pill covers it → lift or place the pill so every head on the road below clears it, and test that case. Checked from the projection in g1-report (project(0,0) = (960,130), 30 units per step of gx+gy at 1920×1080): tile centres (3,3) = (960,340) and (4,4) = (960,400); pill centre 400 − 115 = 285. (from: g2 hand-fix; wave3-g2 review) — closed (map3fix): the centre-line gate (4,4) with heads on (3,3) and (4,2) was rendered at TV, tablet and phone host (gate-centre-*.png): at 115 the pill and tail cover the (3,3) head on the TV frame (f5 measurement), so the review was RIGHT. A placement search that clears (4,4) exists but moves many other tiles by up to 270 units and leaves 3 tiles uncleared (map3fix/f5b-parked.diff, not applied). 115-vs-75 deviation open for owner. — update: resolved by map3fix3 (5fd9df14 un-skipped the strict head test; the gate is now on-tile art plus a tail-free pill, so the 115-vs-75 lift no longer exists; owner decided pill placement 1B Nov 29)
- **must** packages/party_host/lib/src/city/art/city_gate.dart:301 `_tick` uses bare 0.5, 0.05, 0.1, 0.45, 0.4 and 0.25 (and 0.25 again at :308) → name each share as a documented constant, as `_barLiftShare` does. (from: g2) — fixed (36ce1aae)
- **must** packages/party_host/test/city/art/city_gate_test.dart:74-75 `_tokenHeads` checks only tiles `tileIndex` and `tileIndex - 1`; brief item 3 and spec line 66 require every road head below the gate, and the test is green only because of this cut → check tiles 0 to `tileIndex`, or write the cut into the spec if the owner accepts it. (from: g2) — closed (map3fix): the strict test over every road and lane head (48 heads) fails on the current art; checking only heads that can occur still fails on 3 tiles. Not applied: owner question (map3fix/f5b-report.md). — update: resolved by map3fix3 (5fd9df14 un-skipped the strict head test; the gate is now on-tile art plus a tail-free pill, so the 115-vs-75 lift no longer exists; owner decided pill placement 1B Nov 29)
- **should** packages/party_host/lib/src/city/art/city_gate.dart:131 `paintCityGateMarker` takes eight parameters and `paintCityGate` (line 89) six, with the booleans `open` and `phone` (guidelines §3, §4); the brief named them → owner picks a value object in a later job or a written waiver. (from: g2)
- **should** packages/party_host/lib/src/city/art/city_painter.dart:121-125 the glow is clipped to `stage.rect`, leaving a seam where the rect edge falls inside the glow radius (on a 360×640 phone the edge reads about 79% out) → let the glow reach the backdrop at the rect edge, or check the seam on a device first. (from: s1; wave3 review)
- **should** packages/party_host/lib/src/city/art/city_painter.dart:1-4 the library doc says the static layer draws "road lanes", but the overlay draws roads → name what the layer draws: districts, trees, Plaza, glow and slab. (from: s1)
- **should** packages/party_host/lib/src/city/art/city_painter.dart:69-70 the `board` doc says "The districts to draw.", but `paintStatic` never reads `board`; it only feeds `shouldRepaint` (line 184) → correct the doc now; remove the parameter in a later job. (from: s1)
- **should** packages/party_host/lib/src/city/art/city_gate.dart:130 the doc says "The pill never covers a token", which the code does not guarantee (see the must at :50) → reword once that must is fixed. (from: g2)
- **should** packages/party_host/test/city/art/city_gate_test.dart (marker test, about line 127) asserts only that the centre pixel is not the backdrop; no test refers to `CityPalette.gateClosedFill` or `gateOpenFill` → assert the pixel equals the fill for each state. (from: g2)
- **should** packages/party_host/lib/src/city/art/city_scene.dart:223 the doc line runs past 120 columns, and dart format does not wrap comments → rewrap it. (from: o1; wave4 review)
- **should** packages/party_host/lib/src/city/art/city_map_view.dart:21 the doc line runs past 120 columns → rewrap it. (from: o1; wave4 review)
- **should** packages/party_host/test/city/art/city_overlay_painter_test.dart:165 the test "8 players draw 40 road tiles: the 4 corner roads and their 4 lanes" probes two lanes and no corner → rename it, or probe all four lanes and the corners. (from: o1; wave4 review)
- **should** packages/party_host/test/city/art/city_marks_test.dart:188 and :206 the phone and floor name tests say "12 px or more", but the threshold is 12 × `_capHeightShare` (0.7, line 35) = 8.4 physical px → name the real rule and its reason, or measure the font against 12 px. (from: f2; wave4 review)
- **should** packages/party_host/test/city/art/city_tiles_test.dart:34 `_probeAboveTopCornerPx = 8.0` is 8 px where the brief says 8 units (4 px at this scale); the same 8 px is at city_painter_test.dart:46 → use 4 px, or list it as a decision in f1-report. (from: f1; wave4 review)
- **should** packages/party_host/test/city/art/city_props_test.dart:108 the lamp test (fixed by f2) was never run against a lamp-less paint → run it once against a throwaway copy outside allow and record the result. (from: f2; wave4 review)
- **should** docs/briefs/m17/map3/g2-report.md:5 the report still says STOP with the geometry test red, and omits the hand-applied lift (115), placement, clamp and token-test cut in commit 8f160846 → add a section that records them. (from: g2)
- **should** docs/briefs/m17/map3/city-map-spec.md:49 still says the gate pill sits 75 units above its tile; the code uses 115 → update the spec after Open question 3 is answered. (from: across jobs)
- **should** A6 (both looks) holds for the new gate, overlay, marks and scene art, but not everywhere: city_gate_test.dart:46, city_props_test.dart:20 and city_tiles_test.dart:53 build only the TV look; city_painter_test.dart:108 builds only the menu look → add the other look (all-looks helper) or record why not. (from: across jobs; g2, p1, p2, s1 reports)
- **should** G9 says new tests go in a new file, but c1, f1, o1, s1 and f2 put new tests into existing test files because their briefs named them → owner decides for this run; split into new files in a later job. (from: across jobs)
- **could** packages/party_host/lib/src/city/art/city_overlay_painter.dart:69 `tokenRadius` is a public getter that only tests read (city_map_view_test.dart:102-106, city_overlay_painter_test.dart:218), a test hook in lib/ → assert head size from pixels, or document it as the view's contract. (from: o1)
- **could** packages/party_host/test/city/art/city_gate_test.dart:58 and :60 use `!` on `toByteData()` and on `bytes` with nothing proving them → check with `fail(...)`, as city_props_test.dart does. (from: g2)
- **could** packages/party_host/lib/src/city/art/city_gate.dart:340 `_upperHalfLastDiagonal = 12` is hard-coded for the 13×13 board → derive it from `cityGridSide`. (from: g2)
- **could** packages/party_host/lib/src/city/art/city_gate.dart:47-50 the `_liftUnits` doc says "above the tile", but the same value lifts the pill below in the lower half (`_isBelow`, line 343) → say "above or below". (from: g2)
- **could** packages/party_host/test/city/art/city_gate_test.dart:166 bare `0.001` tolerance → name it with its reason. (from: g2)
- **could** packages/party_host/test/city/art/city_gate_test.dart:132 the test name runs past 120 columns → shorten it to the rule it checks. (from: g2)
- **could** packages/party_host/lib/src/city/art/city_gate.dart:1 the library doc carries the job label "(M17 map3 g2)" → drop it. (from: g2)
- **could** packages/party_host/test/city/art/city_painter_test.dart (`_staticPixels`, about line 361) never disposes its image → call `image.dispose()` after reading the data. (from: s1)
- **could** packages/party_host/test/city/art/city_overlay_painter_test.dart:231 the test name says "shut or open", but only the shut gate is painted and checked → rename it, or add the open case. (from: o1)
- **could** docs/briefs/m17/map3/o1-report.md:9 says city_tokens.dart was "emptied to a two-line stub"; the file is deleted in this run → correct the line. (from: o1; wave4 review)
- **could** docs/briefs/m17/map3/o1-report.md:1 the report has no Summary block → add one. (from: o1; run-findings)
- **could** docs/briefs/m17/map3/f1-report.md:28-30 the probe rationale says an 8 px probe lands below the slab, but 8 units is 4 px at this scale → correct the rationale. (from: f1; wave4 review)
- **could** docs/briefs/m17/map3/t1-report.md:7 says the palette is `packages/party_host/lib/src/city/art/city_palette.dart`; that file does not exist (the palette moved to toy_look in ec6e5104) → correct the path. (from: across jobs)
- **could** packages/party_host/lib/src/city/art/city_painter.dart:177 `_fillOutlined` repeats city_props.dart:206, and city_marks.dart:197 `_label` repeats city_gate.dart:330 → one shared helper each, when the area is next touched. (from: across jobs)
- **could** packages/party_host/lib/src/city/art/city_gate.dart is 343 lines: over the 300 soft limit, under the 380 hard one; it holds the bridge and the marker, so a split needs a file the allow list does not name → split in a later job. (from: across jobs; g2 decision 5)
- **could** packages/party_host/test/city/art/city_marks_test.dart:100 the expectation repeats the 0.3 share of `_districtLightenShare` as a literal → use a named test constant with its spec reference. (from: b1 review)

## Open questions
1. Phone host: show only the Centre Plaza and the gate, as spec line 54 recommends? Suggested: yes.
2. Phone-host flag: `HostFrameInfo` (host_frame.dart:102) has no phone flag. Suggested: add one, set by the phone host's frame; the spec's phone rule cannot be met until then.
3. Gate lift 115 instead of the spec's 75 (commit 8f160846). Suggested: accept 115 once must 1 moves the pill clear, and update spec line 49.
4. Gate token check: restore every road head (spec line 66), or write the cut into the spec? Suggested: restore it.
5. Phone gate pill is 45 units, not 42 (12 px floor at 0.667; g2 Q3). Suggested: accept and update the spec.
6. Open bridge draws no water tile (city_gate.dart:104-109; g2 Q4). Suggested: accept.
7. Brief-named signatures over five parameters (paintCityGate, paintCityGateMarker, CityOverlayPainter, paintCityTile, paintCityStrip). Suggested: waive the brief's signatures in writing, value objects in a later job; the overlay is must 2, so it is not waived.
8. Glow radius read as CSS farthest-corner (s1 Q2). Suggested: accept; check the seam on a device.
9. Text floor: 12 px as font size, or as ink height (f2 Q1)? Suggested: font size; reword the brief and the test names.
10. New tests in existing files (c1 Q2, f1 Q1, o1, s1 Q1). Suggested: accept for this run; new files later.
11. Plaza pill fill is paper (b1 Q1). Suggested: accept.
12. Roughly 2000 overlay canvas calls per frame (o1 Q2). Suggested: measure on a real TV; no target is stated.

## Numbers against targets
- Gate pill on the phone: 45 units (g2 Q3) against the spec's 42 → misses by 3 units, because of the 12 px floor.
- Gate lift: 115 units against the spec's 75 → deviation (hand-applied, see open question 3).
- Phone name text: the test floor is 8.4 physical px of ink (12 × 0.7, `_capHeightShare`) against the spec's "text ≥ 12 px" → misses if ink height is meant; meets if font size is meant (f2 measured about 8.6 px of ink for a 12 px font).
- Token head: floor 24 dp (`cityMinTokenDiameterDp`) against the spec's ≥ 20 px → meets.
- Slab depth: 8.4 units = 4.2 px at 960×540 → meets.
- Probe offsets: f1's 2 px below and the 8 px above (`city_tiles_test.dart:34`) against the brief's 8 units (4 px) → both deviate; listed above.
- Strip: 8 cards = 8×214 + 7×16 = 1824 ≤ 1920 → meets; 9 cards = 2054 > 1920 → now asserted out (f2).
- Trees: 18 seeded trees; `city_props_test.dart` asserts 18 → meets spec line 45.
- Overlay canvas calls at 1920×1080: 2008 (menu) and 1988 (tv) (o1 report). The brief states no target; the 2510 budget is the worker's own → not a miss, but not measured on a device.
- Test counts in the reports (84, 62, 181, 121) were not re-run.

## Could not check
- No tests, analyze or format were run (read-only; those commands write files). The workers' results are unverified.
- Fixed, unverified: needs device check. (a) Gate lift and clamp (city_gate.dart:50, 203-208; commit 8f160846): geometry by arithmetic, not rendered. (b) Lamp test (city_props_test.dart:108): argued, not run. (c) Gate pill placement on the phone frame: overlap not computed.
- Not rendered: the glow seam, slab colours, and the look at 1200×540, 960×600, 960×540 and on a phone.
- Four-digit Bolts reaching the Bolt icon (b1 Q5): not measured.
- Whether tokens can leave a road, and whether two tokens may share one: the game rules were not read; REVIEW-VERDICTS closes both.
- STATUS.md and run-findings.md do not exist, so there are no milestone targets and no runner evidence for the "fails on the old code" claims.
- The hand-fix proofs in done.txt were not opened.

## Commit message — a draft
map3 run review: one findings list, no code changed

Reviews the whole map3 run (326527cc..75a9ccf0) as one change against
the coding guidelines and review rules. Carries over the open per-job
findings and adds the findings only a run-wide read can see. Five must
items: phone-host names not wired, the overlay constructor has six
parameters, bare numbers in gate _tick, the gate pill covers a token
head, and the gate token test checks only two tiles. The owner calls
are listed in the report. No code or spec changed.

## Status row
map3 run review: needs Claude's design. Done: carry-over, hand-fix proofs (b1, g2), numbers against targets. Open: 5 must (phone-host flag, overlay parameters, gate _tick numbers, gate pill over a token head, gate token-test scope), 16 should, 16 could.

## Delete
- none
