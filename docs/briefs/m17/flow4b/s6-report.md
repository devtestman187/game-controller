# flow4b s6 report

## Files
- `city_stop_view.dart`: new optional `before`, `revealSteps`, `nameOf`, `colorOf`; while `reveal`, `before`, steps, `nameOf` and `colorOf` are all set the `stopMap` slot holds `StopRevealMap`, else the static `CityMapView`.
- `city_stop_panel.dart`: passes `stop.before`, steps (computed once per `stop.reveal`, cached by identity), `nameOf` and the `_pickerColor` expression.
- `stop_view_thumby_test.dart`: two tests (both looks): reveal plays tile by tile with the overtake callout; no `before` shows the old map.

## Computed test values
Before board p0=1, p1=1 tiles; reveal p0 1 build, p1 1 build; after 2/2. Step 0 (p0) passes p1 (rival lead 1 >= 1, < 2); step 1 (p1) passes no one (p0 lead 2 is not < 2). Drawn tiles: [1,1] at start, [2,1] after revealStartMs, [2,2] after revealStepMs + revealOvertakeExtraMs.

## Notes / questions
1. The view also takes `nameOf`/`colorOf` (needed by `StopRevealMap`); the brief named only before and steps.
2. New tests are in `stop_view_thumby_test.dart`, not a new file: only existing files were allowed, and `stop_view_test.dart` (481 lines) would pass 500.
3. Tests could not be run against the old code (new parameters do not compile there). tests-first not shown.

## Commit message
Show the tile-by-tile reveal on the TV stop map

CityStopView plays StopRevealMap in the stopMap slot when it has a reveal,
the before board, the steps and the name/color lookups; else the static map.
The panel computes the steps once per reveal. Seats and banner unchanged.

## Status row
flow4b s6: TV stop view plays the tile-by-tile reveal with overtake callouts; open: panel-level mount test with a real reveal.

## Delete
- none
