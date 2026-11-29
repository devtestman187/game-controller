## Summary

Verdict: small fixes. Counts: 1 must, 3 should, 4 could.
Top three:
1. The "Plaza tile looks the same with 6 built as with 5" check probes a point inside the phone-frame pill, so it cannot fail.
2. The Plaza pill on the tablet is about 241 units wide, not about 200, and nothing tests or flags that.
3. The f3b report says the new checks cover the TV, tablet and phone frames for both looks; they cover one look, and (b) is TV only.

## Findings

- **must** packages/party_host/test/city/art/city_overlay_painter_test.dart:279 The check "the Plaza tile looks the same with 6 built as with 5" compares the probe 8 px under the Plaza tile centre (stage (960, 476)), which lies inside the phone-frame pill (stage y 421 to 483, x 960 plus or minus 241), so both renders show the pill's paper and the check passes whatever the tile's build state → probe a point of the Plaza tile outside `cityNamePillRects(...)`, and show the check fails when the Plaza tile is built.
- **should** packages/party_host/test/city/art/city_overlay_painter_test.dart:369 Test (b) checks the TV only, and the tablet pill is 241.2 units wide (the 12 px floor lifts the font from 15.5 to 18; packages/party_host/lib/src/city/art/city_marks.dart:25 and :32), against the brief's "about 200 on TV and tablet" → add a tablet case, or list the tablet width as a decision for Claude in the report.
- **should** docs/briefs/m17/map3fix/f3b-report.md:27 The self-check says tests (a) to (c) run on the TV, tablet and phone frames, and line 34 says "Both looks are covered"; (b) is TV only (overlay_painter_test.dart:369) and the new frame group runs only `HostLook.tv` (overlay_painter_test.dart:196) → correct both lines, and loop the frame group over `HostLook.values` as review rule A6 asks.
- **should** docs/briefs/m17/map3fix/f7-report.md:9 The proof that the new checks fail on the old rule covers 2p, 4p, 6p and 8p only; the report says the gate-shot output was cut off and not read → rerun the patched fixture with the gate lines shown and record them, or state the gate shots as unproved.
- **could** packages/party_host/test/city/art/city_token_tile_test.dart:145 `isNot(tileCenter(plazaIndex - 1))` asserts that two tile centres differ, which holds for any layout and says nothing about the token (line pre-dates this job) → delete it, or assert the token's pixel sits on the Plaza tile.
- **could** packages/party_host/test/city/art/city_token_tile_test.dart:81 `_paint` repeats `_render` (city_overlay_painter_test.dart:81) and `_renderAt` (city_overlay_painter_test.dart:101), and `_headProbeShare` 0.9 (token_tile_test.dart:28) repeats `_headCentreShare` (city_overlay_painter_test.dart:80) → move the read-back helper and the head share into city_art_support.dart, one copy each.
- **could** packages/party_host/test/city/art/city_render_fixture.dart:27 The public constants `centreGateRoadId`, `centreGateTile`, `centreGateTokenTile` and `centreGateLaneId` have no dartdoc of their own, only the block above them → give each a one-line dartdoc.
- **could** docs/briefs/m17/map3fix/f7-report.md:1 The report has no `## Summary` block at the top, unlike f3b-report.md:1, which run-findings.md:1 already records → add one.

## Decisions to confirm

- city_marks.dart:53 `_plazaCentre` is shared, so the phone-host Plaza pill also moves from y 572 to 452. The brief says "same place" for the phone. The 36-unit pill (482 units wide) now covers cog-hill tiles on the phone frame, so overlay_painter_test.dart:232 and :279 count fewer tiles (tile 4 is no longer checked for cream). Claude to confirm the move.
- city_marks.dart:25 `_plazaUnits` 15.5 gives 207.7 units in the Ahem test font. The real font is narrower (the f3b report estimates about 130 on a TV), so the "about 200" target holds only in tests. Claude to confirm the size.
- Tablet: the 12 px floor sets the tablet pill at 241 units (see the should finding above). Claude to choose between the floor and the width.
- overlay_painter_test.dart:108 `_tilesClearOfPill` drops tiles under the pill from the tile-count checks, so those tiles are no longer checked. Claude to confirm this trade-off.

## Could not check

- I did not run `tools/mine.sh`, `dart analyze`, `dart format` or any test (read-only job). The test pass results and the "fails on old code" claims are unverified, except the two I reasoned through below.
- Geometry was computed by hand from city_grid.dart (stage 1920 by 1080, unit 0.5 on 960 by 540, board top y 130, tile (5,5) centre (960, 460) stage) and city_marks.dart. The pill fill is `CityPalette.paper` drawn by `toyShape` (city_marks.dart:229-231); I did not check that its alpha is 255.
- I assumed `_sceneFor(1)` puts p0 on cog-hill (overlay_painter_test.dart:342-348) without reading `boardFor`.
- Real-font pill width, and how the pill reads on a device, were not checked.

## Commit message

review: wave1 f3b and f7 (map3fix), findings only

Read-only review of the f3b (Plaza pill, tokens over names) and f7
(shared render fixture, token-tile tests) jobs against the brief, the
guidelines and the review rules. Adds the report only; no code changed.
Findings: one test that cannot fail (Plaza-tile probe under the pill),
tablet pill width outside the brief's target, self-check lines that
overstate coverage, and f7's gate-shot proof left unread. Verdict: small
fixes.

## Status row

map3fix wave 1 review (f3b, f7): done, verdict small fixes. Open: the must (Plaza-tile probe under the pill), the tablet width and the coverage claims; f7 gate-shot proof.

## Delete

- none
