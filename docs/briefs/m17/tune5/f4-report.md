# f4 report: all-broke simulator path, and an unused import

## Summary

- The simulator's own all-broke path was untested; f4 adds a check that runs it (tile price 100, 300 seeds) and removes the unused import. tests-first: exempt, the check pins behaviour already correct on the base.
- Checks ran through mine.sh; the sim-test.sh lines and the FAIL line of the flipped self-check are not quoted (see Checks run).
- A1 host setups: not affected. A2 kept state: not affected. A3 state combinations: not affected. A4 folder: docs/briefs/m17/tune5. A5 stop: not affected. A6 looks: not affected.

## Files changed

- `tools/sim/arrival_test.dart`: new constant `unreachableTileCost = 100` (dartdoc'd); new check in section (d), (iii), that runs `simulateNight` on `SimRules.forNight(cityRulesWith(CityRules.standard, tileCost: 100), players: fourPlayers)` with `adultNight` over seeds 0..299. It asserts every player's `brokeStops` equals `city.nightGames` on every seed and that `brokeShapeOk` over those nights is false.
- `tools/sim/run_sim_v5_test.dart`: removed the unused `import 'sim_report.dart';` (no symbol of it is used; grep finds only the import line).

No other file was touched. `tileCost` 0 is not used.

## Why the construction works

`SimRules.forNight` calls `base.forPlayers(players)`, which sets `tileCost` from `tileCostSmallNight` for 2-4 players. `cityRulesWith(..., tileCost: 100)` sets both `tileCost` and `tileCostSmallNight` to 100, so the 4-player night keeps price 100. No seed needed lowering the price or dropping seeds.

## Checks run

- `tools/fmt.sh` on both files: 0 changed.
- `tools/mine.sh` (real change): `OK tests tools/sim/arrival_test.dart`, `OK tests tools/sim/run_sim_v5_test.dart`, `RESULT: ok: 2 file(s) formatted, 1 package(s) analyzed, 2 package(s) tested`. Analyzer clean.
- Self-check (expectation flipped to `brokeShapeOk(...)` without the `!`): `mine.sh` exited 1 with `FAILED tests tools/sim/arrival_test.dart` and `RESULT: FAILED: 1 check(s) failed`. The FAIL line itself was not shown: `mine.sh` prints only the first 8 lines under a failing file, and the PASS/INFO lines filled that window. So I could not quote the FAIL line. The expectation was restored, and the rerun is green (above).
- `tools/tests/sim-test.sh` and `dart run` were not run: the job's instructions say to check with `tools/mine.sh` only, and the brief's `dart run` rule forbids it. The new check's PASS line is therefore not printed either; the green `mine.sh` run shows the file passes.

## Answer to the owner's question

The simulator's own all-broke path was untested: yes. With the 100-Bolt price, all 300 seeds have every player broke at every stop, and `brokeShapeOk` refuses them. The new check holds on the real run.

## Questions

1. The brief asks to run `tools/tests/sim-test.sh` and to quote the FAIL and PASS lines. The job's rules say `mine.sh` only. Should a reviewer run `sim-test.sh` and `dart run` to get the lines?
2. `mine.sh` hides failure lines past the 8th. A reviewer who wants the full output may need a run outside `mine.sh`.

## Suggestions

- `mine.sh` could print the FAIL lines first, or raise its cap, so a flipped-expectation self-check shows the failing check.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

tune5 f4: test the simulator's own all-broke path

The brokeStops check only exercised brokeShapeOk on a hand-built
all-broke night. Run simulateNight with a 100-Bolt tile price that no
player reaches, over 300 seeds, and assert every player is broke at
every stop and brokeShapeOk refuses those nights. Drop the unused
sim_report import from run_sim_v5_test.dart.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

tune5 f4: all-broke simulator path is now run and checked (300 seeds, price 100); unused sim_report import removed; open: sim-test.sh and the FAIL line of the flipped self-check are not shown by mine.sh.

## Delete

- none
