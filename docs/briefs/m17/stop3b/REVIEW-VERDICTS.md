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
