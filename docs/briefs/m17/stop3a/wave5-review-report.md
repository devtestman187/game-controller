# Wave 5 review: w2m (mount the stop), read-only

## Summary
Verdict: needs Claude.
Counts: 5 must, 6 should, 3 could.
Top three:
1. The scoreboard's Next/Bumper footer stays up during a stop, and pressing it opens a game over the running stop (`night_scoreboard_screen.dart:181`).
2. Ending the party night during a stop (Back, then Yes) clears the City night, but the stop keeps running on the phones and never saves (`city_stop_provider.dart:110`).
3. `run()` takes a `lastRound` parameter it never reads, and two lines (`night_flow_provider.dart:38`, `city_stop_provider.dart:89`) are over 120 columns.

## Findings
- **must** packages/party_host/lib/src/ui/night_scoreboard_screen.dart:181 `_startRound` calls `startNow()`, which does nothing while a stop runs (`night_flow_controller.dart:171`), then still pushes the game screen (`_open`), so Next or Bumper opens a game over the stop; the footer (`:163-167`) is also still shown during the stop → hide the footer while `isStopping`, and make `_startRound` return without opening when a stop runs; add a test that pressing Next during a stop opens no game.
- **must** packages/party_host/lib/src/night/city_stop_provider.dart:110 Ending the party night during a stop (the scoreboard's PopScope at `night_scoreboard_screen.dart:142-146` still asks, and Yes calls `party_night.dart:125-141`, which clears the City night) does not stop `run()`: the phones keep the build round until its timer ends, the picks are built on the cleared night and `commit()` (`city_night_provider.dart:50-52`) saves nothing → cancel the stop when the City night clears (or when `run()` sees no night), and add a test that ending the night during a stop cancels the stop and saves nothing.
- **must** packages/party_host/lib/src/night/city_stop_provider.dart:92 The parameter `lastRound` is never read in `run()` (lines 92-122), which the guidelines' "unused parameters" rule rejects → remove it, or use it; the brief asked for this signature, so it is listed under Decisions too.
- **must** packages/party_host/lib/src/night/night_flow_provider.dart:38 Line 38 is over 120 columns (the second hook line, `:39`, is too) → wrap both as dart format would.
- **must** packages/party_host/lib/src/night/city_stop_provider.dart:89 The dartdoc line is over 120 columns → rewrap the comment at 120.
- **should** packages/party_host/lib/src/night/city_stop_provider.dart:35 `_stopRoundsOf` (null for a non-server host, the real-player filter that drops local and simulated players, the empty-roster null) has no test: every test overrides `cityStopRoundsProvider` with a fake, so the default wiring runs in no test → add a test with a non-server host and with a roster of only local or simulated players, each expecting null.
- **should** packages/party_host/lib/src/night/city_stop_provider.dart:79 The dispose path (brief item 2: "a dispose cancels the stop") has no test; the mount test never disposes the container during a stop → add a test that disposes mid-stop and checks the controller is cancelled and `run()` completes (guidelines §9 "dispose is tested").
- **should** packages/party_host/test/city/city_stop_mount_test.dart:279 The screen test checks only that `CityStopView` appears and goes; it never checks that the normal scoreboard (the `ScoreRow`s the screen's doc names, `night_scoreboard_screen.dart:47`) comes back → add `expect(find.byType(ScoreRow), findsWidgets)` after the stop ends, and assert none is shown while it runs.
- **should** packages/party_host/test/city/city_stop_mount_test.dart:267 The screen test runs the stop on its own `NightFlowController` (`flow`) and never through the screen's controller, so the wiring `night_flow_provider.dart:39` → the panel is not exercised by any screen test → drive the stop from the controller the screen reads (`nightFlowControllerProvider`), e.g. via the `_toStop` helper.
- **should** packages/party_host/lib/src/ui/night_scoreboard_screen.dart:47 The class dartdoc says the body is one `ScoreRow` per player and the footer is always the next-round pair or "Back to games"; a stop now replaces the body with `CityStopPanel` (`:151-152`) → add one sentence saying so.
- **should** docs/briefs/m17/stop3a/w2m-report.md:16 The report has no rule-A self-check (host setups, kept state, combinations, folder, stop), which guidelines §11 requires; "Questions" is the only place the combinations are touched → the worker's next report must answer A1–A6 one line each, each with its test.
- **could** packages/party_host/lib/src/night/city_stop_provider.dart:57 `late final StreamSubscription<void> sub;` is used to avoid a self-reference rather than to dodge a real initialisation order; the guideline says not to use `late` for that → use a nullable local set after `listen`, or cancel through a holder.
- **could** packages/party_host/test/city/city_stop_mount_test.dart:144 `_settle` uses `Future.delayed(Duration.zero)` to flush microtasks; a timing crutch in test code → use `await pumpEventQueue()` (flutter_test), or `tester.pump()` in the widget tests.
- **could** packages/party_host/lib/src/night/city_stop_provider.dart:127 `_revealDone` and `_revealTimer` (lines 74-75, 130) are never cleared once the reveal ends, so a finished stop keeps references to a completed completer and a fired timer → clear both in `run()`'s `finally`.

## Decisions to confirm
- `night_flow_provider.dart:37-39`: the stop hook is set only while a City night runs, not unconditionally as brief item 3 says. Why: the worker reports that an unconditional hook broke the Quick-night tests, and `night_how_to_reason_test` is outside `allow:`. The owner should confirm this, and that no Quick-night test still breaks.
- `city_stop_provider.dart:55-56`: `OldPhoneChoices` starts inside `onRound`, before `round.start()`. The brief says to copy `night_vote.dart:100-101`, which starts the round first. The order cannot match because `StopController` calls `onRound` before `start` (`stop_controller.dart:111-112`). Claude should decide whether the old phones can miss the round's first message.
- `city_stop_provider.dart:92`: `run(round, lastRound, flowController)` keeps the brief's signature with a parameter that is unused (see the must above).
- `city_stop_provider.dart:39-43`: `cityStopRoundsProvider` counts every real roster player; the brief says "no real player is present". An away player still counts, so the provider returns a round and `run()` decides on `isAbsent` later. Both are safe, but they differ from the brief's wording.
- The footer stays on the scoreboard during a stop (the worker's question 5). The worker did not decide this; the code shows the footer and the press path above.
- The commit `7116f4b0` holds a hand fix by the runner (`run.log` line 187: `_stopRoundsOf` moved out of the provider body). The worker's report does not mention it, and the runner records the tests and the review as green after the fix (`run.log` line 213).
- `night_scoreboard_screen_test.dart` does not exist (the brief names it, and `Glob` finds only `night_flow_provider_test.dart` and `city/city_night_provider_test.dart`). The screen cases were put in the new mount test; that is the worker's question 2, and it is fine.

## Could not check
- I did not run any tests or analysis (read-only job). The run log has the runner's evidence: the tests-first check on the old code passed (`run.log` lines 182 and 212) and the review passed after the hand fix (lines 213-214). I read no other test result.
- Whether `StopController.cancel` closes the round, and so whether `OldPhoneChoices` is disposed on a dispose mid-stop (`stop_controller.dart` cancel path not read in full): the leak claim under the end-of-night must depends on it.
- The dropped-link case during a stop (the phone's connection drops mid-round): not traced.
- `night_how_to_reason_test` and the Quick-night behaviour under the conditional hook: not read.
- `night_flow_stop.dart` (the hook runner, `_stopRound`/`_heldRound`): read only where `startNow` and `pause` depend on it.
- Run-findings: `run-findings.md` has no entry about w2m (only 3 lines, none matching).

## Commit message
stop3a wave 5 review: w2m findings, read-only

Review of w2m (mount the City build stop on the scoreboard) against its brief,
the coding guidelines and the review rules. No code or test changed.
Five musts: the footer opens a game over a running stop, ending the night
mid-stop leaves the stop running, an unused lastRound parameter, and two
lines over 120 columns. Six shoulds: untested default stop-rounds wiring,
untested dispose, a weak screen test, a screen test that skips the real
wiring, a stale screen doc, and no rule-A self-check in the worker's report.
Claude decides the musts and the decisions listed in the report.

## Status row
stop3a wave 5 (w2m) review: needs Claude, 5 must / 6 should / 3 could; no code changed; open: the musts (footer during a stop, ending the night mid-stop, unused lastRound, lines over 120 columns) and the confirmations under Decisions.

## Delete
- none
