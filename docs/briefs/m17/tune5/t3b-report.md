# tune5 t3b report: run_sim_v5, the grid, the CSV, the tables, the default night count

## Summary

- New `tools/sim/run_sim_v5.dart`: the study's command line. It builds the 540-cell grid (V0, V1, V2, B at 2-8 players; V4 and V5 at 5-8; adult, mixed, kids; the five seat mixes), writes the CSV and the markdown tables, and refuses to write when a rule file changes during the run.
- New `tools/sim/run_sim_v5_test.dart`: plain-Dart checks (a)-(f) of the brief, run by `tools/tests/sim-test.sh`.
- Default nights: `defaultNights = 5000`. The timing gives a formula result of 250000, so the 5000 cap binds (see Questions).
- Nothing under `packages/` changed. The runner only reads `CityRules`. The full table was not run (the driver's helper does that).
- `tools/mine.sh`: OK. `dart analyze` on both files: clean after one fix (an unused import).

## Decisions

- Variant row order is V0, V1, V2, B, V4, V5, the order the brief lists them in. The enum order (V0, V1, V2, V4, V5, B) is not used.
- `runSimV5(V5Run run, {digest})` takes a value object and an injectable digest function, which keeps it at two parameters (the 5-parameter rule). `V5Run` holds nights, seed, team chance and the two paths.
- `rulesDigest` is imported from `run_sim_v3.dart` with `show rulesDigest`, not copied. The digest default is that function.
- `parseV5Args` returns null for a bad command line; `main` prints `v5Usage` and sets exit code 2. Tests call `parseV5Args` directly, so no `dart run` is needed.
- Table rows put the row id of the V0 cell first. The headline tables that compare two variants add the compared cell's row id as the second column (and the V4 and V5 ids for the 5-8 section). Header and divider lines are not rows.
- Section headings: `## V0 vs B`, `## V0 vs V3`, `## 5-8 players: V0, V4, V5`, then `## Every cell: <variant>` per variant.
- The header block states the seed, the nights, the team chance (0.2, named as an assumption), and the assumptions from the brief.
- Timing check (f) uses `Stopwatch`, as the brief asks. It asserts no time; the test otherwise follows the no-real-time rule of the coding guidelines, and this exception is the brief's.

## Files changed

- `tools/sim/run_sim_v5.dart` (new): options `--nights --seed --team-chance --out --tables`; `defaultNights = 5000`, `defaultSeed = 17`, `defaultTeamChance = 0.2`, the default paths; `v5RuleFiles` (rules.dart, sim_rules.dart, variants.dart, strategies.dart); `V5Run`, `parseV5Args`, `v5Cells`, `runSimV5`, `v5Tables`.
- `tools/sim/run_sim_v5_test.dart` (new): checks (a)-(f) and the GRID5 line.
- `docs/briefs/m17/tune5/t3b-report.md` (new): this report.

## Tests

### Red run (before the runner existed)

`bash tools/tests/sim-test.sh` with only the test file present. The test file did not compile:

```
tools/sim/run_sim_v5_test.dart:7:8: Error: Error when reading 'tools/sim/run_sim_v5.dart': The system cannot find the file specified
tools/sim/run_sim_v5_test.dart:123:16: Error: Type 'V5Run' not found.
tools/sim/run_sim_v5_test.dart:61:19: Error: Undefined name 'defaultTeamChance'.
...
```

The `FAIL tools/sim/run_sim_v5_test.dart` line came after the compile errors and was cut off in the tool output. The compile errors are the failure.

### Green run (after the runner)

All checks of `run_sim_v5_test.dart` printed PASS in `sim-test.sh`, and the file itself reported `PASS tools/sim/run_sim_v5_test.dart`. The lines:

```
PASS v5Cells gives 540 cells
PASS v5Cells gives no duplicate row ids
PASS v5Cells starts at V0-p2-adult-allBuild
PASS v5Cells ends at V5-p8-kids-seat3
PASS the V1, V2 and B blocks follow V0 and each has 105 cells
PASS the V4 block starts at 5 players, after the four 105-cell blocks
PASS the V5 block starts at 5 players after the V4 block of 60 cells
PASS the players of each cell are 2-8, and 5-8 for V4 and V5
PASS the populations are adult, mixed and kids, and the mixes are strategyMixNames
PASS every cell has the team chance, nights and seed it was given
PASS runSimV5 returns one stats row per cell
PASS the CSV has the header and 540 rows
PASS the CSV header is v5CsvHeader
PASS the tables file is written
PASS a second run with the same seed writes a byte-identical CSV
PASS no options give the defaults
PASS defaultTeamChance is 0.2, one game in five
PASS --team-chance sets the chance
PASS an unknown option is refused
PASS an odd argument count is refused
PASS a team chance above 1 is refused
PASS a nights count below 1 is refused
PASS the usage line names the command and its options
PASS the headline tables come first, then one section per variant
PASS every table row begins with a CSV row id
PASS the tables have 105 + 105 + 60 headline rows and 540 cell rows
PASS the tables use no words of judgment and no bold
PASS a rule file that changes during the run gives null
PASS nothing is written when a rule file changed
PASS the guard digests the rule files of v5RuleFiles
PASS the real digest reads the rule files it names
GRID5 ms=24
PASS the timed grid plays every cell
PASS defaultNights is 100-5000 nights in steps of 100
PASS tools/sim/run_sim_v5_test.dart
```

The other sim tests also passed in the same run (`PASS tools/sim/*_test.dart` for each file).

### Computed values used in the expectations

- Grid: 4 blocks of 7 players × 15 = 105 cells each (V0, V1, V2, B), then V4 and V5 at 4 players × 15 = 60 cells each. Total 4 × 105 + 2 × 60 = 540.
- Headline rows: V0 vs B 105, V0 vs V3 105, 5-8 players 60. Cell rows 540. Data rows in the tables file: 105 + 105 + 60 + 540 = 810.
- CSV: header + 540 rows = 541 lines.
- Timing: `GRID5 ms=24` (540 cells at 5 nights, default seed 17, team chance 0.2).

### Default night count

- Formula: N = floor(5 × 1200000 / ms / 100) × 100 = floor(5 × 1200000 / 24 / 100) × 100 = 250000.
- Clamped to the 5000 maximum: `defaultNights = 5000`.
- Estimate for the full run at seed 17 and 5000 nights: 24 ms × 5000 / 5 = 24000 ms, about 24 s, if the 24 ms holds. The driver measures the real run. The one timing sample includes JIT warm-up and may understate the time per night.

### Usage string

```
usage: dart run tools/sim/run_sim_v5.dart [--nights N] [--seed S] [--team-chance P] [--out <csv>] [--tables <md>]
```

### Self-check (review-rules part A, 1-6)

1. Host setups: not applicable (sim tool). Covered by the grid check (a), which lists all populations.
2. State that starts and ends: the CSV and tables are written only after all cells run, and the guard writes nothing on a change; the guard check (e).
3. Combination with other states: not applicable to the sim.
4. Folder and allow list: only the three allowed paths were written; no `packages/` change.
5. Stops: none needed.
6. Looks: not applicable (no UI).

## Hand-over

- Run the full table with the driver's helper at seed 17. The default is 5000 nights, so the run should take far less than the 20 minutes the brief aimed for, unless the real time per night is much higher than the single timing sample.
- `tools/check.sh` was not run by me, as the brief asks; the script runs it after the job.

## Questions

1. The 5000 cap binds: the timing gives about 24 s for the full run at 5000 nights, not the 20 minutes the brief aimed for. Should the cap be raised (for example to 250000 nights) so the default matches the 20-minute target, or should the 5000 default stand?
2. Variant order: is V0, V1, V2, B, V4, V5 (brief's listing) the order to keep in the CSV and tables, or the enum order?
3. Timing check (f) uses `Stopwatch` with no assertion on time, as the brief asks. Should it stay in the sim-test run at all, since the GRID5 value varies by machine?
4. The timing is one sample with JIT warm-up. A second sample, or a warm-up cell, would show whether 24 ms is stable.

## Suggestions

- Keep the 5-8 section's row id columns; they make the table lines checkable against the CSV, as the test does.
- When the full table is run, compare its V0 vs V3 section with the t1b note on the tie wording, to confirm the `v3_differs_rate` column reads as the brief intends.

## Commit message — a draft

```
tune5 t3b: run_sim_v5 grid, CSV, tables and default nights

Adds the tune5 study's command line (tools/sim/run_sim_v5.dart): the
540-cell grid (V0, V1, V2, B at 2-8 players; V4 and V5 at 5-8), one CSV
row per cell and markdown tables for the headlines and each variant.
It refuses to write when a rule file changes during the run.
Default nights is 5000 (the cap binds: GRID5 at 5 nights is 24 ms).
Tests in run_sim_v5_test.dart: grid order, CSV, tables, options, guard,
timing line. Nothing under packages/ changes.
```

## Status row

tune5 t3b: done — `run_sim_v5` grid, CSV, tables, option parsing, digest guard and tests; default 5000 nights (cap binds, timing 24 ms at 5 nights). Open: the full table run (driver helper), and whether the cap should be raised for the 20-minute target.

## Delete

- none
