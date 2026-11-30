# Wave 1 verdicts (wave1-review-report.md)
- stop_reveal_steps.dart:88 tie at 0 counts as a pass (first tile of most seats passes a rival at 0) - must (party feel: callout floods) - fixed by f1 (SPEC S1 now: rival lead must be above 0)
- local_shop_panel.dart:70 reason wrong when no tiles left and Bolts short - must - fixed by f1
- local_shop_panel_test.dart:13 frames lack 640x360 - minor - done in f1
- city_stop_provider.dart:183 hold ignores the night pause - minor (the old 3 s hold was the same plain schedule timer; longer now) - docs/code-health.md
- city_stop_provider.dart:133 before taken at start of run() - invalid (nothing changes before commitStop; the picks are applied there)
- stop_reveal_steps.dart:70 over 20 s cut instead of sped up - minor (max 24 tiles at 600 ms stays under) - docs/code-health.md
- s3-report no Summary / tests not run on old code, revealHoldFor unit name, systest recomputes hold, Up-to-here pill check, escape one-route, 3 s floor test - minor/could - docs/code-health.md
- Escape with the stop panel up still opens the leave dialog - invalid (unchanged, only the beat is in scope)
