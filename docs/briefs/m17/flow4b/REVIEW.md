# flow4b run review (read-only)

## Summary

Verdict: one fix batch, plus one layout decision (the 56 px ToyCard overflow, Finding 3).
Counts: must 2 · should 7 · could 9 (18 findings). Skipped as verdicted or already in docs/code-health.md: every wave 1-6 item in REVIEW-VERDICTS.md, and the run-findings.md entries.
Five that matter most:
1. flow4b_render_test.dart:211 and :273 call `takeException()`, so the render test passes while a layout overflow is on screen (wave 7 must).
2. flow4b_render_test.dart:132 `saveBolts` adds 2 Bolts (`saveBonus`, rules.dart:71), not the 1 Bolt the shop frame is meant to show (wave 7 must).
3. night_scoreboard_widgets.dart:82: `_ScoreCard` overflows 56 px at 1152 px; the file is not in this run's diff, so the run's render tool surfaced an old defect.
4. stop_reveal_map.dart:28 and :44: `onDone` has no production caller (city_stop_view.dart:118), an unused parameter that s5 Q1 asked about.
5. Every seat, shop and banner "fits" claim is measured with the Ahem test font (wider than the real font); no real-font or device check exists yet.
Fix sizing: Findings 1, 2, 4 to 7, 11 to 14 all sit in flow4b_render_test.dart, so they run as three sequential jobs of three or fewer; Finding 3 (night_scoreboard_widgets.dart) and Finding 8 (stop_reveal_map.dart with its test) are separate jobs. No controller_app file references any changed file (grep), so no finding needs the `phone` tag.
Questions only the owner can answer: the layout call for the overflow and the compact seat rows (Q1, Q2); whether the reveal map's timing may run past its hold (Q5).

## Findings

- **must** packages/party_host/test/city/flow4b_render_test.dart:211 and :273 `_save` and the end of the test call `tester.takeException()` and only note the error, so a RenderFlex overflow (the 56 px ToyCard, Finding 3) leaves the test green → fail the test on any raised exception and record the overflow as a lib defect for Claude (from: wave 7). — fixed 27ad7282
- **must** packages/party_host/test/city/flow4b_render_test.dart:132 `night.saveBolts('p1')` adds `rules.saveBonus`, which is 2 in `CityRules.standard` (city_night.dart:159, rules.dart:71), so the host shop reads "You have 2 Bolts" and "Need 3 Bolts, you have 2", not the 1 Bolt the brief and s7-report assume → set the balance to 1 explicitly (for example, with `saveBolts` removed and the balance set in the rig) and assert the balance text before the frame is saved (from: wave 7). — fixed 27ad7282
- **should** packages/party_host/lib/src/ui/night_scoreboard_widgets.dart:82 `_ScoreCard` inside a `SizedBox` of the LayoutBuilder's width overflows by 56 px at 1152 px (s7-report Q1, reported not judged) → a layout decision for Claude: give the ToyCard a flexible or scrolling body; this file is not in the run's diff, so it is an older defect (from: wave 7).
- **should** packages/party_host/test/city/flow4b_render_test.dart:86 `_pump` mounts every frame, including the tablet (:46-47) and phone (:48) frames, in `HostLook.tv`, while phone and tablet use the menu look (test/support/all_looks.dart:14-15) → mount each frame in its own look, or render both looks (from: wave 7).
- **should** packages/party_host/test/city/flow4b_render_test.dart:257 the "mid-way" reveal frame is pumped to `revealStartMs` (400 ms), which is the first tile's step (the overtake callout asserted at :258 is step 0), so brief item 1(c) is not met → pump to a later step, and assert the callout there. (The wave 7 wording "before the first tile" is not exact: the timer fires at 400 ms.) (from: wave 7).
- **should** packages/party_host/test/city/flow4b_render_test.dart:268 `tap(..., warnIfMissed: false)` on the greyed Build card hides a missed tap, so "Build picked" is never shown and nothing fails → assert the pick, or stop and ask Claude how a greyed card is picked (from: wave 7).
- **should** packages/party_host/test/city/flow4b_render_test.dart:275-277 `overlap.txt` is written only after the loop; the first failing `expect` at :233-237 leaves no overlap file and no later PNGs → write each line as its frame is measured, before the `expect` (from: wave 7).
- **should** packages/party_host/lib/src/ui/stop_reveal_map.dart:28 and :44 `onDone` has no production caller (city_stop_view.dart:118 builds `StopRevealMap` without it); only stop_reveal_map_test.dart:114-121 uses it, and s5 Q1 asked about its timing → remove the parameter and that test, or wire it to the stop's end (from: across jobs).
- **should** docs/briefs/m17/flow4b/s7-report.md:1 has no review-rules part A self-check, and :20 "Computed values" gives no overlap values (the file was unreadable to the worker) → add the self-check, and the overlap lines once the owner reads `overlap.txt` (from: wave 7).
- **could** packages/party_host/test/city/city_stop_mount_test.dart:34-35 the comment calls the 3 s hold "the 3 s cap, not a floor", but `_revealHoldMinMs` is a floor (city_stop_provider.dart:175 `max(_revealHoldMinMs, …)`) → reword. REVIEW-VERDICTS (wave 2, item 8) says this was fixed by hand; the file still says it wrongly (from: wave 2, re-opened).
- **could** packages/party_host/test/city/flow4b_render_test.dart:227 and :240 `finish()` is skipped when an `expect` fails, so the stop is not torn down → wrap the body in `try`/`finally` (from: wave 7).
- **could** packages/party_host/test/city/flow4b_render_test.dart:279 `expect(lines, hasLength(...))` only checks the loop's own count → drop it, or assert `overlap=false` on each line (from: wave 7).
- **could** packages/party_host/test/city/flow4b_render_test.dart:95-142 `_mountStop` is about 48 lines and takes an `int game` flag (read at :132) → split the stop setup from the shop setup and use a `bool` (from: wave 7).
- **could** packages/party_host/test/city/flow4b_render_test.dart:32 `_defaultRenderDir` is a fixed `E:/AI/...` path, against the worker rule on hard-coded paths → owner decides: keep it, or make it required through `FLOW4B_RENDER_DIR` (from: wave 7).
- **could** Lines over 120 columns (Grep count of 121 or more characters): stop_reveal_steps.dart:76 and :86, city_stop_provider.dart:156 and :172, stop_reveal_map.dart:17, local_road_strip.dart:38, flow4b_render_test.dart:30 and :237, stop_view_test.dart:180, local_road_strip_test.dart:103, and night_scoreboard_screen.dart:164 (the text was already in the base) → rewrap; `dart format` was not run to confirm (from: across jobs).
- **could** packages/party_host/test/city/stop_reveal_switchback_test.dart:80 copies `_snapshot`, `_seats` and `_withTiles` from stop_view_thumby_test.dart, and flow4b_render_test.dart:95 has its own copy of the stop rig → move the shared rig into test/support (from: across jobs).
- **could** packages/party_host/test/city and packages/party_host/test: stop_view_test.dart is 481 lines (393 at base; test limit 500) and city_stop_mount_test.dart is 477 (537 at base) → split stop_view_test.dart before its next addition (from: across jobs).
- **could** docs/briefs/m17/flow4b/s1-report.md (Files changed), f1-report.md (Files) and s4-report.md (Files) omit the files the hand-fixes changed: city_stop_mount_screen_test.dart (run.log:25), city_stop_mount_test.dart hold pin (run.log:137) and the city_stop_view.dart build split (run.log:160) → add them to the reports so the change list is complete (from: across jobs).

- **could** docs/briefs/m17/flow4b/run.log:25, :137, :160 and :326 are the four HAND-FIX lines: s1 (test split, no tests-first proof, exempt added by the driver, report omits the new file), f1 (mount-test pin 3900 to 3000; the tie-at-0 proof exists in f1-report, the pin change is not in its Files list), s4 (city_stop_view.dart build split by a helper agent; no tests-first statement, not in the s4 report), f6 (rewrap and rename; exempt and f6-report exist). Each has a review report (wave1, wave2, wave6 reviews); the wave 2 review was transcribed by the driver (from: across jobs).

## Open questions

1. Overflow (Finding 3): fix the ToyCard layout now, or accept the overflow until the owner's device check? Suggest: fix it, since an overflow is a defect and the tool now reports it.
2. Compact seat rows at 3 columns and the 12 dp text floor (SPEC.md:27, :33): Ahem cut names in the test (f3 Q2). Suggest: accept, and check on the phone host with the real font.
3. Does a shop card fit at 1200x540 at 0.667 with the real font (s3 Q1; card area about 166 frame px)? Suggest: check on a device; until then soften RELEASE-NOTES.md, which says "shows every card in landscape".
4. Panel height target "under 260 frame px" (s3.md:9): s3 measured the card area (261 dp for the whole panel). Suggest: accept the card-area reading and record it in the SPEC.
5. The reveal map plays past its hold when more than about 16 tiles all overtake (24.4 s against 20 s; REVIEW-VERDICTS wave 5). Suggest: keep the verdict (accepted cut), and remove `onDone` (Finding 8) with it.
6. The map runs on plain Timers, but the hold runs on `nightScheduleProvider`, so a pause during the reveal is not covered (wave 1, wave 5). Suggest: keep as code-health; owner to confirm the pause rule.
7. Token and stud on a built tile share one colour (s3 Q3, f3 Q3, city_stop_panel.dart:132 area). Suggest: keep it, matching the host's own shop strip.
8. The 900 px switch in city_stop_panel.dart:27 and :131 is effectively dead (f3 Q1). Suggest: remove it in a later job.
9. Escape with the stop panel up still opens the leave dialog (s2 Q2; verdict: unchanged). Suggest: leave as is.
10. Shop PNG names `shop-<frame>-host.png` and the 2-seat shop frame, and the reveal frames drawn with 3 seats only (s7 Q2 to Q4). Suggest: accept the names; add an 8-seat stop frame only if the owner wants the full view.
11. Road strip is flat, not isometric (DRIVER-NOTES; SPEC S3 decision). Suggest: accept, as the SPEC decided.

## Numbers against targets

- Reveal hold: 3900 ms (one tile, tie passes nobody), 3000 ms (floor), 2400 ms raw with no tiles lifted to the 3000 ms floor; 40 tiles give 27300 ms, cut to 20000 ms. Meets the 3 s floor and 20 s cap. Misses the SPEC "steps speed up" rule (SPEC.md:22); a 16-tile all-overtake reveal is 24400 ms against 20000 ms, the accepted cut (verdict wave 5).
- Seats: phone with panel and banner, 8 compact seats: 3 columns by 3 rows, 101 px in a 104 px list (f3). Meets the "no scroll, scroll extent 0" target in Ahem only. Row 7 used to end at 470 px against a 456 px limit; fixed.
- Seats, text floor: 12 dp real (SPEC.md:27): not measured with the real font; the compact rows are cut in Ahem (f3 Q2). Unverified.
- Map share: at least 35% of body (f3): meets.
- Banner: 127 px before the one-row headline (s4), about 80 px after (f3 claim, not measured in the report). Unverified.
- Cards: tap floor 48 dp = 72 frame px at 0.667 (s3); cards at least 48 dp in tests: meets. Card area 166 frame px at 1200x540 0.667 with Build and Roadworks: may need scrolling; every card visible (SPEC.md:32) is not shown. Misses or unverified.
- Panel height: 261 dp for the whole panel against "under 260 frame px" (s3.md:9): misses as written; the card-area reading is in Open question 4.
- Layout errors: 56 px ToyCard overflow (s7 Q1) against zero: misses, and the test does not fail on it (Finding 1).
- Overlap: `overlap=false` on all six stop frames per s7; the values were not read by the worker or by this review. Unverified.

## Could not check

- The render PNGs and `overlap.txt` in E:/AI/m17-scoping/flow4b-renders: not opened here; the s7 worker could not read them.
- Real-font rendering of the seat rows, the banner, the shop cards and the reason text: every fit is measured in Ahem, which is wider than the real font.
- Phone host setups for the reveal and the compact rows ("Show on this device", joined phone, one build older), and the pause, host-away and dropped-link combinations on the reveal map (review-rules part A items 1 and 3): not traced past the changed files.
- No tests, analyzer, `tools/mine.sh` or `dart format` were run (read-only); every number in the reports is unverified here.
- The wave 1 review FAIL (run.log:23) names `.dart_tool/run-jobs/...run-review.log`, which is not in this worktree; the cause is unknown.
- The wave 2 review report was transcribed from a log by the driver (wave2-review.md), not re-run.
- Whether a 56 px overflow reproduces outside the render test (the render test is the only report of it).
- Fixed, unverified: needs device check (cause not measured on a device; Ahem only):
  - f3 seat rows, compact three-column rows and the one-row headline (f3-report: measured in Ahem, real font not run).
  - s4 gate banner in the left column (s4-report: measured in test font).
  - s3 two-column shop cards and the greyed-card reason (s3-report Q1: real font not checked).
  - f4 "Road is finished" reason: the tests never failed on the old behaviour (f4-report:24-25, the old code failed to compile).
  - f5 tilesLeft from the engine: the old-code value was read from the formula, not run (f5-report:25).
  - f6 panel cache clear: not observable in any widget test (f6-report: exempt).

## Commit message — a draft

flow4b run review: findings only, 2 must and 7 should

Read-only review of everything the run committed, against the coding
guidelines and review rules. Writes only this report. The must items
are in the wave 7 render test: it hides layout errors (takeException)
and shows 2 Bolts where the brief asks for 1. Also listed: the render
test's look and overlap-file ordering, an unused onDone parameter, and
reports that omit the hand-fixed files. No code or test changed.

## Status row

flow4b run review: done, 18 findings (2 must, 7 should, 9 could); open: fix the render test (must and should items, one file), decide the 56 px ToyCard overflow, real-font and device checks of seats, shop and banner, and the 3 s floor comment.

## Delete

- none
