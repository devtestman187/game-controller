# Run review: gate3a (base 632fdea6 → f9d829a6)

## Summary

Verdict: **needs Claude's design** (two behaviour questions: a restart during a stop, and whether a used Roadworks offer survives; the rest is one fix batch).
Counts: **must 5 · should 17 · could 16** (38 findings, de-duplicated across the six per-job reviews, run.log and the whole change).
Carried over: every per-job finding still true in the final code (checked by reading the current lines). Dropped: none. Partly fixed: the pause-during-pick case is now tested in stop_gate_test.dart, but city_stop_gate_pick_test.dart still has no pause test.
No run-findings.md, STATUS.md or REVIEW-VERDICTS.md exists, so nothing was skipped as already verdicted.

The five that matter most:
1. The p6 restart test never closes the first host, server or phones (city_night_frame_test.dart:278-280). The restart is not a real restart.
2. A restart during the reveal hold after a stop's commit may re-run that stop and pay or offer Roadworks again (city_stop_provider.dart:134, night_flow_controller.dart:115). Read from code, not run, and untested.
3. The stop guard tests pass on the old code (stop_gate_test.dart:146-178): they prove nothing about the gate rule.
4. Roadworks places are never cleared after the card is used, and they are now saved, so the offer survives a restart (city_night.dart:128, :197).
5. The g3t report has no review-rules part A self-check (g3t-report.md:1), and the co job has no review at all.

Owner questions: see Open questions (Q3 Roadworks, Q4 restart after the last round, Q5 restart after commit).
Fix-job split (3 findings or fewer, no shared files, by file): A stop_gate_test.dart (guard tests, timeout test, bare 1000); B city_night_frame_test.dart restart and column width (restart close, line 79, dir!); C city_night_frame_test.dart stop checks (reveal totals, champion on screen, bare numbers and test bodies); D city_stop_gate_pick_test.dart frame scales, tap target, all looks; E city_stop_gate_pick_test.dart unused parameter and _mount, plus stop_controller.dart doc and StopRounds doc; F gate_round.dart, gate_round_test.dart and the rules field; G city_night.dart, city_night_json.dart and the restore test (Roadworks clear, place bound, roadworks loop, library doc); H docs (g3t-report self-check, p6-report self-check). Phone-pinned (controller_app tests): none; the run's symbols are not used in controller_app.

## Findings

- **must** packages/party_host/test/systest/city_night_frame_test.dart:278 The "restart" closes only the container (`first.container.dispose()`, line 280); the first Systest with its server, host and phones stays open, so the comment "a new server" is false → `await first.t.close()` before the second rig, and fix the comment (from: p6). [closed: fixed in f1/f2/hand fix, see REVIEW-VERDICTS.md; exemption confirmed]
- **must** packages/party_host/test/systest/city_night_frame_test.dart:79 The line is 121 columns (the only over-120 line in the run's files), so "format clean" in p6-report is wrong → wrap it as dart format does (from: p6). [closed: fixed in f1/f2/hand fix, see REVIEW-VERDICTS.md; exemption confirmed]
- **must** packages/party_host/test/city/stop_gate_test.dart:146 The old-app test, and the same pattern at :156, :163, :171, :178 (also :201, :245), assert only that the build round starts with all seats; the old code does that too → add a positive control to each (the gate round starts when the guard is lifted), so each fails on the old code (from: wave2). [closed: fixed in f1/f2/hand fix, see REVIEW-VERDICTS.md; exemption confirmed]
- **must** packages/party_host/test/city/city_stop_gate_pick_test.dart:157 All five acceptance tests pass on the code as it was (run.log, 22:56:48 "exempt by its brief"), so none shows the behaviour is new → Claude confirms the exemption in writing, or shows each fails on the pre-g3p2 code (from: wave3; a decision). [closed: fixed in f1/f2/hand fix, see REVIEW-VERDICTS.md; exemption confirmed]
- **must** docs/briefs/m17/gate3a/g3t-report.md:1 The report has no review-rules part A self-check (A1–A6), which guidelines §11 requires → add the six one-line answers, each with its test or "not affected" (from: wave4). [closed: fixed in f1/f2/hand fix, see REVIEW-VERDICTS.md; exemption confirmed]
- **should** packages/party_host/lib/src/city/city_night.dart:128 `crewBuild` never clears `_lastPlaces` (set only at :197 and restored at :335), and the save now keeps them (city_night_provider.dart:57), so a used Roadworks offer comes back after a restart → owner decides; if it ends on use, clear the used place in `crewBuild` with a test (from: rw).
- **should** packages/party_host/lib/src/night/city_stop_provider.dart:134 `commit()` saves the night (city_night_provider.dart:57) and the stop's builds and Bolts; if the host restarts during the reveal hold, `NightFlowController.resumed` re-arms the stop of the last recorded round (night_flow_controller.dart:115), so builds, Bolts and Roadworks may apply a second time. Test B restarts before the stop closes only. Read from code, not run → a test that restarts after commit, then a fix (across jobs; unverified).
- **should** packages/party_host/test/city/stop_gate_test.dart:136 "no pick before the time is up" calls `_pickAndClose(rig, null)` (line 139), which closes the round at once, so the timeout never runs → elapse `gatePickDuration` on a fake clock, or rename the test (from: wave2).
- **should** packages/party_host/lib/src/city/stop_controller.dart:1 The library doc still says "a single choice round where every present player picks Build or Save at once", which is no longer the whole stop → say the gate pick round comes first for the sole winner (from: wave2).
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:30 The frames pass sizes only; `pumpHost(size:)` (line 101) gives scale 1.0 (read from host_frame.dart:49, not run), not the brief's 0.667 / 1.333 / 2.0 → build `HostFrameInfo` at those scales as stop_view_test.dart:21-23 does, or assert the scale and report its value (from: wave3).
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:169 `rect.height * scale` scales a rect that `getRect` already gives in device px, so a 24 px card passes at scale 2.0 → compare `rect.height` with `_minTapDp - _toleranceDp` (from: wave3).
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:156 The tap-target and overflow checks run only in the default look; review rule A6 needs every look → run the frame loop through the all-looks helper, as stop_view_test.dart:15 does (from: wave3).
- **should** packages/party_host/test/city/city_stop_gate_pick_test.dart:47 `_Scheduler.schedule(Duration after, …)` never reads `after` → drop the parameter, or assert it equals `gatePickDuration` (from: wave3).
- **should** packages/party_host/test/systest/city_night_frame_test.dart:113 `finishStop` takes each stop payment from the reveal the code returned, so the "by hand" stop total is the code checked against itself → compute the Build and Save cost from the test's own picks and compare (from: p6).
- **should** packages/party_host/test/systest/city_night_frame_test.dart:253 Test A says it reaches the final scoreboard but checks only `isOver` and `champions()` → add a `find.text` check for the champion in both looks (from: p6).
- **should** packages/party_host/test/systest/city_night_frame_test.dart:263 `dir!` is used on the nullable `runAsync` result (lines 264-265) → `if (dir == null) fail('no temp directory')` first (from: p6).
- **should** docs/briefs/m17/gate3a/p6-report.md:27 The self-check says a TV or PC host is covered, but no TV host is built (only `toyTvProvider`, a look on the phone host), and line 29 says leaving is covered by `isOver`, which is the night ending → write "TV host: not covered" and "leaving: not covered" (from: p6).
- **should** packages/party_host/lib/src/city/gate_round.dart:85 `gatePickDuration` is `Duration(seconds: 10)`, a second copy of `CityRules.standard.gatePickSeconds` (rules.dart:76); that rules field (rules.dart:119) is now read by no lib code, so it is dead config → read `night.rules.gatePickSeconds` in stop_controller.dart, or drop the field (rules.dart is outside the g3p1 allow list) (from: wave1; across jobs).
- **should** packages/party_host/lib/src/city/gate_round.dart:135 The `ArgumentError` branch of `gateOn` has no test → add one in gate_round_test.dart, group "the gate on a rival" (after line 227), that expects `throwsArgumentError` for `gateOn(night, 'nobody')` (from: wave1).
- **should** packages/party_host/lib/src/city/stop_controller.dart:251 A pick of a rival the 6-cap or the Plaza rule dropped is refused silently (`gateRivals(...).contains(target)`); no test covers it and the g3t report does not list it → add a case in stop_gate_test.dart, or list it under Decisions (from: wave4).
- **should** packages/party_host/test/city/gate_round_test.dart:107 The test name "are every other player in slot order" states the old rule; `gateRivals` now sorts furthest first and the test passes only because every rival has 0 tiles → rename it and give a rival tiles (from: wave4).
- **should** packages/party_host/lib/src/ui/puzzle_screen_widgets.dart:11 The co job (f71fe07a) has no review: no wave5 review report and no "reviewed" line in run.log, so its `_resultsHead` change had no per-job review → Claude schedules a review of it; this run's read found no defect in the lib code (across jobs).
- **could** packages/party_host/test/city/stop_gate_test.dart:194 The bare `1000` in `_pauseAtMs ~/ 1000` (and :198) → `Duration.millisecondsPerSecond` (from: wave2).
- **could** packages/party_host/lib/src/city/stop_controller.dart:31 The `StopRounds` constructor doc lists the parameters but not `nameOf` (its own doc is at :185) → add "[nameOf] names a gate card's rival" (from: wave2).
- **could** packages/party_host/lib/src/city/stop_controller.dart:191 `_pausedAtMs` is cleared only in `resume` (line 201), so if a paused pick were ever closed, `secondsLeft` would stay frozen on the build round → clear it in `_endGatePick`. Latent: nothing closes a paused round today (from: wave2).
- **could** packages/party_host/test/city/gate_round_test.dart:194 The expected card ids are written `'${gateCardPrefix}p2'`, so the test reads the prefix from the code it checks → write the literals `'gate:p2'` and `'gate:p3'` (from: wave1).
- **could** packages/party_host/test/city/gate_round_test.dart:130 `buildTiles` loops `while (night.bolts(id) < tileCost) saveBolts(id)`; if `saveBolts` ever adds nothing it hangs instead of failing. The same unbounded loop is at packages/party_host/test/puzzle_coop_results_test.dart:38 and in round_log_test.dart's second new test → bound each, or share one bounded helper (from: wave4; across jobs).
- **could** packages/party_host/test/city/gate_round_test.dart:155 The tie test repeats the assertion of the test at :149; the "six or fewer" test at :168 uses five rivals, not the six that is the cut's boundary → fold the tie test in and add an exactly-six case (from: wave4).
- **could** packages/party_host/test/city/city_stop_gate_pick_test.dart:86 `_mount` is 56 lines (guideline §3: about 40) → split the server and roster setup from the stop start (from: wave3).
- **could** packages/party_host/test/systest/city_night_frame_test.dart:244 Bare round numbers (`finishStop(4)`, `placeBolts(…, 5)`, and 2 at :273, :286, :294, :296) sit beside named `_nightRounds` / `_gateRound` / `_teamRound`, and `game: 'puzzle'` at :226 is a literal → use the named constants and the game registry (from: p6).
- **could** packages/party_host/test/systest/city_night_frame_test.dart:210 Test A's body is 48 lines (210-257) and test B's 51 (260-310), over the ~40-line guide → move each round script into a named helper, for example `_playRounds` (from: p6).
- **could** packages/party_host/test/city/city_night_restore_test.dart:85 The `roadworksFor` loop compares restored with original only, so "both false" passes → assert `roadworksFor('p2')` is true (computed: 2 players, no kids, no gate, p2 last → true) (from: rw).
- **could** packages/party_host/lib/src/city/city_night_json.dart:64 `lastPlacesFromJson` accepts any place of 1 or more, so a 2-player night can restore place 99 → also require `place <= owners.length`, with a test (from: rw).
- **could** packages/party_host/lib/src/city/city_night_json.dart:1 The library doc lists tokens, gate and Bolts but not built tiles or the last-round places → add them (from: rw).
- **could** packages/party_host/test/puzzle_coop_results_test.dart:51 The tests type `'Draw!'` and `'Done!'` as literals (also :52, :63, :87) where `HostText.draw` and `HostText.done` exist → use the constants (across jobs).
- **could** packages/party_host/test/puzzle_coop_results_test.dart:19 The round push is written out twice (here and at :71-81), and the `runOutOfTime` loop (:37-41) is repeated in round_log_test.dart → one helper each (across jobs).
- **could** packages/party_host/test/city/stop_gate_test.dart:24 `_Clock`, and `_Scheduler` / `_NoTimer` in city_stop_gate_pick_test.dart:39-62 and city_night_frame_test.dart:40-60, are three copies of the same fakes → one shared support fake (across jobs).
- **could** packages/party_host/lib/src/text/host_text.dart:119 The file is 380 lines, already at the limit before this run; co's hand-fix trimmed comments to fit, so the next change to it needs a split first. city_night.dart is at 378 and stop_controller.dart grew from 227 to 297 in this run (across jobs).

## Open questions

1. Keep the g3p3 tests-first exemption? Suggested: keep it, and state in that job's report that the five tests exercise g3p2 behaviour.
2. Gate placed at pick end, not at lock (brief item 1 wording)? Suggested: keep the code (pick end), and correct the brief.
3. Roadworks offer after the card is used: survive a restart or end? Suggested: end it (clear the used place in `crewBuild`), since a second free tile is the risk.
4. A restart after the last game skips round 5's stop (`night_flow_provider.dart:28`)? Suggested: run that stop like the others; the flow should not skip it.
5. A restart after a stop's commit re-runs that stop (the restart-after-commit should above)? Suggested: no; a committed stop must not re-run, and a test should pin it.
6. Test B pins "the open stop restarts from its start and the earlier pick is lost"? Suggested: keep the pin as today's behaviour and label it so.
7. Can an away player be gated (`gateRivals` reads `playerIds`)? Suggested: yes.
8. A pick of a rival the cap or Plaza rule dropped is refused silently? Suggested: keep it and add a test.
9. rw and g3t have no "tests-first ok" line in run.log, though their reports claim a red run? Suggested: accept the reports with a note, or have the runner log the red run.
10. co's tests-first was a compile failure (`HostText.boardSolved` missing), not a behaviour failure? Suggested: accept under the new-string exemption, and do a device check of the headline.
11. The Q-G rule (six furthest, ties to the lower seat) has no row in docs/decisions.md? Suggested: add the row with the owner's wording.
12. The join flow with two phones on one side is untested (co-report Q1)? Suggested: add one join-flow test before co is signed off.
13. Does the host-phone panel pick up the swapped build round (no `controller.changes` on the swap)? Suggested: add a test that it does within one tick.

## Numbers against targets

- Gate-card tap target: target 48 dp; the check measures `rect.height * scale` at a scale the test does not set (1.0 by reading), with a 0.05 tolerance → **miss / unverified** (not printed).
- Frame scales: brief 0.667 / 1.333 / 2.0; the acceptance test runs at 1.0 by reading → **miss**. The systest frame is 1200x540 at 0.667 as the brief says → met.
- Gate pick duration: target 10 s; `gatePickDuration` 10 s, `CityRules.gatePickSeconds` 10 → met today, with two copies (the gate_round.dart:85 should).
- Line length 120: systest city_night_frame_test.dart:79 is 121 → **miss**. Over-120 lines already in touched files, not from this run: host_text.dart:140, city_night.dart:38 and :201.
- File size: stop_controller.dart 297 (target about 300) → met, near; city_night.dart 378 and host_text.dart 380 (limit 380) → met, at the limit; gate_round.dart 72; city_night_json.dart 118; city_night_frame_test.dart 311 (tests: 500 hard) → met.
- Function length: `_mount` 56 (target about 40) → **miss**; systest test bodies 48 and 51 → **miss**, soft.
- Tests-first (run.log): proof for g3p1, g3p2, co, p6; exempt for g3p3; **no line for rw and g3t** → 2 of 7 jobs missing a line.
- Per-job reviews: 6 review reports for 7 committed jobs; co has none → **miss**.
- Test counts from the reports (mine.sh, touched tests only, not a total): gate_round 20 (g3p1) and 5 more (g3t); stop_gate 13; city_stop_gate_pick 5; co 3 + 2 + 1; rw 4; p6 3.

## Could not check

- No tests, analyzer or formatter were run: the job is read-only, and I used only git diff/show, grep and reads.
- Whether the g3p3 and stop tests fail on the old code: only run.log lines and reports; no checkout (not allowed).
- Scale per frame and `getRect` in device px: read from host_frame.dart:49, :51 and host_harness.dart:83-84 through the job reports; not printed.
- Restart after commit (the restart-after-commit should): traced to city_stop_provider.dart:134, city_night_provider.dart:54-57 and night_flow_controller.dart:115 only; not run, and the reveal-hold timing was not traced fully.
- The stop suite under the new rival order (stop_gate_test.dart:110 expects `gate:b, gate:c, gate:d`): not run by any job (g3t-report.md:40-42).
- The host-phone panel re-read on the swapped round (city_stop_panel.dart:42, :78): not read here.
- round_log_test.dart: read as a diff only; its new test's line numbers are not in the diff header, so the finding cites the file.
- docs/coding-guidelines.md and docs/review-rules.md were not re-read; the worker extract was used.
- Unverified fixes, to be marked "Fixed, unverified: needs device check" by Claude: (a) the co headline, `puzzle_screen_widgets.dart:11-12`, whose tests-first was a compile failure only (co-report.md:21-23); (b) the g3t sort and cap, `gate_round.dart:109-121`, whose red run is in the report only (g3t-report.md:10-12); (c) the rw restore, `city_night.dart:335` and `city_night_json.dart:59`, whose three red tests are in the report only (rw-report.md:6); (d) the HAND-FIX comment trim, `host_text.dart:119`, mechanical, no test.
- Phone pin: a grep of controller_app for the run's new symbols (gatePickTitle, boardSolved, gateRivals, lastPlacesFromJson) found none.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

docs: run review of gate3a (632fdea6..f9d829a6), findings only

Adds the review of the whole gate3a run (seven committed jobs) to
docs/briefs/m17/gate3a/REVIEW.md: 5 must, 17 should, 16 could, read
against the coding guidelines and review rules. No code, test or other
document changed. Main open items: the p6 restart test does not close
the first host; a restart after a stop's commit may re-run that stop;
the stop guard tests pass on the old code; Roadworks places survive use.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

gate3a run review written (REVIEW.md, verdict needs Claude's design: 5 must, 17 should, 16 could); open: the 5 musts, the restart-after-commit and Roadworks-survival design calls, the co job with no review, 13 open questions.

## Delete — the files to delete, one `- path` line each (only files you may change), or `- none`. You can't delete files: the script deletes these after you finish.

- none
