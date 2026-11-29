# stop3bfix run review

## Summary
Verdict: one fix batch.
Counts: must 0, should 6, could 5.
Scope read: the run's commits 41fe6f22 (t1) and the run log; run-findings.md (one finding, carried over); t1-report.md; the city_stop_view.dart and stop_view_thumby_test.dart diff; host_frame.dart:95-165; stop_view_test.dart helpers. No per-job review reports, STATUS.md or REVIEW-VERDICTS.md exist for this folder, so nothing was skipped as already verdicted.

Top five:
1. The side reservation applies only when a local panel is shown (city_stop_view.dart:96-98). Without a panel, a side frame's map and seats still run under Thumby's column once he is drawn.
2. The test's strip arm is unreachable (stop_view_thumby_test.dart:111-113): no case frame is strip, so it is a dead branch.
3. The test checks only the side frame in practice. Its title names panel, map, timer and seats, but corner frames assert nothing beyond the spot, and only seat p0 is checked.
4. inFrame divides global rects by scale without subtracting the frame's origin (stop_view_thumby_test.dart:93-95). It passes only because each device size equals frame × scale exactly.
5. host_frame.dart:159-165 says that until M17 draws Thumby the stage keeps the whole frame. That is now wrong for the stop view.

Questions only the owner can answer:
- Should the side space be reserved even with no local panel? Suggested: yes, reserve whenever the spot is side.
- Keep the strip arm for a future strip frame, or drop it? Suggested: drop it until a case uses strip.
- Orphaned flutter_tester (pid 59740, 71795 s old) was listed at run start and not killed. Suggested: owner stops it by hand.

## Findings
- **should** packages/party_host/lib/src/ui/city_stop_view.dart:96 The side padding is applied only when `slot != null`, so a side frame without a local panel gives the map and seats the full width that Thumby's column will take → make the padding depend on `info.thumbySpot == ThumbySpot.side` alone, or have the owner confirm the panel-only rule (from: t1)
- **should** packages/party_host/test/city/stop_view_thumby_test.dart:111 The `ThumbySpot.strip` arm can never run: none of the three `_cases` frames is strip (960x600 gives extraH 60, under the 120 px minimum) → delete the arm, or add a strip frame and its device size to `_cases` and `_devices` (from: t1)
- **should** packages/party_host/test/city/stop_view_thumby_test.dart:71 The title promises the panel, map, timer and seats stay out of Thumby's space, but corner frames (960x600, 960x540) only check the spot, and seats check only `stopSeat-p0` → rename the test to what it checks, or check every seat and assert the corner frames' layout too (from: t1)
- **should** packages/party_host/test/city/stop_view_thumby_test.dart:93 `inFrame` takes the global rect divided by scale and never subtracts the frame's own origin, so a letterboxed frame would be measured wrong without failing → subtract the HostFrame's origin (its render box's global offset) before dividing by scale (from: t1)
- **should** packages/party_host/lib/src/ui/host_frame.dart:159 The `ThumbySlot` doc says that until M17 draws him the stage keeps the whole frame, so no screen moves when he arrives; the stop view now reserves the side space before Thumby is drawn → name the screens that reserve the side rect, or change the doc to say so (from: t1)
- **should** docs/briefs/m17/stop3bfix/t1-report.md:1 The report has no `## Summary` block (the per-job rule; run-findings.md records this) → add a Summary block at the top of the report (from: t1)
- **could** docs/briefs/m17/stop3bfix/t1-report.md:1 The brief asks for measured panel and rect numbers. The report gives the brief's base position (x 900–1200) and the "<= 960.5" assertion, but not the measured right edge before or after the fix → record the measured values (from: t1)
- **could** packages/party_host/lib/src/ui/city_stop_view.dart:76 The `localPanel` doc says the map, timer and seats "stand in the left column", which holds only in a side frame now, and the doc does not mention the pad → add one sentence on the side pad (from: t1)
- **could** packages/party_host/test/city/stop_view_thumby_test.dart:37 `_snapshot`, `_seats` and `_shop` are copied from packages/party_host/test/city/stop_view_test.dart:54-100, so two copies can drift → move them to one support file and import it from both tests (from: across jobs)
- **could** packages/party_host/test/city/stop_view_thumby_test.dart:11 The `package:protocol` import sits in its own block after a blank line; stop_view_test.dart:13 keeps it in the package block → match stop_view_test.dart's import order (from: t1)
- **could** packages/party_host/test/city/stop_view_thumby_test.dart:16 The comment cites "owner, Nov 28" as its source (copied from stop_view_test.dart:18); a comment should say why → cite the design decision, not the person (from: t1)

## Open questions
- Reserve the side space even with no local panel? Suggested: yes (finding 1).
- Keep the strip arm? Suggested: delete it until a case uses strip (t1 Q1; the brief expects no strip frame).
- t1 Q2: stop_view_test.dart's 1200 frame with a panel now reserves 240 px. Suggested: leave it; its assertions pass per t1, and add a side-frame case only if the owner wants one.
- Orphaned flutter_tester pid 59740 (run.log, 20:55:45). Suggested: owner stops it by hand; the job never kills processes.
- Was the combined check a PASS? run.log records the check phase but no PASS line, and t1 says "see the final answer". Suggested: treat it as unconfirmed until a PASS line is in the log.

## Numbers against targets
- Frames and spots: 1200x540 side (extraW 240, side rect x 960–1200); 960x600 corner (extraH 60 < 120); 960x540 corner. The brief expects side, corner, corner: met.
- Panel right edge: the brief's base position is x 900–1200 (not measured in t1). After the fix t1 only states "at most 960.5". Target 960 + 0.5 tolerance: met per t1's claim, not confirmed by a measured number.
- Tolerance: 0.5 frame px (test's `_edgeTolerancePx`).
- Line counts (targets: about 300, lib hard limit 380/400, tests 500): city_stop_view.dart 232; host_frame.dart 182; stop_view_thumby_test.dart 124; stop_view_test.dart 393. All within limits.
- `build` in city_stop_view.dart is lines 81–135 (about 55 lines), under the 60-line target.
- Tests: t1 reports 29 tests in the three files pass. Not re-run here.

## Could not check
- No test, analyzer or format run: this job is read-only by rule.
- The look on a real device (the side reservation is checked in the widget harness only).
- The tools/mine.sh result: not in run.log or the t1 report.
- Interactions with the pause menu, host away, a dropped link and leaving: the change alters layout only, not state, so I did not trace them.
- Whether controller_app's phone tests pin CityStopView: controller_app/test/support/host_app.dart imports party_host, but I did not confirm that the stop view is pinned.
- docs/coding-guidelines.md: read only through the worker's extract, not in full.
- Hand-fixes: run.log has no HAND-FIX lines, so there is nothing to check for tests-first proof or review report.
- Unverified fixes: none by the brief's test. The t1 fix is reproduced in the harness (the test fails on the base, per run.log), but not on a device.
- Fix-job sizing: finding 1 and 7 are both in city_stop_view.dart (job A, phone-pinned possible). Findings 2, 3, 4 are in stop_view_thumby_test.dart (job B). Finding 6 touches stop_view_thumby_test.dart and stop_view_test.dart, so it cannot run in the same wave as job B. Finding 5 is host_frame.dart alone (job C). Findings 8 and 9 share the thumby test file, so fold them into job B or run them after it. Finding 10 and 11 are report edits (job D).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.
stop3bfix run review: one fix batch of 11 findings, no code changed

Reviewed the run's commit 41fe6f22 (t1) as one change. Found the side
reservation is limited to a local panel, a dead strip arm and a test
scope that overclaims. Also found the ThumbySlot doc and the t1
report's Summary block. No code or documents changed by this review.

## Status row
stop3bfix run review: done, one fix batch of 11 findings (6 should, 5 could); owner to answer the side-space question and the strip arm before the batch runs.

## Delete
- none
