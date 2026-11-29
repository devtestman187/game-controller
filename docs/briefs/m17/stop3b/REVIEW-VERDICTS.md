# stop3b review verdicts
Wave 1 (t1a, w2g1, w2h), wave1-review-report.md:
- must: leave test puzzle_night_pause_test.dart:125 proves nothing (verified at the file) - must - fix job f1 (fixed by f1)
- should: resume test lessThan only (:107) - must-lite - f1
- should: doc line over 120 cols (puzzle_night_pause.dart:5) - trivial - f1
- should: puzzle_screen.dart reflowed comments (file was at the 380-line gate) - minor - docs/code-health.md
- should: t1a tests-first not run by the runner for existing files - minor - docs/code-health.md (t1a tests were read in the diff)
- could (5): real-time delays in choice_round_local_test, test name, report self-check wording - minor - docs/code-health.md
- Decision: one-board cooperative puzzle (format team) is a solo round (all share points, tie, all earn 5) per owner's format.split rule - flagged in REPORT for the owner
- Decision: local players get no ChoicesEndMessage - accepted (never sent to a server)
Wave 2 (t1b, w2g2, rw0), wave2-review-report.md:
- must: night_adapter_test.dart:66-70 passes on old code - must - fix job f2 (fixed by f2)
- should: local_shop_panel_test.dart:28 tolerance 0.05 dp - must-lite - f2
- should: picked mark checked via own flag (:135) - must-lite - f2
- should: disabled grey never asserted (:109) - must-lite - f2
- could: rules_test name - trivial - f2
- could: city_night.dart:152 doc, stop_controller listsChoices doc tense, _pump 7 params, noRound unused params - minor - docs/code-health.md
- could: city_night.dart is 378 lines (limit 400) - minor - docs/code-health.md (split before next City Rush change)
- Decision confirmed: solo drawn round ranks by points and pays solo Bolts (owner Q1); dropped city-level "no draw" test covered by provider test; lock button tappable with nothing picked left for w2g3 wiring; panel body height 420 to be confirmed by w2g3 mount test.
- HOLD (main, Nov 28): co-op payout for format team stays isTeam: format.split (match.dart:324); open owner question in REPORT.
- Owner Q3 A (via main, Nov 28): co-op puzzle (format team) pays like a team win/loss (3 solved, 1 time-up, doubled last game) - job f3 (wave 4). HOLD lifted.
