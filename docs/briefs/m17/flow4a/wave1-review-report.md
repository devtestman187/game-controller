# flow4a wave 1 review: e1a, e1b, e2 (read-only)

## Summary
Verdict: **needs Claude**. Counts: 4 must, 3 should, 6 could.
- The scoreboard footer shows an autofocused "Back to games" after game 5's result while the City Rush last stop is still pending; pressing it calls `end()`, which clears the City night, so the last stop never runs.
- The new `commitStop` path in `CityStopNotifier.run()` (a last stop that cannot run) has no test: removing it passes every test.
- e1a's report has no Part A self-check; e1b's has one line of the six.
- The brief's checks: e1b's restart tests were not run on the base (run.log shows only night_final_test.dart), and the combined check failed before the commits with no retry result logged (run.log:20).

## Findings
- **must** packages/party_host/lib/src/ui/night_scoreboard_screen.dart:179 The footer keys on `over` (`isOver`), so after game 5's result "Back to games" shows while the stop is pending; `_backToGames` (line 244) calls `end()`, which clears the City night before its last stop → while `over && !isFinal`, return `const []` from the footer, and add a widget test that the footer has no `nightBackToGames` key before the commit.
- **must** packages/party_host/lib/src/night/city_stop_provider.dart:118 The new `commitStop(round)` for a last game whose stop cannot run (`rounds == null` or every seat absent) is untested: no test in the repo passes null rounds (city_stop_mount_test.dart:128 and :419 always override them with a value) → add a test in a new file: last game, `cityStopRoundsProvider` null, `nightFinalProvider` true afterwards.
- **must** docs/briefs/m17/flow4a/e1a-report.md:19 The report has no Part A self-check (review-rules A1–A6), which every job answers → add the six one-line answers, each with its test; A3 must say the footer gap is open.
- **must** docs/briefs/m17/flow4a/e1b-report.md:21 The self-check has item 1 only; A2–A6 are missing, including A2 (the kept night ends by `PartyNight._set(null)` → `NightSave.clear()` and `cityNightProvider.clear()`) → add lines 2–6.
- **should** docs/briefs/m17/flow4a/e1b-report.md:20 The brief said to run the restart tests on the base; the report says they were not, and run.log:17 checks only night_final_test.dart → run e1b's restart tests on 48553e8a and record which fail, and why.
- **should** packages/party_host/lib/src/ui/night_scoreboard_screen.dart:256 `_askToEnd`'s Yes also calls `end()`, so a pending City night can be cleared before its last stop → guard it the same way as the footer, or confirm it is intended (see Decisions).
- **should** packages/party_host/lib/src/city/city_night_save.dart:11 Comment lines over 120 columns: also city_night_save.dart:24, packages/party_host/lib/src/night/night_flow_provider.dart:19 and packages/party_host/lib/src/ui/night_start_screen.dart:156 (dart format does not wrap comments) → rewrap these comments to 120 columns.
- **could** packages/party_host/lib/src/night/night_save.dart:25 The `load` doc still lists "a night already over" among the saves that are cleared; with `keepOver` it is kept → say "(unless `keepOver`)" in that clause.
- **could** packages/party_host/lib/src/text/night_text.dart:22 `cityRushGames` has a blank line before its doc and none after, so it reads as a stray entry between `fiveRounds` and `awardsTitle` → move it under the start-card block with a blank line after.
- **could** packages/party_host/lib/src/night/night_flow_controller.dart:110 `final lastRound = round == rounds;` is a boolean that reads as a noun (guidelines §4: booleans ask a question) → rename `isLastRound`.
- **could** packages/party_host/test/night_flow_provider_test.dart:216 "a Quick night loaded after round 5 still gets no controller" passes on the base, by design (Quick behaviour is unchanged) → keep it as the guard the brief asked for; no change.
- **could** packages/party_host/test/night_save_test.dart:148 and packages/party_host/test/night_start_frame_test.dart:246 On the base these fail only by compile error (no `keepOver` parameter, no `NightText.cityRushGames`), so they show no behaviour → the base run in the should-finding above should record the behavioural failure.
- **could** packages/party_host/test/night_final_test.dart:156 The widget tests run at one size (the default 960 by 540); the crown and the row marks are layout (guidelines §9) → add a phone size for the crown test in both looks.

## Decisions to confirm
- The footer and `_askToEnd` keep `isOver`. The e1a brief names only the vote (:93) as an unchanged reader and does not list the footer at all, so the footer stayed on `isOver` by omission; that is the cause of the first must. "All rounds played" and "final" now differ, and the footer does not use the difference.
- `CityStopNotifier.run()` ends a City night with no stop when `rounds == null` or every seat is away (city_stop_provider.dart:116-119). The night then goes final without a stop; confirm that is wanted.
- `nightFlowControllerProvider` reads `cityNightProvider` with `ref.read` (night_flow_provider.dart:29), not `watch`, like the rest of the provider. It is correct only if the City night is saved before the controller is built; confirm.
- `PartyNight.build` reads `cityNightProvider` to set `keepOver` (party_night.dart:72): the party save now depends on the City save. Intended by e1b; confirm.
- e2: the pill fill is `colors.focus` (e2 question 2), and the pill also shows for Quick settings while a City night is saved (e2 question 1, unreachable today).

## Could not check
- run.log:20 says "checks failed; fetching packages and trying once more"; the commits at run.log:23–25 follow with no retry result, so whether the combined check passed for wave 1 is unknown.
- I did not run format, analyze or tests (read-only job); the per-file analyze result is unknown.
- Host setups A1 ("Play on this phone", "Show on this device") and the A3 pairs (pause menu, host away, leaving during a pending stop) were not traced at runtime; no wave 1 test covers them.
- I read docs/coding-guidelines.md and docs/review-rules.md in full; the lint behaviour of `final _cityRush = const ...` (used across the repo) was not checked.

## Commit message — a draft
flow4a wave 1 review: findings for e1a, e1b, e2 (report only)

Review of the wave 1 jobs against their briefs, the coding guidelines and the
review rules. No code changed. Findings: the scoreboard footer offers "Back to
games" while a City Rush last stop is pending, which ends the night before the
stop; the commit for a last stop that cannot run has no test; the e1a and e1b
reports lack the Part A self-check; e1b's restart tests were not run on the
base. Verdict: needs Claude, see the report's Findings.

## Status row
flow4a wave 1 review: done, verdict needs Claude (4 must, 3 should, 6 could). Open: footer "Back to games" skips a pending last stop (scoreboard:179); no test for the no-stop commit (city_stop_provider:118); e1a/e1b self-checks; e1b restart tests on base; combined check result after retry (run.log:20).

## Delete
- none
