# map3fix run review (read-only): commits 543add58 … 81e42e4c, read as one change

## Summary

Verdict: one fix batch. One design decision is also open (the Plaza and Cog Hill pill sizes are measured in the test font, not the app font; see Findings #7).
Counts: must 2 · should 5 · could 9. Dropped as already verdicted or fixed by a later job: wave1 f4 items, wave2 f2 must x3 (fixed by f7), the f3/f5/f6 stops (decided; f3b, f5b, f6b), the wave2 f2 stale-numbers item.
HAND-FIX: one line in run.log (f4). Its tests-first proof (done.txt) and worker review (wave1-review-report.md) exist; its failing-first result is not in run.log.
Top five:
1. overlay_painter_test.dart:278-282: the 6-vs-5 Plaza check probes y 476 (stage), inside the phone-host Plaza pill (y 421-483), so it cannot fail.
2. city_props_test.dart:29-31: the clearance test copies the lamp constants; with production at 0.9 it still passes.
3. city_marks.dart:25 and :58: pill sizes and the Cog Hill centre are sized in Ahem, but the app draws Nunito (f1); the "about 200" target holds only in the test font.
4. overlay_painter_test.dart:369-377: the width check runs on the TV only; the tablet pill is 241 units.
5. f7-report.md:9: the gate-shot half of the "proof the tests can fail" was never read.
Fix batches (3 findings or fewer, no shared file, none pinned by controller_app; all files are party_host):
- A: overlay_painter_test.dart (#1, #3, #13)
- B: city_props_test.dart (#2, #4)
- C: f3b-report.md, f7-report.md (#5, #6, #15)
- D: city_token_tile_test.dart, city_render_fixture.dart (#8, #9, #11)
- Later wave, after A (touches the same test file): #10, #12, #16, #14.
- Design first (Claude): #7.
Fixed, unverified: needs device check: f1 label font (no PNG viewed), f3b Plaza pill 15.5 units, f6b Cog Hill x 1120 and lamp pole 0.5.

## Findings

- **must** packages/party_host/test/city/art/city_overlay_painter_test.dart:278-282 the "6 built looks like 5 built" check probes the Plaza tile at y 476 (stage), which lies inside the phone-host Plaza pill (y 421-483, x 719-1201), so both renders show paper and the check passes whatever the build state → probe a point of the Plaza tile outside `cityNamePillRects(..., phone: true)` and expect the difference (from: wave1-f3b) — fixed a6f8aab4
- **must** packages/party_host/test/city/art/city_props_test.dart:29-31 the test copies `_lampHeightTiles`, `_lampPoleUnits` and `_lampDiscUnits` from city_props.dart:46-48 instead of using the painter's values, so with the pole back at 0.9 the clearance test still passes → expose the lamp top and pole/disc sizes from city_props.dart as one public value used by the painter and the test, then run it at 0.9 and record the failure (from: wave2-f6b) — fixed 3a211373
- **should** packages/party_host/test/city/art/city_overlay_painter_test.dart:369-377 the "at most about 210 wide and within 60 units above the fountain" check runs on the TV frame only; the tablet pill is 241.2 units (f3b report) → loop it over the tablet frame, or record the 241 as a decision for Claude (from: wave1-f3b)
- **should** packages/party_host/test/city/art/city_props_test.dart:116-118 the roof sample moved from (1.6, 1.5) to (1.3, 1.8) for all four districts, though only the Pepper Park lamp covers the old point; the brief did not ask for it → keep it only for the district it fixes, or record it as a decision in the f6b report (from: wave2-f6b)
- **should** packages/party_host/lib/src/city/art/city_marks.dart:25 and :58 the Plaza pill (15.5 units) and Cog Hill's centre (x 1120) are sized from Ahem metrics, while f1 made labels draw in Nunito; the tests and the "about 200" target therefore describe a font the app does not use → Claude to choose the font the geometry tests measure (load the look fonts in the art tests, or state the Ahem limit) before any pill number is trusted (from: across jobs)
- **should** docs/briefs/m17/map3fix/f3b-report.md:27 and :34 the self-check says tests (a)-(c) run on TV, tablet and phone frames and "both looks are covered"; the frame group uses HostLook.tv only (overlay_painter_test.dart:196) and (b) is TV only → correct both lines, or loop the group over HostLook.values as review rule A6 asks (from: wave1-f3b)
- **should** docs/briefs/m17/map3fix/f7-report.md:9 the proof that the new checks fail on the old fixture rule covers 2p, 4p, 6p and 8p; the gate-shot output was cut off and not read → rerun the patched fixture with the gate lines shown and record them, or mark the gate shots unproved (from: wave1-f3b)
- **could** packages/party_host/test/city/art/city_token_tile_test.dart:145 `isNot(tileCenter(plazaIndex - 1))` checks that two tile centres differ, which holds for any layout → delete it, or assert the token's pixel sits on the Plaza tile (from: wave1-f3b)
- **could** packages/party_host/test/city/art/city_token_tile_test.dart:113-119 the centre equality and `isNot(nextUnbuilt)` repeat each other, and "not the next tile" passes for any other index → keep one check per rule (from: wave2-f2)
- **could** packages/party_host/test/city/art/city_token_tile_test.dart:81 `_paint` repeats `_render` (overlay_painter_test.dart:81) and `_renderAt` (:201), and `_headProbeShare` 0.9 (:28) repeats `_headCentreShare` (overlay_painter_test.dart:180) → move the read-back helper and the head share into city_art_support.dart, one copy each (from: wave1-f3b)
- **could** packages/party_host/test/city/art/city_render_fixture.dart:27-32 the centre-gate constants (`centreGateRoadId`, `centreGateTile`, `centreGateTokenTile`, `centreGateLaneId`) have only the block comment above them → give each a one-line dartdoc (from: wave1-f3b)
- **could** packages/party_host/test/city/art/city_render_fixture.dart:86 `tilesOnRoad` holds a built count (token tile + 1), not a tile count → rename it `builtOnRoad` (from: wave2-f2)
- **could** packages/party_host/test/city/art/city_overlay_painter_test.dart:101-102 the doc of `_tilesShowing` sends the reader to `_roadTileCalls` (:151), which counts canvas calls, not probe colours → rewrite the doc (from: across jobs)
- **could** packages/party_host/lib/src/city/art/city_layout.dart:70-71 and city_marks.dart:52-53 "Plaza centre" means two points: the fountain centre (960, 520) and the name pill's centre (960, 452) → rename `_plazaCentre` to say it is the name's centre, and say so in the layout doc (from: across jobs)
- **could** docs/briefs/m17/map3fix/f7-report.md:1 the report has no `## Summary` block (the other job reports do) → add one (from: wave1-f3b)
- **could** packages/party_host/test/city/art/city_overlay_painter_test.dart (398 lines; 288 at base) grew across f2, f3b and f4 past the 300-line guideline (hard limit 500 for tests) → move the Centre Plaza pill group into its own test file in a later job (from: across jobs)

## Open questions

1. Plaza pill size (city_marks.dart:25): keep 15.5 units and check the real width on a device? Suggested: yes, keep 15.5 until a device check (f3b Q1).
2. Tablet Plaza pill 241 units against "about 200": keep the 12 px floor and record 241 as accepted? Suggested: yes, and say so in the brief record (f3b; verdicts).
3. Phone-host Plaza pill moved from y 572 to 452 with the shared `_plazaCentre`, so it now covers Cog Hill tiles: keep? Suggested: keep, and record "same place" as changed (f3b Q2).
4. Cog Hill centre x 1120 was chosen for the Ahem width (244), while the brief said about 190: keep 1120 until a device check? Suggested: yes (f6b Q1).
5. Does the Cog Hill pill still read as Cog Hill's over its block? Suggested: check on a device (f6b decisions).
6. Lamp roof sample: keep the move for all four districts? Suggested: keep only if the old point is under the lamp, otherwise revert (wave2-f6b).
7. Badge readability at the 12 dp head (digit 4.8 dp, f4 Q1): leave it, or give the badge a dp floor? Suggested: leave it and check on a phone; a floor is a design call.
8. The f4 badge test sits in city_character_test.dart, but guidelines say new tests go in a new file: move it later with the allow list extended? Suggested: yes (f4 Q3).
9. The gate tail and side rule (f5 options a/b/c) and the three pepper-park tiles that no placement clears (f5b, parked): which option? Suggested: option (a) from the f5 report; nothing of f5/f5b is in the tree.
10. Pill label font, Nunito or Fredoka (f1 Q2)? Suggested: keep Nunito (ToyType body) until the device check.
11. Gate fixture: the built count now runs one past the token, so the gate tile is drawn as built: is that the intended picture (wave2 f2 decision)? Suggested: yes, the gate blocks the next tile.

## Numbers against targets

- Plaza pill width, TV: 207.7 units in Ahem (f3b, target about 200, test cap 210): met in the test font only. My arithmetic from f1's measured Nunito ratio (117.74 at 20 px for "Centre Plaza") gives about 113 units at 15.5 units, unmeasured: below target in the app.
- Plaza pill width, tablet: 241.2 units (f3b report, 12 px floor, font 18 units): misses "about 200" by about 20 per cent; untested.
- Plaza pill bottom above the fountain top: 465.2 against 468, gap 2.8 units (target: within 60): met.
- Plaza name text on screen: 15.5 px on TV (15.5 × 0.5 × 2.0), 12.0 px on tablet (18 × 0.5 × 1.333): met (target at least 12 px).
- Cog Hill pill width: about 244 units in Ahem (f6b), brief said about 190: misses by about 28 per cent in the test font; the real font is unmeasured.
- Cog Hill label clearance from the lamp: left edge about 998 against lamp centre 960 (f6b), needs at least 17: met by 38 units in Ahem.
- Lamp pole 0.5 tile: the f6 estimate needs at most about 0.59 for Candy Harbour and Lantern Ridge, and 0.32 for Cog Hill (pole only): met at 0.5 for the first two; Cog Hill's pole crosses its pill only above h 0.32, so 0.5 needs the moved pill: met by the f6b arithmetic, not measured.
- Badge: opaque badge pixel above alpha 0.5 against shadow alpha 0.4 (f4 test): met on the test render; the smallest head gives a 4.8 dp digit: no target set, readability open.
- Test counts from reports (not re-run here): 50 (f1), 70 (f3b), 99 (f7 after revert), 104 (f6b, mine.sh).

## Could not check

- Nothing was run: this review is read-only and I did not run tests, dart analyze or mine.sh. Every test count and "fails on old code" claim above is from the reports.
- f4 failing-first: run.log has no f4 test output, so the "failed on base" claim is unconfirmed (wave1 review).
- f7 gate-shot output: never read by its worker (f7-report.md:9).
- Real-font pill widths and how the labels read on a device: not measured (f1, f3b, f6b).
- The f5 and f6 combined-check failures (run.log 12:26:25, and before) have no recorded cause; the f6b run later passed.
- `_nightWithBolts` comment (city_token_tile_test.dart:30, "10 Bolts" and "6 Bolts") was not checked against the stub rounds.
- Whether the Cog Hill pill and lamp positions still hold after the pill size change (f3b) was not checked on the final layout.
- f5b-parked.diff is committed under docs/briefs although f5b was dropped; I did not judge whether it should stay.

## Commit message — a draft

review: map3fix run (findings only)

Read-only review of the whole map3fix run (f1, f2, f3b, f4, f6b, f7 committed)
against the guidelines, the review rules and the job briefs. Adds this report
only; no code changed. Findings: two must (a Plaza probe that sits under the
phone pill, and a lamp test that copies the production lamp values), five
should, and nine could. Fix batches are listed in the summary.

## Status row

map3fix run review: done, verdict one fix batch (2 must, 5 should, 9 could). Open: the batch; the Plaza and Cog Hill sizes need a font decision (test Ahem vs app Nunito); device check of pill widths, lamp height and labels.

## Delete

- none
