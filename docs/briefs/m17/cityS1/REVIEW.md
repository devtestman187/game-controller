## Summary

Verdict: **one fix batch**. No design decision is needed for the findings; the open questions below are the owner's.
Counts: must 0 · should 5 · could 9 (14 findings). Two wave-4 musts are withdrawn (see below).

The five that matter most:
1. gate_test.dart:79-80 the gate-offer check passes when the offer goes to the wrong phone (counts offers, not the winner's).
2. s7drop-report.md:19 and s6end-report.md:12 name a mutation target and assertion that do not match the code; s5gate-report.md:18 claims a mutation that was never run.
3. remote_stop_pick_test.dart:14 and stop_drop_rejoin_test.dart:22 hold the same `_openAtStop`; the pay-from-reveal loop is written twice (city_rig.dart:168, stop_drop_rejoin_test.dart:51).
4. docs/briefs/m17/cityS1/scratch-ws-vote.dart.txt is a scratch test left in the briefs folder (s4next-report.md:20 says it was removed).
5. s1phone-report.md, s2tv-report.md and s4next-report.md still say their tests are SKIPPED; f1 un-skipped them.

Withdrawn (not to be fixed): wave-4 musts gate_test.dart:43/69/85 and night_end_restart_test.dart:33 are 120 columns. The reviewer counted the CR of the CRLF line ending. `dart format --output=none` reports 0 changed for all nine test files. The only line over 120 columns is city_rig.dart:156 (verdicted, left).

Fix split (no shared files; none is pinned by controller_app tests):
- J1 gate_test.dart, night_end_restart_test.dart: findings 1, 6, 7.
- J2 the three mutation reports: findings 2, 3, 4 (+ s7drop Summary, 14).
- J3 city_rig.dart, remote_stop_pick_test.dart, stop_drop_rejoin_test.dart: findings 5, 10.
- J4 s1phone, s2tv, s4next, f1 reports: findings 11, 14.
- Second wave (shared files): findings 8, 9, 12, 13.

## Findings

- **should** packages/party_host/test/systest/gate_test.dart:79-80 the check counts all phones holding a gate offer against `containsKey(winnerId) ? 1 : 0`, so an offer to a wrong phone passes when the count matches → assert the winner's phone has the gate offer and that no other phone has one (from: wave4).
- **should** docs/briefs/m17/cityS1/s7drop-report.md:19 the mutation cites choice_round.dart:260, the `else if` header; the call is line 261, and the text `picked: null` at "lines 295-296" does not exist in choice_round.dart → cite line 261 and the real field names, then run the mutation once and record the failing test (from: wave4).
- **should** docs/briefs/m17/cityS1/s6end-report.md:12 says removing `|| city.stopCommitted(...)` fails the "before the last stop" expectations; night_final.dart:18 makes that clause matter only after the stop, so the failing assertion is night_end_restart_test.dart:81 → correct the report to line 81 and record one run (from: wave4).
- **should** docs/briefs/m17/cityS1/s5gate-report.md:18 claims the mutation at stop_controller.dart:244 makes both gate tests fail; the target line exists but no run is recorded → apply it once, record the failing names, revert (from: wave4).
- **should** packages/party_host/test/systest/remote_stop_pick_test.dart:14 `_openAtStop` is the same function as stop_drop_rejoin_test.dart:22; `_locked` is at remote_stop_pick_test.dart:22 and stop_drop_rejoin_test.dart:30; `_closeStop` (stop_drop_rejoin_test.dart:51-61) repeats the pay loop of city_rig.dart:168-171 → move `openAtStop`, `locked` and the reveal pay into city_rig.dart (from: across jobs).
- **could** packages/party_host/test/systest/gate_test.dart:43-92 `_gateAndOpen` runs 50 lines → move the post-pick block (lines 67-91) into a named helper (from: wave4).
- **could** packages/party_host/test/systest/night_end_restart_test.dart:33 `rig.placeBolts(3, 3)` repeats the gate game as a bare 3 beside `_gateGame` (line 20) → use `_gateGame` (from: wave4).
- **could** packages/party_host/test/systest/gate_test.dart:12, night_end_restart_test.dart:17 and :20, tv_host_night_test.dart:15 and :18, phone_host_night_test.dart:16-18 type the game counts 2, 3 and 5 under four names (`_gateGame`, `_gateRound`, `_nightGames`, `_nightRounds`, `_teamRound`) while rules.dart:74-75 holds them, and phone_host_night_test.dart:68 already reads `night.rules.gateGame` → read them from `CityRules.standard` in one place (from: across jobs).
- **could** docs/briefs/m17/cityS1/scratch-ws-vote.dart.txt:1 a 35-line scratch test is committed in the briefs folder; s4next-report.md:20 says the scratch test was removed → delete the file (from: s4next).
- **could** packages/party_host/test/systest/stop_drop_rejoin_test.dart:16-17 the doc of `_pastStopS` says the length is past the host's 30 s away grace; that holds only while stopDuration (stop_controller.dart:19, 30 s) equals ServerGameHost.defaultAwayGrace (night_grace_save_test.dart:29, 30 s) → state the coupling in the doc, or assert both values in the test (from: s7drop).
- **could** docs/briefs/m17/cityS1/s1phone-report.md:9, s2tv-report.md:6 and s4next-report.md:7 still say the tests are SKIPPED on a BUG; f1 un-skipped them (phone_host_night_test.dart, tv_host_night_test.dart, next_start_vote_test.dart have no `skip:`) → add one line to each saying f1 lifted the skip (from: across jobs).
- **could** packages/party_host/test/systest/systest_support.dart:287-289 the dartdoc of `systestWidgets` is two paragraphs run together (the host-closing sentence and the `skip` sentence) → split them into the function's doc and the `skip` parameter's doc (from: f1).
- **could** packages/party_host/test/systest/systest_support.dart:335 the file is 335 lines (322 at 8eeca5e5), past the ~300 target; f1 added 13 → move the socket settle (lines 120-160) into its own file in a later job (from: across jobs).
- **could** docs/briefs/m17/cityS1/s4next-report.md:1, f1-report.md:1 and s7drop-report.md:1 have no `## Summary` block in their first 40 lines (run-findings.md:1-4); rig-report.md is verdicted → add one to each (from: run-findings).

Still present, verdicted as minor, not carried: tv_host_night_test.dart:66 (`?.` on both sides passes when gate and token are both null); next_start_vote_test.dart:43 (a fixed 2 s elapse before the vote closes); phone_host_night_test.dart:27 and :40 (copies of the rig's pick and gate-pick code); tv_host_night_test.dart:63 (`phones - 1 < maxCards ? ...`).

## Open questions

1. Should a phone that comes back after its default Save may still send a Build, which replaces the default (stop_drop_rejoin_test.dart:116-145; `_storePick`, choice_round.dart:157)? Suggested answer: no, the default lock stands; a later job adds a test and the fix.
2. Is a phone away 32 s (past the 30 s stop) meant to miss the whole stop (stop_drop_rejoin_test.dart:147-176)? Suggested answer: yes; keep it and name the rule in the test name.
3. The gate, end-of-night and stop-drop test files are exempt from tests-first (run.log:111-113), but review-rules part B calls a new test that passes on the old code a must. Suggested answer: accept the exemption, and make the three mutation runs (findings 2-4) the proof.
4. Why do three settle alternations fail the vote tests while five pass (f1-report.md:11, :25)? Suggested answer: keep 5 and record it as a tuned constant; the cause goes to a separate job.
5. next_start_vote_test.dart:72 runs the vote before `flow.next()` in test 2 (verdict: owner question). Suggested answer: accept; f1-report.md:12 shows the app runs the vote on the start card.
6. Is the phone-host latency gone at the rig's 10 s clock limit in real seconds? Before f1 it was 11.7 s and 50.8 s real (s1phone-report.md:29). Suggested answer: run the file once with timers and record real seconds.

## Numbers against targets

- The `until` limit is 10 s of clock (systest_support.dart:170). After f1 each 50 ms clock step waits up to 5 × 40 ms of real time (systest_support.dart:126-132), so 10 s of clock can take about 40 s real (it was about 8 s). Target "do not widen a wait window" (brief, f1-report.md:33): **misses**.
- `_socketRounds` is 5; the brief asked for 3, and 3 failed (votes 1 of 2, f1-report.md:11). Target 3: **misses** (accepted as a deviation).
- Phone-host pick latency before f1: game 1 0.4/0.9 s, game 2 1.3/2.9 s, game 3 3.7/10.3 s, game 4 11.7/50.8 s real (s1phone-report.md:29), against the 10 s limit: **missed** before f1; not measured again after it.
- Test file length: the largest new file is stop_drop_rejoin_test.dart at 177 lines; all nine are under the 300 target. systest_support.dart is 335 (base 322), past the 300 target and under the 500 test limit.
- `dart format --output=none` on the nine files: 0 changed (met).
- Columns: only city_rig.dart:156 is 121 columns (target 120; verdicted, still open).
- Test counts (f1-report.md:20-21, before the final run): systest folder +26 passing; package +2328 passing.

## Could not check

- cityS1 has no STATUS.md and no REPORT.md (checked by listing the folder and Glob); the brief's STATUS.md read was skipped.
- HAND-FIX: run.log has no HAND-FIX line. The one hand edit recorded in REVIEW-VERDICTS (systest_support.dart:135, a doc change) has no run.log line and no tests-first proof; it is doc-only.
- Fixed, unverified: needs device check. (a) The f1 settle change and `_socketRounds = 5` (systest_support.dart:124-138): tuned by trial, cause not found, and it un-skips the vote, phone and TV tests. (b) BUG 1, the TV loss of picks at 5+ phones (s2tv-report.md:23-35): the same change is said to close it; no run at 5 and 8 phones after f1 is in the folder. (c) The phone-host latency (s1phone-report.md:28-33): closed by the same change; not measured in real seconds after f1.
- I did not run flutter test, dart analyze or tools/mine.sh (read-only job). The results are from the reports, run.log, and `dart format --output=none`.
- I read the coding-guidelines extract, not docs/coding-guidelines.md or docs/review-rules.md in full.
- The mutations of s5gate, s6end and s7drop were not applied; their "fails" claims are unverified.
- The root cause of the lost WebSocket picks is not visible from the files I may read (connection logs).

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.
review: cityS1 run review (14 findings, one fix batch)

Read the run as one change against the guidelines and review rules: the
wave and per-job reviews, the reports and run.log, and the nine test files.
Carries 14 findings (5 should, 9 could) into one fix batch. Two wave-4
musts are withdrawn: the lines are 120 columns, the CR was counted.
Mutation claims in three reports are wrong or not run. No code changed.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.
cityS1 run review done: one fix batch (5 should, 9 could); open: gate offer check, three mutation claims (not run), helper duplication, scratch file, stale SKIPPED wording; un-verified: f1 settle (5 rounds) and the BUG-1 fix need a device check; owner questions on Build-after-Save and the 30 s rule.

## Delete
- none
