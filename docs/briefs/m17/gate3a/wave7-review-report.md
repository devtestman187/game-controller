## Summary

Verdict: small fixes (p6, commit 04bdbe90; the one changed test file and systest_support.dart were read in full).
Counts: 2 must, 5 should, 2 could.
Top three:
1. The restart test never closes the first host, server or phones; it only disposes the container (city_night_frame_test.dart:278-280).
2. Line 79 is 121 columns, so the report's "format clean" claim is wrong.
3. Stop payouts in `finishStop` are read back from the code's own reveals, so a wrong stop payment cannot fail the test (city_night_frame_test.dart:113-116).

## Findings

- **must** packages/party_host/test/systest/city_night_frame_test.dart:278 The restart is simulated by `first.container.dispose()` alone (line 280); the comment says "a new server", but the first `Systest` (server, host, phones) stays open, so the first rig's phones stay on the old server → call `await first.t.close()` (systest_support.dart:103) before opening the second rig, and say so in the comment.
- **must** packages/party_host/test/systest/city_night_frame_test.dart:79 The line is 121 columns (`^.{121,}$` matches), which breaks the 120-column rule and contradicts the report's "format clean" → wrap it the way `dart format` would (split the ternary onto its own lines).
- **should** packages/party_host/test/systest/city_night_frame_test.dart:113-116 `finishStop` takes each stop payment from the reveal the code returned, so the "by hand" total for stop Bolts is the code checked against itself → compute the expected Build and Save cost from the picks the test made (the seat's Bolts and `tileCost`/`saveBonus` values) and compare it with the reveals.
- **should** packages/party_host/test/systest/city_night_frame_test.dart:253-255 Test A says it reaches the final scoreboard, but it asserts only `isOver` and `champions()`; nothing checks what `NightScoreboardScreen` shows → add a `find.text` check for the champion in both looks (after `tester.pump()`).
- **should** packages/party_host/test/systest/city_night_frame_test.dart:263-265 `dir!` is used with no proof that the value is set (the `runAsync` result is nullable) → `final dir = await tester.runAsync(...); if (dir == null) fail('no temp directory');`, then use `dir` in the teardown.
- **should** docs/briefs/m17/gate3a/p6-report.md:27 The self-check says a "TV or PC host" is covered, but the TV case is only `toyTvProvider` (test line 190), a look on the same phone-host setup; no TV host is built → write "TV host: not covered" or build one.
- **should** docs/briefs/m17/gate3a/p6-report.md:29 "The results and leaving are covered by the final isOver": `isOver` (test line 253) is the night ending, and no test leaves the night → write "leaving: not covered".
- **could** packages/party_host/test/systest/city_night_frame_test.dart:246 Bare round numbers (`placeBolts(3, 5)`, and `5`/`4`/`2` at lines 244, 273, 286, 294, 296) sit beside named `_teamRound`/`_gateRound`/`_nightRounds` → use `_nightRounds` and named constants throughout.
- **could** packages/party_host/test/systest/city_night_frame_test.dart:226 `game: 'puzzle'` is a literal game id in the team round → take it from the game registry or a named constant in the test.
- **could** packages/party_host/test/systest/city_night_frame_test.dart:210-257 and 260-310 The two test bodies run 48 and 51 lines, over the ~40-line function guide → move the round script for each test into a named helper (for example `_playRounds`).

## Decisions to confirm

- Test B pins today's behaviour (the open stop restarts from its start and the earlier pick is lost, test lines 290-295) instead of asserting a resume. This matches the owner question, so the owner should confirm the pin is wanted, not the desired result.
- A restart after the last game builds no flow controller (`packages/party_host/lib/src/night/night_flow_provider.dart:28`, `if (played >= length.rounds) return null;`), so round 5's stop is skipped. I confirmed this in the code; it is untested.
- The hand counts use the same constants the code uses (`teamWinnerBolts`/`teamLoserBolts` at `rules.dart:17,21`, `placementBolts`, `lastGameMultiplier`), so a wrong constant would pass. Confirm this is accepted for a systest.
- Both looks run in Test A only; Test B runs in the menu look (test line 265). Listed in the report, but the look rule (review-rules A6) asks for every look.
- `openSystest` gained `overrides` in the shared `systest_support.dart`. It is inside `allow:`, and the other callers are unchanged (default `const []`).

## Could not check

- I did not run any test or analyzer. `docs/briefs/m17/gate3a/run.log:91` records exit 0 for p6 but not the test output, so the "3 tests pass" claim is unverified.
- run.log:93 says the new file "fails on the old code". I could not see the failure text. The new file needs the new `overrides` parameter, so on the old support file it probably fails to compile; that is not a behaviour check.
- Not read: `night.champions()`, `partyNightProvider.round`, `roundNumber` and `lockedIds`, to confirm their signatures; and the `HostLook` / `toyTvProvider` names used at test line 190.
- `docs/briefs/m17/gate3a/run-findings.md` does not exist, so there are no run findings to check against.

## Commit message

Review of wave 7: findings for the City Rush systest

Writes the review of p6 (04bdbe90) to the report only. No code or document
changed. Findings: the restart test does not close the first host; line 79 is
121 columns; stop payouts are checked against the code's own reveals; the
self-check claims TV host and leaving as covered when they are not.

## Status row

gate3a wave7 review (p6): done, verdict small fixes (2 must, 5 should, 2 could); open: the p6 fixes, and the owner question on a restart after the last round (no last stop).

## Delete

- none
