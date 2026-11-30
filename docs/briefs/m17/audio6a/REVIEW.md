# audio6a review (worker review of fb551fbc, verified by the driver)

1. must: city_stop_panel.dart first-state post-frame callback used a stale state and could fire the reveal stingers twice - fixed ca47f308 (reads the current state; `_heardReveal` guards the reveal events).
2. must: SoLoud backend load returned false when the engine was not up yet and was never retried, so the music stayed silent - fixed ca47f308 (`_retryLoad` on each music request; test added).
3. minor: a play() failing for the 2nd or 3rd stem left the first paused - fixed ca47f308 (backend stops the handles it made).
4. minor: setVolume under a running fade was ignored - fixed ca47f308 (level change is a 20 ms fade).
5. minor: lead started low then swelled when a player was already near the Plaza - fixed ca47f308 (near flag set before the start).
6. minor: sources are never disposed on provider dispose (small leak, hot restart only) - code-health.
7. minor: StopRevealMap ignores a new onStep in didUpdateWidget - invalid today (it reads widget.onStep at call time); no change.
8. minor: a failing startSynced is retried on each state change and abandons paused voices (5 per stop at most) - code-health; mostly cured by 3.

Open must findings: none.

## Fix round: independent review of ca47f308 (Sonnet worker, fixround/review.md)
Both musts above confirmed fixed (fixed ca47f308, reviewed independently). Open musts: 0.
- should: no CityStopPanel widget test for the first-state and near-Plaza-order fixes - logged, not fixed.
- minor x4 (class doc split by `_setFade`, play-failure cleanup gap, unbounded load retry, first-build audio capture) - see fixround/review.md.
