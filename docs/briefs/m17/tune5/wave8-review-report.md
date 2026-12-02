## Summary

Verdict: **small fixes**
Counts: must 3 · should 3 · could 5
1. `tools/sim/v5_stats.dart:249`: the CSV header hard-codes five `tiles_stop` columns, against the brief's "no copied rule numbers".
2. Eight lines of `tools/sim/v5_stats.dart` and three of `tools/sim/v5_stats_test.dart` run past 120 columns.
3. `tools/sim/v5_stats_test.dart:117`: `main()` is about 190 lines, far over the function-length rule, and `V5Tally` is a second public type in `v5_stats.dart`.

## Findings

- **must** tools/sim/v5_stats.dart:249 The header literal fixes the tile columns at five (`tiles_stop1`..`tiles_stop5`), while the row writes one column per game from `CityRules.standard.nightGames` → build the tile-column names from `nightGames`, so the header and the row cannot drift apart.
- **must** tools/sim/v5_stats.dart:1 Lines 1, 2, 13, 49, 80, 90, 107 and 211 are longer than 120 columns → rewrap these doc comments to 120 columns.
- **must** tools/sim/v5_stats_test.dart:1 Lines 1, 2 and 83 are longer than 120 columns → rewrap these comments to 120 columns.
- **should** tools/sim/v5_stats_test.dart:117 `main()` runs from line 117 to 308 (about 190 lines) in one function, against the about-40-line rule → split it into named check functions by group (a)–(g).
- **should** tools/sim/v5_stats.dart:109 `V5Tally` is a third public type in this file, not in the brief's change list, and it is only public so the test can feed it hand-built nights → make it a file of its own (needs `allow:` changed) or keep it private and feed the known nights through `runV5Cell`; the owner decides.
- **should** tools/sim/v5_stats_test.dart:262 The brief's (e) asks that `seats_<strategy>` give the seat counts; the CSV check at lines 263–266 covers only `win_build` and only that it is not '-' → add `field(seat2Row, 'seats_build') == '2'` and `'seats_save' == '2'`, `'seats_mixed' == '0'`.
- **should** tools/sim/v5_stats.dart:199 `_boltsDecide` does not check "tiles at the top": it counts any other player with the champion's Plaza state and the champion's tiles, and it never reads Bolts (the Bolts pick comes from rankFinal) → keep as is if the owner accepts the reading; otherwise add the top-tiles condition and a test for a tie below the top.
- **could** tools/sim/v5_stats_test.dart:104 `knownNight` derives `leaderReachedPlaza` from the arrivals itself, so the championPlaza check at lines 189–190 tests only that the library passes the field through → assert the fixture's expected field against night_sim.dart:231 definition, or accept as is.
- **could** tools/sim/v5_stats_test.dart:264 The CSV win check tests `!= '-'`, which passes for any text (e.g. `NaN`) → compare to the computed `winShare` value for seat2 (formatted with `csvDecimalPlaces`).
- **could** tools/sim/v5_stats.dart:117 `var nights` is public and mutable on `V5Tally` → make the field private and expose a getter.
- **could** tools/sim/v5_stats_test.dart:74 `check` and `main` have no dartdoc → add one line each (or record the test-file exemption).
- **could** docs/briefs/m17/tune5/t3a-report.md:40 The red-run output is paraphrased ("Error: Method not found ... and similar"), not quoted as the brief asks → paste the runner's own red lines (run.log:311 records "tests-first ok" only).

## Decisions to confirm

- `V5Tally` is public (v5_stats.dart:109) and outside the brief's change list; it is needed only by the test (see Findings).
- `boltsDecide` reading (v5_stats.dart:199–209): one V0 champion, plus at least one other player with the same Plaza state and the same tiles; Bolts are not read directly. Night D of the known set counts with no Plaza arrival at all.
- `tilesPerStop` sums all players per game (the brief says "tiles on the map per stop", which fits the sum; a per-player mean would differ by a factor of the player count).
- CSV names are snake_case (`champion_plaza_rate`, `bolts_decide_rate`) rather than the brief's shorthand; the report flags this.
- `sharedCrowns` and `v3Differs` are shares of nights, not counts (report questions 3 and 1).

## Could not check

- Test output: I did not run `tools/tests/sim-test.sh` or `tools/mine.sh` (the job says to install nothing and run no checks); the PASS claims in t3a-report.md are taken from run.log only.
- `CityRules.standard.nightGames` value (5 by the test's comment) and the `strategiesFor('seat3', 3)` seat-to-strategy order (p0 build, p1 save, p2 mixed, implied by the known-night expected values): not read in rules.dart or strategies.dart.
- `night_sim.dart` `rankFinal` tie order beyond the comment at night_sim.dart:517: not read in full.
