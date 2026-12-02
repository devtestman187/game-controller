# Review of wave3 (t1a): sim stop model "app"

## Summary

Verdict: needs Claude (one must: the 9-parameter `stopApp` signature breaks the 5-parameter rule and the brief asked for it).
Counts: 1 must, 7 should, 4 could.
Top three:
1. tools/sim/stop_app.dart:12 `stopApp` takes 9 named parameters (rule: at most 5, then a value object).
2. tools/sim/stop_app_test.dart:198 no test covers a gated last place offered Roadworks (`gateBlocksRoadworks`); the self-check cites test (e) for it, but (e) has no Roadworks.
3. tools/sim/stop_app_test.dart:114 `main()` is 150 lines (guideline about 40); split it into named checks.

## Findings

- **must** tools/sim/stop_app.dart:12 `stopApp` has 9 named parameters (bolts, tiles, gated, ids, roadworksUsers and more) → group the per-night lists and ids into a value object (for example a `StopLedger`), or record the brief's signature as an accepted exception with the owner.
- **should** tools/sim/stop_app_test.dart:198 the gated next tile is tested only without Roadworks; the `gated[player] && rules.gateBlocksRoadworks` term in stop_app.dart:37 has no test that fails without it → add a test: gated last place, `roadworker` profile, `gateBlocksRoadworks` on, expect no crew and no tile laid.
- **should** tools/sim/stop_app_test.dart:114 `main()` runs from line 114 to 263 (150 lines) → split into named functions, one per group of checks (save, build, Roadworks, kids, gate, poor, equivalence).
- **should** tools/sim/stop_app.dart:12 `stopApp` body runs 54 lines (lines 12–65), over the about-40 rule → move the Roadworks-offer computation (lines 29–40) into a named helper.
- **should** tools/sim/stop_app.dart:67 doc line is over 120 columns → wrap the sentence after "otherwise".
- **should** tools/sim/stop_app_test.dart:1 header comment is over 120 columns → wrap after "A plain Dart script:".
- **should** tools/sim/night_sim.dart:270 the doc on `_Night.stop` still says "Only the last place chooses"; with StopModel.app it does not → add one line: "With StopModel.app the stop is `stopApp` (stop_app.dart); this text describes v3."
- **should** tools/sim/stop_app_test.dart:117 the brief's check (a) asks to compare with StopModel.v3, where only the last place saves; the test checks only the app result → add the v3 run beside it and assert that only the last place gained saveBonus under v3.
- **could** tools/sim/stop_app_test.dart:16 `check` has no dartdoc → add one line (it prints PASS or FAIL and sets exitCode).
- **could** docs/briefs/m17/tune5/t1a-report.md:45 says "only the seven allowed paths changed"; five files changed → correct the count.
- **could** docs/briefs/m17/tune5/t1a-report.md:41-42 says a player with no tile left saves, citing (f); (f) tests an unaffordable tile, and no test covers zero tiles left → add a case or drop the claim.
- **could** tools/sim/stop_app_test.dart:251 check (g) compares the default with an explicit v3 run, so it cannot catch a change to the v3 path itself → pin a few seeds to NightResult values from the code before this change (the brief's wording allows the comparison, so this is optional).

## Decisions to confirm

- The 9-parameter `stopApp` signature (must above): the brief prescribed it; the guideline says otherwise. Owner or Claude to choose.
- Dispatch in `_Night.stop` is 12 lines, not the 3 the brief asked for (the nine named arguments). Accepted if the signature stays.
- Roadworks needs `bolts >= variant.cost` and the gate price follows `gateOpeningCostsBolts` (t1a-report Q2, Q3). Both are defaults-consistent; the app's Roadworks is free, so the price rule is a model choice.
- `nextTileGated` uses `gateBlocksRoadworks` (t1a-report Q4). The brief wrote `gated[p]` alone; the two agree only under the defaults.
- Ties for last are not modelled (t1a-report Q7). The owner asked for the app's REAL stop, and the app gives Roadworks to every tied last place; this stays a gap until decided.
- `check()` prints PASS and FAIL, as in night_sim_test.dart. Kept as the file's pattern; the standing rule against print in tests is for debug output, so no change is asked.

## Could not check

- docs/coding-guidelines.md and docs/review-rules.md: judged from the worker extract; the full files were not opened.
- Test runs: not run (read-only review). The worker's green `tools/mine.sh` is not verified here; the runner's churn revert is the evidence.
- Tests-first ordering (brief item 2): one commit, so the order cannot be seen from the diff.
- That `tilesToBuy` caps at buildCap, and that `roadworksOffered` excludes kids: packages/party_host/lib/src/city/rules.dart was not opened; tests (b) and (d) rely on both.
- Docs: the job touched no document other than its own report; sim docs that mention the stop were not searched.

## Commit message — a draft

review: wave3 (t1a) sim stop model "app"

Review of the t1a job against its brief and the guidelines: findings only, no code changed. Records one must (the
9-parameter stopApp signature), the missing gate-and-Roadworks test, long lines and an oversized test main, and a stale
comment on _Night.stop. Decisions for the owner: signature, ties for last, and the dispatch length.

## Status row

tune5 wave3 (t1a) review: done, verdict needs Claude (1 must, 7 should, 4 could). Open: the 9-parameter stopApp, the
gate-and-Roadworks test, the oversized test main, and the owner's call on ties for last.

## Delete

- none
