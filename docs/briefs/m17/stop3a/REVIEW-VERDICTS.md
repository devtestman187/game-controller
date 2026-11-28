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
