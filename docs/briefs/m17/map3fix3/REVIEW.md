## Summary
Verdict: one fix batch. Counts: must 0 · should 7 · could 5. No `must` is open: the wave-1 and wave-3 musts are closed (the 8 gate covers and the stale Plaza box are gone from city_gate_test.dart).
Skipped as already verdicted in REVIEW-VERDICTS.md (27 entries); I checked the ones that could still hold, and one verdict is wrong (S1).
Top five:
1. S1: city_grid.dart:29 still says the lamp disc is "14 units across" (verdict #4 says fixed by hand; the line is unchanged).
2. S2: city_render_test.dart:99-100 claims to be the label the painters draw, but city_marks.dart:129 draws "Center Plaza"; the test still says "Centre Plaza".
3. S4: city_gate.dart:58-65 has roadId and drops it; city_gate_art.dart:62-66 scans every road on each paint to find the sign side (anchors2 Q1).
4. S5: city_gate_test.dart is 483 lines (370 before this run; hard limit 500).
5. S6: the gate tests draw only the TV look (city_gate_test.dart:93); review-rules A6 asks for the menu look too, and no job report answers A6.
Questions only the owner can answer: the roof zone shape, the phone Plaza pill off the fountain, the TV/tablet Plaza clashes, the 8 table entries over 300 units (see Open questions).

## Findings
- **should** packages/party_host/lib/src/city/art/city_grid.dart:29 The comment says the top lamp disc is "14 units across", but 14 is its radius (city_props.dart:169 uses `discUnits * stage.unit` as the radius); city_grid_test.dart:165 repeats "14 units across" → say "14 units in radius" in both (from: wave1 review; verdict #4 is wrong, the line is unchanged)
- **should** packages/party_host/test/city/art/city_render_test.dart:99-100 `_plazaName = 'Centre Plaza'` is documented as the label the painters draw, but city_marks.dart:129 draws 'Center Plaza' (plaza1 renamed it) → use 'Center Plaza' and fix the comment (from: across jobs, plaza1 left this test)
- **should** packages/party_host/test/city/art/city_overlay_painter_test.dart:342 test name says 'Centre Plaza' while :360 says "Center Plaza" in the same file; comments at :29 and :101 say "Centre Plaza" → one spelling, "Center" (from: across jobs, plaza1)
- **should** packages/party_host/lib/src/city/art/city_gate.dart:58-65 `paintCityGate` takes roadId but passes only the cell to `_paintBridge`; packages/party_host/lib/src/city/art/city_gate_art.dart:62-66 `_signSideOn` then scans every road's tiles on each paint to recover roadId → pass roadId into `_paintBridge`, delete `_signSideOn` (from: anchors2, Q1; city_gate.dart is outside anchors2's allow list)
- **should** packages/party_host/test/city/art/city_gate_test.dart:1-483 The file grew from 370 to 483 lines over gate1, f1 and anchors2 (hard limit 500 for tests, about 300 aimed at) → move the pill-size and sign/plank tests to a sibling file along the seam (from: across jobs)
- **should** packages/party_host/test/city/art/city_gate_test.dart:93 `_look` is `ToyLook.build(..., tv: true)` only, and the size tests (about :204-262) never run the menu look; review-rules A6 asks for both looks, and no gate report answers A6 with "not affected" or a test → add a menu-look case to the size tests, or record A6 "not affected" with its test (from: across jobs)
- **should** docs/briefs/m17/map3fix3/head1-report.md:29 Brief item 3 (list the 30 PNGs with sizes) is not done; the report says so and gives no list → run `ls -l` on E:/AI/m17-scoping/map3-renders and record the list, or mark item 3 open in the report (from: head1; wave6 review)
- **could** packages/party_host/test/city/art/city_gate_head_test.dart:26, packages/party_host/lib/src/city/art/city_gate.dart:46, packages/party_host/lib/src/city/art/city_marks.dart:50, packages/party_host/test/city/art/city_gate_test.dart:34, packages/party_host/test/city/art/gate_anchor_search_test.dart:33 `_stickerDropUnits = 4.0` is copied in five files; a change to the sticker shadow in one file leaves the others passing → name one home (a lib constant the tests read, Claude's choice); this needs a design call, so do not copy it again (from: across jobs; wave6 for the head test)
- **could** packages/party_host/test/city/art/city_gate_head_test.dart:19 `_frames` repeats the frame table of city_render_test.dart:26 and four other tests → leave for the shared-frame-list tidy job (from: head1; wave6)
- **could** packages/party_host/test/city/art/city_render_fixture.dart:36 and :82, and city_render_test.dart:150 say "centre-line" (comments and a test name) → "center-line"; the public `centre…` names stay (from: head1; wave6)
- **could** docs/briefs/m17/map3fix3/anchors1-report.md:17-58 The entry list is superseded: anchors2 regenerated the table, so cog-hill 1 is now (-350, 0) (city_gate_anchors.dart:16), not (-310, -80); the report still reads as current → add a line that anchors2-listing.md is the current list (from: across jobs)
- **could** packages/party_host/test/city/art/city_gate_head_test.dart:296 The digit-size check uses `cityBadgeFontPx`, which clamps to the 12 px floor itself, so it can only fail if the clamp is removed → keep it as a regression guard and say so in head1-report.md (from: head1; wave6)

## Open questions
1. Roof zone: the hexagon (head1-report.md:24) or the brief's plain box expanded 70 units up (fails 7 phone cases)? Suggested: keep the hexagon; the table was built against it.
2. Lane PNG names `gate-tile0-lane-<frame>` (head1-report.md:25) instead of the brief's `gate-tile0-{tv,tablet,phone}`? Suggested: keep.
3. Badge disc radius 0.6 × font, not font (badge1 Q1)? Suggested: keep 0.6; radius = font would be 36 units, wider than the 30-unit head on the phone.
4. Phone Plaza pill moved to (580, 890), away from the fountain (plaza1 Q3)? Suggested: accept; no spot near the fountain is clear of tokens.
5. TV and tablet Plaza pills still cover 7 and 9 road tiles (plaza1 Q2)? Suggested: accept for now; MUSTHAVES f-a asks only for the phone.
6. Eight table entries lie over 300 units from their tile (anchors2-listing.md, incl. cog-hill-lane 3 at 355)? Suggested: accept until the PNGs are judged.
7. The hanging plank stays centered, not on the sign's side (anchors2 Q2; city_gate_art.dart:142)? Suggested: accept; judge from the PNGs.
8. Cog Hill's name moved to (1230, 60), not its scaled position (scale1 report)? Suggested: accept.
9. "Candy Harbour" label kept, "Harbour" is user-visible (scale1 Q2)? Suggested: keep; it is a place name.
10. Spec says tile pitch 120; the code is 129.5 (anchors1 Q4). Suggested: update the spec file (not read here).

## Numbers against targets
- Board (scale1, MUSTHAVES f-c): top vertex y 79.125 (target at least 70, met); bottom y 920.875 (at most 922, met); right x 1801.75 (inside 1920, met). Computed by the report; not re-run.
- Phone badge digit (badge1, MUSTHAVES f-b): 12 / 0.667 = 17.991 logical px = 12.0 physical px (target 12 physical, met by formula; no rendered size measured).
- Phone Plaza pill (plaza1, f-a): 0 clashes on the 48 road cells (met, by the report's test).
- TV / tablet Plaza pill (plaza1): 7 and 9 road tiles clash; no target is stated for these frames (open question 5).
- Gate pill replay (anchors2): 0 clashes on 3 frames by the committed test (not run here).
- Entries over 300 units (anchors2-listing.md): 8 (cog-hill 0 341, cog-hill 1 350, cog-hill 2 309, pepper-park 0 350, pepper-park 1 350, pepper-park 2 330, cog-hill-lane 3 355, pepper-park-lane 3 330). anchors2's Results say 7 (verdicted). No numeric target in the briefs; anchors1 calls it a design flag.
- Sign clearance: the test asserts more than 37.2 units (ring 37.2). gate1's 37.8 figure was measured against a 37-unit ring and is stale.
- Hanging plank drop (f1, at least 6 stage units): the test asserts it; the drop in units is not reported, so not checked.
- Sizes: city_gate.dart 153 lines (under 300, met); city_marks.dart 274; city_gate_art.dart 263; city_gate_test.dart 483 (see S5).

## Could not check
- No tests run: this review is read-only. The run.log results (scale1, gate1, badge1, plaza1, f1, anchors1, anchors2 result 0; head1 result 0 at 16:21:13) are the only evidence.
- run.log has no HAND-FIX lines. The hand commits in the range are 2091c09a (wave-1 review fixes; the outline test at city_grid_test.dart:161 now says greaterThan(120.0)), 301799aa and aaa20d02 (overlay painter test repair and lint). None has a tests-first proof in run.log or its own report.
- Fixed, unverified: needs device check: the phone Plaza pill at (580, 890) (plaza1: not run against the real font); the gate pill widths and table (anchors1: measured in the Ahem test font, the app font is not measured); the phone badge digit at 12 physical px (formula-tested only); the hanging plank's visibility at TV size (probes measured by skipping, visibility not judged); the board scale and names (no PNG list, head1 item 3); the look against the mockup (MUSTHAVES 1A; no artifact access).
- Fix-job sizing: no controller_app or tv_test_app file names these city art symbols, so no finding is phone-pinned. Suggested waves: wave A, one job each with no shared files: (1) city_grid.dart and city_grid_test.dart; (2) city_render_test.dart and city_render_fixture.dart (S2, C3); (3) city_overlay_painter_test.dart (S3); (4) city_gate.dart and city_gate_art.dart (S4); (5) head1-report.md and anchors1-report.md (S7, C4). Wave B, after A: (6) city_gate_test.dart split plus the menu look (S5, S6); (7) city_gate_head_test.dart (C2, C5). The sticker constant (C1) needs Claude's design choice first.
- The spec file (E:/AI/m17-scoping/city-map-spec.md) was not read; open question 10 is from the anchors1 report.
- The brief says to write nothing else, but the task asks for the three closing sections; they follow.

## Commit message
review map3fix3 run: findings for Claude, no code change

Read-only review of the run's commits (e7f44822..bc4cf10b) against the coding
guidelines and review rules. Records 7 should and 5 could findings: a
"14 units across" comment that the verdicts called fixed, a stale
"Centre Plaza" name in the render test, the gate-tile sign side looked up
per paint, the gate test file at 483 lines, the menu look never tested,
the head1 PNG list missing, and five small carried items. No code changed.

## Status row
map3fix3 run review: done, one fix batch (0 must, 7 should, 5 could); open: the "14 units across" comment, Centre/Center names in render and overlay tests, roadId pass, gate test split and menu look, head1 PNG list, sticker constant home; owner: roof zone, lane names, badge radius, phone Plaza pill, TV/tablet Plaza clashes, 8 entries over 300 units.

## Delete
- none
