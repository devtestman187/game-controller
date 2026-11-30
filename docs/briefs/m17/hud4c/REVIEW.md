## Summary
Verdict: needs Claude's design (the phone Plaza pill centre and its weakened test), then one fix batch for the rest.
Counts: 1 must, 12 should, 3 could. Nothing carried over: no per-job review reports, run-findings.md, STATUS.md or REVIEW-VERDICTS.md exist (run.log:59 skipped the wave review).
Hand-fixes (run.log lines):
- m, run.log:21: city_marks_test pill test re-pinned to centre x 672. Tests-first proof for its new test: not in run.log (the only logged proof, run.log:34, is city_hud_test.dart). Review report: none.
- a, run.log:39: city_hud build split into `_pieces`. Tests-first ok (run.log:52, city_hud_test.dart fails on old code). Review report: none.
Top five:
1. The committed "right of the legend card" test checks only the centre (closeTo 672), so it passes by construction; the brief's left-edge rule (>= 526 units) was dropped (finding 1).
2. The record is wrong: d0ceadd4 says "not yet green", the m-report and status row say the assertion fails, but HEAD's test passes (finding 4).
3. The phone pill move rests on Ahem-font widths, not Fredoka; unverified on a device (finding 3).
4. CityHud breaks the guidelines: 7 constructor parameters, and `_pieces` is a widget-returning helper (findings 5, 6).
5. Copies that will drift: CityMapView's pixel ratio and phone test, constants in four city files, and the `stopTimer` key that StopSeatColumn also uses (findings 7, 11, 12).
Questions only the owner can answer (details below): phone pill centre (672, or 767, or a smaller font); the SPEC's "inset 0.09" reading; whether city_gate_head_test.dart joins allow:.
Fix-job sizing: no finding's file is pinned by controller_app tests (grep found no city HUD or pill reference there), so no `phone` in check:. Jobs 2 and 3 both touch city_hud.dart: run them in sequence, or merge 5, 6, 7 into job 2 and do 8, 9, 10 in job 3.

## Findings
- **must** packages/party_host/test/city/art/city_marks_test.dart:297-303 The test named "...right of the legend card (x 518)" asserts only `pill.center.dx` closeTo 672, so it passes by construction and checks no clearance; m.md step 1 asked for left edge >= 526 units, and run.log:21 replaced that check → restore a left-edge assertion (>= 526 units) in a font-independent way, or rename the test to what it checks and list the gap; this is a weakened check (from: m, HAND-FIX) — fixed 1691e9df (f1: clearance with the Fredoka half width; later f3 real-font tests)
- **should** packages/party_host/lib/src/city/art/city_marks.dart:57-58 The comment says the phone pill "sits right of the legend card (which ends at x 518)", but the m-report measures its left edge at 431 units at x 672 → rewrite the comment to the measured fact, or move the pill once Q1 is answered (from: m)
- **should** packages/party_host/lib/src/city/art/city_marks.dart:59 `_plazaPhoneCenter = Offset(672, 890)` rests on Ahem widths (the m-report's 482-unit width; city_marks_test.dart:300-301 says Ahem is far wider than Fredoka), so the clearance is not known on the real font → Fixed, unverified: needs device check (phone render with Fredoka) (from: m)
- **should** docs/briefs/m17/hud4c/m-report.md:3-8 and git commit d0ceadd4 Commit subject "(not yet green)", the m-report's "assertion still fails" and the status row describe a failing test, but HEAD's test (finding 1) passes → correct the status row and the record; a later job would chase a failure that is not in the tree (across jobs)
- **should** packages/party_host/lib/src/ui/city_hud.dart:114-123 `CityHud` takes 7 parameters; review rule §3 allows 5 and asks for a value object beyond that → group `game`/`games` and `locked`/`seats` into a small value object, passed as one parameter (from: a)
- **should** packages/party_host/lib/src/ui/city_hud.dart:163-214 `_pieces` returns widgets from a helper, which §3 forbids; it came from HAND-FIX a to pass the length rule → make the four pieces a named `StatelessWidget` (for example `_HudPieces`) and keep `build` short (from: a)
- **should** packages/party_host/lib/src/ui/city_hud.dart:148-155 The pixel-ratio sum and the phone test are copied from city_map_view.dart:76-78 and :110 (the comment admits it) → one shared function used by both, so the HUD and the map cannot drift (from: a)
- **should** packages/party_host/lib/src/ui/city_hud_dial.dart:56-60 The digits' text style is rebuilt here, duplicating `_style` in city_hud.dart:217-219 → one helper, used by both files (from: a)
- **should** packages/party_host/lib/src/ui/city_hud_dial.dart:132-227 One file holds two public widgets, `CityHudDial` and `CityHudTile`, against §3 "one public type per file" → move `CityHudTile` and its painter to a new `city_hud_tile.dart` (needs allow:) (from: a)
- **should** packages/party_host/lib/src/ui/city_hud_dial.dart:194-195 `_towards(left, top, 0.5)` uses a bare 0.5, outside the allowed bare numbers, and computes the same midpoint twice → a named midpoint constant, computed once (from: a)
- **should** packages/party_host/lib/src/ui/city_hud.dart:61-62 and city_hud_dial.dart:17, 23 `_stickerDropUnits`/`_shadowDropUnits` (4.0) and `_minOutlinePx` (1.0) are copies of city_marks.dart:47, 50, city_gate.dart:46 and city_tiles.dart:29 → one shared constant per value in the city art library (across jobs)
- **should** packages/party_host/lib/src/ui/city_hud.dart:185 and packages/party_host/lib/src/ui/stop_seat_column.dart:89 Both use `Key('stopTimer')`; stop_view_test.dart:153 finds one such Text today. The hand-over keeps the StopSeatColumn timer until a later job, so the wired screen would have two → remove the StopSeatColumn timer in the same job that mounts CityHud (across jobs)
- **should** packages/party_host/test/city/city_hud_test.dart (whole file) No test covers the ring: the SPEC's sweep (360 deg × secondsLeft / totalSeconds), an empty ring on reveal, and the clamp are unchecked → add a test in a new file (the guideline wants new tests in new files) (from: a)
- **could** packages/party_host/lib/src/ui/city_hud_dial.dart:167-210 `_TilePainter.paint` runs about 44 lines, over the 40-line guide → move the face and the dashes into two methods (from: a)
- **could** packages/party_host/test/city/city_hud_test.dart:110-138 The no-overlap test checks the caption only for overlap; its position (TV y 232..270, the SPEC's value) is never asserted → add an exact check (from: a)
- **could** packages/party_host/test/city/city_hud_test.dart:12-16 The HUD is tested as if it fills the whole frame (`CityStage.fit(frame)`), but SPEC line 16 says it lives in the map's stage slot, so the geometry differs once mounted → test in the slot before wiring (across jobs)

## Open questions
1. Phone Plaza pill centre: keep 672 (untested on Fredoka), move to >= 767 (unchecked on the board), or shrink the phone font? Suggested: measure on Fredoka first; keep 672 if it clears x 518, otherwise 767 only after a board-corner and token check.
2. SPEC's phone pill estimate (436..724, about 288 units) is wrong; the measured width is about 482 (Ahem). Should the SPEC be corrected? Suggested: yes, after the Fredoka measure.
3. Inset: a-report reads SPEC's "inset 0.09" as 18% of the way to the centre per corner (`_insetShare` 0.18). Suggested: keep 0.18 unless the mockup says otherwise.
4. Add city_gate_head_test.dart to allow: for the next job? It uses cityPlazaPillRect and passes. Suggested: yes.
5. Remove the StopSeatColumn timer in the job that mounts CityHud? Suggested: yes, in the same job.
6. Test the HUD inside the map's stage slot, not the whole frame, before mounting? Suggested: yes.

## Numbers against targets
- Phone Plaza pill left edge at centre x 672: 431 units (335.4 px; stage unit 0.5, origin x 120 px) against the target >= 526 units (383.0 px), from m.md step 1 → misses by 95 units; the m-report's centre for the target is x 767. Measured with Ahem, not Fredoka.
- Phone pill width: about 482 units (Ahem) against the SPEC estimate of 288 (436..724) → the SPEC estimate is wrong.
- Text floors: digits >= 24 px, other text >= 12 px at TV, tablet and phone (city_hud_test.dart font test) → meets on paper; a-report says it passes, not re-run here.
- TV caption: y 232..270 (a-report) against the SPEC's 232..270 → meets. Phone caption: 50.4 units tall (font 36 units from the 12 px floor, times 1.4), about 252..302 units; no target.
- Package tests: 93 (a-report); no target.

## Could not check
- No test, analyze or format was run (read-only job); pass or fail claims come only from the reports and run.log.
- Review reports for a and m do not exist (run.log:59 skipped the wave review), so this is the only review of the change.
- run.log has no PASS or FAIL line for the combined check after the hand-fixes (run.log:53-55); only the apply step follows.
- HEAD's city_marks_test result is expected to pass by construction (finding 1), not run.
- Real-font clearance at the phone, the board corner at x 767, and the renders in E:/AI/m17-scoping/hud4c-renders (outside the repo) were not seen.
- DRIVER-NOTES.md (untracked) is not in the read list and was not read.
- controller_app: grep found no test that names the city HUD or the pill; site-shot tests were not read.

## Commit message — a draft
hud4c review: run findings for Claude (no code change)

Review of the hud4c run (a4e33ef9..5990edff) as one change. Writes docs/briefs/m17/hud4c/REVIEW.md only.
Reports one must (a weakened phone-pill test), twelve should and three could, with the files for each.
Notes two hand-fixes and the record mismatch on the phone pill (commit d0ceadd4 says the assertion fails).
Open: the phone Plaza pill centre (Q1), the SPEC inset reading (Q3), and whether city_gate_head_test.dart joins allow:.

## Status row
hud4c review: findings written (1 must, 12 should, 3 could); open: phone Plaza pill centre and the weakened pill test (Claude's design), HUD guideline fixes, the stopTimer key clash at wiring.

## Delete
- none
