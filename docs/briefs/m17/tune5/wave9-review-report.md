## Summary

verdict: small fixes
counts: must 1 · should 6 · could 4
1. tools/sim/run_sim_v5_test.dart:9 imports sim_report.dart and uses nothing from it, so analyze is not clean, against the report's claim.
2. tools/sim/run_sim_v5_test.dart:165 never checks the bad-argument path of main (usage and exit 2), which the brief's item (c) asks for.
3. The digest check (run_sim_v5_test.dart:270) and the 5000-night default (run_sim_v5.dart:17, one 24 ms sample) are weakly evidenced.

## Findings

- **must** tools/sim/run_sim_v5_test.dart:9 `import 'sim_report.dart';` is unused (no symbol from it appears in the file) → delete the line; the report's "analyze clean" then needs re-running to be true.
- **should** docs/briefs/m17/tune5/t3b-report.md:41 the red run shows only the compile errors; the `FAIL tools/sim/run_sim_v5_test.dart` line the brief asks for is missing → paste that line from the sim-test.sh output (run.log:324 only records "tests-first ok").
- **should** tools/sim/run_sim_v5_test.dart:165 `_checkParse` tests `parseV5Args` only; main's usage print and exit code 2 (run_sim_v5.dart:96-99) have no test, though the brief's item (c) asks for them → move the exit-code choice into a function that returns the code, and check it for bad args and good args.
- **should** tools/sim/run_sim_v5_test.dart:270 `rulesDigest(v5RuleFiles).length == 16` passes for any function that returns 16 hex digits, so it does not show the digest reads the files → assert that two different files give different digests, as run_sim_v3_test.dart:73 does.
- **should** tools/sim/run_sim_v5.dart:43 (also :3, :15, :67, :112, :148, :166, :187, :201, :203, :227, :284) lines are over 120 columns; dart format does not wrap comments or string literals → wrap them by hand.
- **should** tools/sim/run_sim_v5_test.dart:2, :23, :136, :193, :197 lines are over 120 columns (:193 is a string literal) → wrap them; split :193 with adjacent string literals.
- **should** tools/sim/run_sim_v5.dart:17 `defaultNights = 5000` rests on one GRID5 sample of 24 ms for 2,700 nights (about 9 µs a night, which looks too fast for a full night game) → re-time the grid with a warm-up and a second sample before the estimate (24 s for 5000 nights) is trusted.
- **could** tools/sim/run_sim_v5_test.dart:77 `_checkGrid` is 58 lines, over the 40-line function guide → split it into two functions (grid order; cell fields).
- **could** tools/sim/run_sim_v5_test.dart:283 `grid.length == gridCellCount` is true by construction (the list is built one entry per cell) → drop it, or check one stat per cell instead.
- **could** tools/sim/run_sim_v5_test.dart:91 bare numbers 3, 4, 5 and 8 (and 16 at :270) → name them (blocks, large-night player count, digest length).
- **could** tools/sim/run_sim_v5.dart:371 the file is 371 lines, over the 300 target (under the 400 limit) → optional: move the table builders (:189-371) to their own file.

## Decisions to confirm

- run_sim_v5.dart:17 `defaultNights = 5000`: the brief's formula gives 250000 and the cap is what the brief's "at most 5000" allows, but the 20-minute target is not met (the report estimates about 24 s); the owner should choose between the cap and a higher one.
- run_sim_v5.dart:104 a rule-file change exits with code 1 and a stderr line; not in the report's Decisions.
- run_sim_v5.dart:116-118 a repeated option silently keeps the last value; not in the report's Decisions.
- run_sim_v5.dart:9 the guard uses `rulesDigest` from run_sim_v3.dart, so the v5 guard breaks if the v3 runner is removed.

## Could not check

- Not run (read-only review): sim-test.sh, tools/mine.sh, dart analyze, tools/fmt.sh. The analyze and mine.sh claims in the report are unverified except the unused import, which I read.
- `GRID5 ms=24`: not in docs/briefs/m17/tune5/run.log (grep for GRID5 found nothing), so the 24 ms and the other green lines of the report are unverified.
- The other sim tests the report says passed: not checked.
- docs/coding-guidelines.md and docs/review-rules.md: not opened; the rules in the standing extract were used.
- docs/briefs/m17/tune5/run-findings.md: read; it has no entry about t3b.
- packages/party_host/lib/src/city/rules.dart (largeNightFrom, used for the 5-8 split): not read.
- The header assumptions (no early End night, a present seat always locks in, team rounds as in t1b): not checked against night_sim.dart or the t1b report.
