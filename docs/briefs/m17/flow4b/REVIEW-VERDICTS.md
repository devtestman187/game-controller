# Wave 1 verdicts (wave1-review-report.md)
- stop_reveal_steps.dart:88 tie at 0 counts as a pass (first tile of most seats passes a rival at 0) - must (party feel: callout floods) - fixed by f1 (SPEC S1 now: rival lead must be above 0)
- local_shop_panel.dart:70 reason wrong when no tiles left and Bolts short - must - fixed by f1
- local_shop_panel_test.dart:13 frames lack 640x360 - minor - done in f1
- city_stop_provider.dart:183 hold ignores the night pause - minor (the old 3 s hold was the same plain schedule timer; longer now) - docs/code-health.md
- city_stop_provider.dart:133 before taken at start of run() - invalid (nothing changes before commitStop; the picks are applied there)
- stop_reveal_steps.dart:70 over 20 s cut instead of sped up - minor (max 24 tiles at 600 ms stays under) - docs/code-health.md
- s3-report no Summary / tests not run on old code, revealHoldFor unit name, systest recomputes hold, Up-to-here pill check, escape one-route, 3 s floor test - minor/could - docs/code-health.md
- Escape with the stop panel up still opens the leave dialog - invalid (unchanged, only the beat is in scope)

# Wave 2 verdicts (wave2-review-report.md)
- 1 must city_stop_mount_test.dart:36 hold change landed in s4's commit instead of f1's - closed: history stays (unpushed, same wave); the pin is right at the wave tip
- 2 must stop_view_test.dart:57 / s4-report: 4th seat must-have (M3) not met at 8 seats and panel+banner on short frames - must - fixed by f3
- 3 must local_shop_panel.dart:70 Road-is-finished order not done (panel lacks tiles-left) - must - fixed by f4
- 4 should 900 px switch untested - f3 tests it
- 5 should test name says 4 to 8 seats, cases hold only 4 - f3
- 6 should city_stop_view.dart 323 lines - f3 moves the seat column to its own file
- 7, 10 reports without Summary / Files list - minor - docs/code-health.md
- 8 could "3 s floor" comment wrong in mount test - trivial - fixed by hand at wrap-up
- 9 could three stop_reveal_map tests menu look only - minor - docs/code-health.md

# Wave 3 verdicts (wave3-review-report.md)
- 1 must stop_seat_column.dart:200 _stackPx six parameters - must - f5
- 2 must city_stop_gate_pick_test.dart:237 banner test passes on old code - must - f5
- 3, 8 should city_stop_panel.dart:134 tilesLeft one short of engine (city_night.dart:92 counts the Plaza; Build allowed while above 0) - real - f5
- 4 should 5 to 8 seat full-text case gone from stop_view_test - minor - docs/code-health.md
- 5 should "third" vs 0.35 doc - f5
- 6 should compact constants lack dartdoc - f5
- 7 should StopSeat import cycle stop_seat_column <-> city_stop_view - minor (s6 edits city_stop_view in the next wave) - docs/code-health.md
- 9 could doc typo - f5
- 10 could timer Text maxLines - f5
- 11 could plan built twice per build - minor - docs/code-health.md
- 12 could banner test one look - f5 (forEachLook)
- 900 px switch (city_stop_panel.dart:103) effectively unreachable, null branch untested - minor, kept - docs/code-health.md
- 3-column compact rows (needed for 7-8 seats on phone host) accepted; real-font check is in the s7 renders and the owner device check
- tests in existing files: accepted (briefs named them); not a finding

# Wave 4 verdicts (wave4-review-report.md)
- 1 must city_stop_gate_pick_test.dart:249 headline maxLines test passes on old code - accepted, not a defect: the behavior (one-row headline when why-text is capped) already existed (gate_banner.dart:73); the test now pins it in every look and frame. Not failing-first; stated in REPORT. No fix job.
- 2 should no test reads stopTimer maxLines - minor - docs/code-health.md
- 3, 4 could rig test comment, lessThan(tileCost) loose - minor - docs/code-health.md
- 5 could doc "35%" repeats the constant - kept
- decision: timer Text clipped to one line (was wrapping) - accepted, it is the measured cap

# Wave 5 verdicts (wave5-review-report.md)
- 1 must stop_reveal_map.dart:76 map not capped to 20 s hold - minor, consistent with wave 1 verdict (20 s cut accepted; only a 16-tile all-overtake reveal exceeds it, the final board shows next) - docs/code-health.md
- 2 must s6-report.md no Summary/self-check - minor (same class as wave 1 reports; runner ran format/analyze/tests green) - docs/code-health.md
- 3, 4 should tests in existing file / not failing-first - accepted: brief named that file; stated in REPORT
- 5 should _stepsOf cache untested - minor - docs/code-health.md
- 6, 9, 10 docs, cache clear - f6
- 7 should 10 constructor parameters - minor - docs/code-health.md
- 8 should map Timers vs nightScheduleProvider on pause - minor, same as wave 1 pause item - docs/code-health.md
- 11 could shadow naming - kept
- switch-back to static map untested - f6

# Wave 6 verdicts (wave6-review-report.md)
- 1 should panel doc over 120 columns, 2 should test name - trivial, fixed by hand (HAND-FIX, class gate)
- 3 could cache clear unobservable - accepted, exempt stated in brief
- 4 could ctor doc omits nameOf/colorOf - kept; field docs cover them
- 5 could 11 ctor params - minor, already in docs/code-health.md (wave 5)

# Run review verdicts (REVIEW.md, written by driver 3, not yet fixed)
- must 1 render test takeException passes on overflow - real, fix job f7 (flow4b_render_test.dart only)
- must 2 saveBolts gives 2 Bolts, not 1 - real, f7
- should 3 _ScoreCard/ToyCard 56 px overflow in stop-gate-tv and stop-gate-phone (and the side-by-side reviewer sees shop cards clipped at the bottom of the right column, M6 FAIL) - NEEDS DRIVER LOOK: find whether the overflow is the host shop panel (M3 must-have: all cards visible in landscape) before judging; fix job f8
- should render rig: per-frame look, mid-way pump past first step, warnIfMissed tap so greyed Build + reason is shown (side-by-side M7 FAIL), write overlap lines before expect - f7
- should onDone unused param - minor, code-health
- could rest - code-health; mount test comment "not a floor" still wrong (city_stop_mount_test.dart:34) - trivial by hand

# Run review and wave 8 verdicts (driver 4)
- run must 1 render test passes on overflow - fixed 27ad7282 (f7: the test fails on any exception after writing the PNG and overlap.txt)
- run must 2 saveBolts gives 2 Bolts, no greyed Build - fixed 27ad7282 (f7: poor frames with Bolts under the tile cost, reason asserted)
- run should 3 56 px overflow: owner found by a trace: toy_card.dart:129 under `_ScoreCard` (night_scoreboard_widgets.dart:122), the night scoreboard card behind the 8-seat stop, 8 rows taller than the 392 px body; NOT the shop panel - fixed 600dbcc0 (f8: scrolls at 7 or 8 rows; 4 and 6 rows keep no Scrollable)
- side-by-side M6 shop cards clipped / M7 greyed Build and 640x360 frame - fixed cfc704a5 (f10 compact cards, cells-only strip; hand-committed after the brief's panel size was wrong: 300 x 393 frame px, not 200 x 260) and 27ad7282 (f7 frames); re-render side-by-side PASS
- side-by-side M2 pill dot / pill in the final frame - fixed 27ad7282 (f7 dot color from the look) and 39c11d85 (f9 pill clears)
- wave 8 should 1 test name lists only some rules - trivial, fixed by hand at wrap-up
- wave 8 should 2 blank check before overlap.txt write - minor - docs/code-health.md
- wave 8 should 3 rig pumps the TV look only for shop and reveal - minor - docs/code-health.md
- wave 8 could 4-6, decisions (colorOf by list index, passer hard-coded p1, `-host` file stems, top-level `_lines`, E:/ default dir) - accepted, docs/code-health.md
- run should onDone unused, rest could - docs/code-health.md (already listed for the run review)
- mount test comment "not a floor" - trivial, fixed by hand at wrap-up

# Fix round review of f8, f9, f10 (owner 3A, overnight; fixround/review.md)
- must 1 compact header cut the balance and title - real, party_host UI only - fixed bfe140b9 (f11)
- must 2 f10-report stale (says fit test red) - fixed b9897033 (report rewritten)
- must 3 f10 fit test unproven on old code - fixed b9897033 (ran it on the lib of cfc704a5^: fails; f8 and f9 are reasoned only: the 8-row card overflowed 56 px, the old pill had no clear)
- should 4 fit test lacks a picked card and a short-of-Bolts card; strip compact case untested; _header returns a widget (now a single Wrap, small); LocalShopCompactScope second public type in local_shop_card.dart - logged in REPORT.md, not fixed
- could 5 test-file nits (long doc line, six params, one size at 8 players, new tests in existing files, loose f8-report line) - logged in REPORT.md, not fixed
