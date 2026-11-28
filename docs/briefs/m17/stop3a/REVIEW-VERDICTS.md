# Wave 1 verdicts (driver read the three lib diffs by hand; the runner's review phase wrote no report)
- k1 useKids keeps cityRush - ok, no finding.
- pz gate guard: Board.placeGate refuses the last tile, gateTargets uses roadLength - 1, restore drops a Plaza gate alone - ok; no other rules.dart change.
- w2b stop_cards: cards, ids, maxCount 1 for a greyed Build - ok.
- k1 report lacks a Summary block in its first 40 lines - minor, no action.
- No must findings.
## Wave 1 worker review (wave1-review-report.md, 0 must, 4 should, 5 could)
- gateTargets/gateOffered have no caller in lib - minor, wired in gate3a (code-health).
- Plaza index written three ways - minor (code-health).
- k1 report lacks self-check/Summary; pz ran raw flutter test - minor, process only.
- restored! in city_night_restore_test - trivial, test-only, code-health.
- five could items (stop_cards tests, StopReveal own file) - minor, code-health.
## Wave 2 (wave2-review-report.md: 0 must, 6 should, 7 could)
- party_night.dart:96 Quick night applies a round to a stale City save - must (real, small) - fix job w2f
- city_night_provider.dart:40 team-winner filter untested - must (test) - w2f
- city_snapshot.dart:12 `tokenOf(id)!` - must (guideline) - w2f
- stop_view_test.dart:120 12 dp floor not exercised - must (test) - w2h
- stop_view_test.dart:148 scroll test name/assert mismatch - must (test) - w2h
- city_night_provider.dart:38 team round inferred from no `place` stat - OWNER/MAIN QUESTION: real puzzle (match.dart:317) sends no `place` stat at all; a solo-format puzzle round would pay as a team loss. Kept as built; reported, not changed.
- could items (doc wording, tileBuildCost reuse, unawaited saves, report count, tryFromJson doc, missing guard/dropIfUnplayed tests, start order) - minor, code-health.
## Wave 3 / run review (wave3-review-report.md, REVIEW.md)
- stop_controller.dart:181 _changes never closed - must - w2g
- stop_controller.dart:28 six constructor params - must - w2g
- stop_controller_test.dart:193 real timers - must - w2g
- night_flow_controller.dart:339 hook error not logged - must - w2j
- stop_controller.dart:83 secondsLeft lazy pause - should - w2g (and w2m registers an adapter so the night pause calls StopController.pause)
- night_captions.dart:20 caption - should - w2j
- stopDuration test, all-seats-absent test - should - w2g
- night_stop_pause_test time-left assert, report self-check/Summary, count in w2a report - minor (code-health / reports)
- night_flow_test name - w2j; graceMs unused - w2g; file size 374 lines - w2j moves code if needed
- stopHook public field: accepted as briefed (decision confirmed by driver)
## Wave 4 (wave4-review-report.md: 2 must, 2 should, 6 could)
- city_night_provider_test.dart:182 team round of a late joiner passes on old code - invalid as a must: accepted by name as a regression guard (the brief pinned behaviour already correct; the filter had no test before w2f). closed
- city_night_provider_test.dart:205 snapshot token test passes on old code - invalid as a must: accepted as a regression guard for the bang removal. closed
- stop_controller.dart:80 secondsLeft only frozen by pause() - should - handled by w2m (the night's pause calls StopController.pause through an adapter; nothing pauses the round directly); robustness note in code-health
- grace/close/all-absent tests are compile-only fail-first - minor, behaviour pinned as new coverage (code-health)
- testWidgets fake clock instead of fake_async (not a dependency), `?night.tokenOf` lint form, StopRounds in the controller file - accepted.
- cancel() before start(), test name/precision, bare constants, delayed(zero), w2g report Summary - minor (code-health)
## Wave 5 / end of run (wave5-review-report.md, REVIEW.md: 5 must, 6 should, 3 could)
- night_scoreboard_screen.dart:181 footer and press path open a game over a stop - must - f1
- city_stop_provider.dart:110 ending the night during a stop does not end the stop - must - f1
- city_stop_provider.dart:92 unused lastRound - must - f1
- night_flow_provider.dart:38 and city_stop_provider.dart:89 lines over 120 - must - f1
- (fifth must is the same long-line pair) - f1
- should: default rounds provider untested, dispose untested, ScoreRow comes back, screen test uses own controller, class doc, w2m self-check - f1 (tests) / report note
- could: late final, _settle delayed(zero), reveal fields not cleared - f1 takes the late and reveal fields; _settle minor (code-health)
- Decision: stop hook set only while a City night runs - accepted (Quick night unaffected).
- Decision: OldPhoneChoices starts in onRound before round.start (StopController calls onRound first) - accepted as built; unverified on a real old phone: reported to main.
- Decision: footer during a stop - hidden (f1).
## Wave 6 (f1 review: 3 must, 5 should, 2 could)
- f1-report self-check/Summary missing - must (process) - closed: report note only; tests-first is proved by run.log, not reports
- f1 tests "not seen failing first" - closed: run.log 17:27 tests-first phase ran (f1 changed behaviour: footer and night end)
- test "not a server host gives no rounds" passes on old code - closed, accepted as a pin of existing behaviour
- ref.listen line over 120 columns, shadowed `night` - trivial, fixed by hand (commit after ea21d254)
- reveal-hold night-end test, save-count assertion, `bool _` hook parameter (needs night_flow_controller.dart), all-looks footer test, review.sh note - minor, code-health
