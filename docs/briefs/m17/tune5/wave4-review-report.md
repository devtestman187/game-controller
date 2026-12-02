## Summary

Verdict: needs Claude.
Counts: must 2, should 4, could 3.
1. night_sim.dart is 430 lines, over the 400 hard limit (354 before the job); the job did not split it.
2. Brief items 3(f) and step 4 (app-stop Roadworks per place) are not done; with StopModel.app and a team round, Roadworks still goes only to the last player in score order.
3. `lastPlaces` is written but read nowhere in tools/, so it is kept state with no consumer.

## Findings

- **must** tools/sim/night_sim.dart:430 File is 430 lines, over the 400 hard limit (the report's own count; it was 354 before this job) → split the team-round pay (`teamSeedOffset`, `minTeamPlayers`, `_drawsTeamRound`, `_payTeamRound`, `_sideSum`) into its own file, which needs `allow:` extended, or Claude accepts the breach in writing.
- **must** tools/sim/night_sim.dart:350 Brief items 3(f) and step 4 are not done: the `StopModel.app` branch passes no places to `stopApp`, so with a team round only `order.last` can get Roadworks → extend `allow:` to tools/sim/stop_app.dart, wire `roadworksOffered` per `lastPlaces`, and add test (f) (or Claude defers it in writing).
- **should** tools/sim/night_sim.dart:225 `lastPlaces` is written at lines 261 and 307 and read nowhere in tools/ (grep `lastPlaces`), and the field is not `final` like the other list fields → wire it in with the item above, or remove it until something reads it, and make it `final` if it stays.
- **should** tools/sim/team_round_test.dart:108 Check (b) is 2 games and checks bolts after the night, not "before the first stop" with a 1-game stop as brief 3(b) asks; the report's Deviations section says so → Claude decides: accept with the note, or ask for a 1-game night plus an explicit stop-by-stop check.
- **should** tools/sim/team_round_test.dart:85 Check (a) compares `SimRules(city: city)` with its default `teamRoundChance` against an explicit `0`; both run the new code, so it only proves the default is 0 and cannot catch a change to the solo path → keep it, and say in the test name or report that solo-path regression rests on the 7 existing sim test files.
- **should** docs/briefs/m17/tune5/t1b-report.md:59 The only red evidence is a compile failure (`teamRoundChance`, `teamRounds` missing), so no behaviour check (b)–(g) is shown to fail on the old logic → ask the worker for a red run with `_payTeamRound` stubbed to pay nothing, quoting the failing lines.
- **could** tools/sim/team_round_test.dart:17 Public top-level `check` has no dartdoc (guideline: every public member has one) → add a one-line dartdoc: prints PASS or FAIL and sets `exitCode`.
- **could** tools/sim/night_sim.dart:32 Public `NightConfig` dartdoc links to the private `[_Night.playGame]` → point the link at a public name or drop the link.
- **could** tools/sim/night_sim.dart:364 The v3 stop still takes `order.last` (lowest score) on a team round, where the app picks the last place by place (the losing side) → no change needed at the default p = 0; see Decisions.

## Decisions to confirm

- Team-round model (even/odd seats, higher sum wins, equal sums draw, only at 4+ players, per-game chance `teamRoundChance` with default 0): the app does not say how often team rounds come, so this is the sim's assumption; the owner should confirm the model before any non-zero default.
- The v3 stop on a team round uses the lowest score, not the app's place rule (night_sim.dart:364); harmless at p = 0, but a night with p > 0 and v3 stops is not the app's rule. Confirm it is accepted for now.
- Check (b) deviates from the brief (2 games, post-night bolts); the worker explains why (no public hook between stops, and with `games: 1` the only game is the last one).
- `lastPlaces` values for team rounds (winners 1, losers 2, draw 1 for all) follow the app's applyRound as quoted in the brief; confirmed by reading city_night.dart:187-196 in the brief quote only, not the file itself.

## Could not check

- Nothing was run: this review is read-only. The test results and the "7 existing sim files PASS" claim come from the worker's report, not from a runner log; docs/briefs/m17/tune5/run-findings.md has no entry about t1b.
- not read: docs/coding-guidelines.md and docs/review-rules.md in full; the checks used the rule extract in the standing prompt.
- not read: tools/sim/stop_app.dart (outside this job's diff), so the claim that `stopApp` takes no places rests on the report.
- not read: docs/briefs/m17/board3c/sim-model-v2.md (cited in the night_sim.dart header); whether it needs a team-round note is unknown.
- not read: packages/party_host/lib/src/city/city_night.dart; the applyRound quote is taken from the brief.
