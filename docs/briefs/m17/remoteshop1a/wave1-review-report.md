## Summary
small fixes
Counts: must 1 · should 6 · could 3
1. Seven of the eleven new systests pass on the unchanged code (read, not run), so only (a) shows the fix; the report calls none of them guards.
2. The frame-arrow test rests on a false claim: the join screen draws the back arrow (join_screen.dart:352, host_frame_screen.dart:124), and no test presses it there.
3. The job's report has no part-A self-check (A1–A6), which review-rules.md requires of every job.

## Findings
- **must** packages/party_host/test/night_start_replace_test.dart:149 (also 158, 173, 184, 197, 207, 220): seven of the eleven new systests pass on the unchanged code, since the old replace-drop and the pops they check (null, or at round 1) give the same result; only (a) at :128 is shown failing → have j1-report.md name these seven as B-032 guards that pass on old code, or add a case on the changed path that fails on old code.
- **should** packages/party_host/test/night_start_replace_test.dart:171 the comment says the join and round screens draw no frame arrow, which is false for the join (join_screen.dart:352 wraps HostFrameScreen; host_frame_screen.dart:124 draws the back button whenever canPop()) → correct the comment and add an arrow case at the join screen that expects a drop at round 0.
- **should** docs/briefs/m17/remoteshop1a/j1-report.md:35 repeats the false claim that the join and round screens draw no frame arrow → say the join draws it and the round (PuzzleScreen) does not.
- **should** docs/briefs/m17/remoteshop1a/j1-report.md:1 the report has no part-A self-check lines (A1–A6, one line each with its test), which review-rules.md part A requires → add the six lines; A1's phone-host setups are untested (report line 55 says so).
- **should** packages/party_host/lib/party_host.dart:104 exports RouteHandoff and followRoute, but nothing outside the package uses them (night_start_screen.dart:33 imports by relative path; only the test uses the public path) → remove the export and import src/ui/route_handoff.dart in the test, as the other tests import src/.
- **should** packages/party_host/test/night_start_replace_test.dart:184 no test pairs the pause menu with a round before a record: pause Quit runs leaveForGamePicker → popUntil → null (pause_menu.dart:341, leave_round.dart:14), so it should drop, and after a record keep → add the two cases (review rule A3).
- **should** packages/party_host/test/night_start_replace_test.dart:254 line is 121+ columns, which dart format would wrap, while the report says tools/mine.sh was ok → run dart format on the file and re-run mine.sh.
- **could** docs/briefs/m17/remoteshop1a/j1-report.md:21 the tests-first paste cites night_start_replace_test.dart line 139; the expectation is at line 138 now, so the paste came from an earlier version of the file → re-paste from the current file or say it predates the edit.
- **could** packages/party_host/test/night_start_replace_test.dart:102 the 500 ms pump pair repeats at :135, :162, :187, :211 → move it into one helper, as the repeated pair is the same wait.
- **could** packages/party_host/lib/src/ui/route_handoff.dart:6 the public implicit constructor `RouteHandoff()` (used at :14 and by the test at night_start_replace_test.dart:265) has no dartdoc, which guidelines §10 requires for public members → add a one-line doc on the constructor.

## Decisions to confirm
- The drop rule changed from "any completion" to "null only" (night_start_screen.dart:138). A non-null pop of the last route at round 0 now keeps the night. Checked: Escape and the frame arrow use maybePop (null), pause Quit uses popUntil (null), and the vote dialog is not on this path. Confirm this is intended.
- route_handoff.dart:15 assigns the future directly; the brief asked for it to be "set through a Completer". It is equivalent because the assignment happens before any await continues, but it is not listed in the report.
- The `_replaceWith` method moved from puzzle_screen.dart to puzzle_pick.dart:238–241. The move is not in the report; the brief only asked for the call to be converted.
- Brief item (h) "Change teams at round 0" was replaced by a followRoute chain test. `_changeTeams` is hidden in a night (puzzle_results_widgets.dart:231, night_round_test.dart:246 asserts no changeTeams), so the substitution is reasonable, but the brief item is not met as written.
- The export in party_host.dart:104 is an addition the brief did not name (see the should finding above).

## Could not check
- Nothing was run (no tests, analyze or mine.sh); the "passes on old code" findings are from reading the code, not from running the tests on the old lib.
- The 1476-test count and the "mine.sh ok" claim in j1-report.md are not checked.
- puzzle_screen_results.dart:28: its callers were not read, so the endNow-before-replace ordering there is unverified (game_screen.dart:285 and puzzle_pick.dart:231 were read and confirmed).
- Phone-host looks ("Play on this phone", "Show on this device") and the one-build-older peer: no code or test was read for them.
- night_scoreboard_screen.dart is unchanged; its compile with `Future<Object?>?` was not checked.

## Commit message — a draft
review: wave 1 (j1) lost-night fix, findings only

Read-only review of j1 (remoteshop1a lost night). No code changed.
Found: 7 new systests pass on the old code (only (a) shown failing);
the frame-arrow test rests on a false claim about the join screen;
j1-report.md lacks the part-A self-check; RouteHandoff is exported
without an outside caller; pause-quit pairing untested; one test line
over 120 columns. Fixes are for a follow-up job.

## Status row
wave1 review of j1: done (report written: 1 must, 6 should, 3 could); open: j1 fixes (guard tests, frame-arrow case at join, self-check, export, format), phone-host looks not reviewed.

## Delete
- none
