# stop3a run review (read-only, aed9d06e..02c16cc7)

## Summary

Verdict: one fix batch, with one item (the pause path, finding 5) needing Claude's choice of design.
Counts: must 4 · should 6 · could 7 (after dropping findings already verdicted in REVIEW-VERDICTS.md).
The five that matter most:
1. stop_controller.dart:181 `_changes` is never closed on a normal finish, so the stream leaks.
2. night_flow_controller.dart:339 a throwing stop hook is swallowed with no log.
3. stop_controller_test.dart:193 the grace test runs on real 50 ms timers and a real Stopwatch.
4. stop_controller.dart:28 the constructor has six parameters; the rule allows five.
5. stop_controller.dart:83 `secondsLeft` starts a pause lazily, so a pause that skips the controller shifts the countdown.
Owner questions (details under Open questions): does every placing game send `place`; should a throwing hook be logged; is a gated Build with enough Bolts meant to spend nothing; can the gate UI still offer the Plaza.
Nothing in lib calls `StopController` or sets `stopHook`; `CityStopView` is mounted only by tests. The wiring (w2m) is not in this run.

## Findings

- **must** packages/party_host/lib/src/city/stop_controller.dart:181 `_finish` adds to `_changes` but never closes it, and `cancel()` returns early once `_isRunning` is false (line 134), so the broadcast controller leaks after every normal finish → close `_changes` in `_finish` after its last add, and make `cancel()` close it whatever the state (from: wave3 review, w2a) fixed (w2g)
- **must** packages/party_host/lib/src/night/night_flow_controller.dart:339 `onError: (Object _) => _stopEnded(round)` discards the hook's error with no log, so a failing stop is invisible → inject a `LogSink` through the constructor (default `(_) {}`, as in advertiser.dart:66), log a short tag with the error, then call `_stopEnded` (from: wave3 review, w2e) fixed (w2j)
- **must** packages/party_host/test/city/stop_controller_test.dart:193 the grace test waits on a real 50 ms round timer and a real `Stopwatch` poll in `_until` (lines 45-51), which §9 forbids → run it under fake_async and advance the fake clock instead of polling (from: wave3 review) fixed (w2g)
- **must** packages/party_host/lib/src/city/stop_controller.dart:28 the constructor takes six parameters (night, seatIds, roundFor, nowMs, onRound, roundNumber); the rule allows five → fold `roundFor`, `nowMs` and `onRound` into a value object (from: wave3 review) fixed (w2g)
- **should** packages/party_host/lib/src/city/stop_controller.dart:83 `secondsLeft` records the pause start on first read (`??=`), and `resume()` (line 127) uses it; a round paused directly, as the night pause test does at night_stop_pause_test.dart:212-253, loses the gap before the first read → the night pause must call `StopController.pause`/`resume`, or the controller must read the round's own time left; Claude to choose (from: w2a, wave3 review)
- **should** packages/party_host/lib/src/night/night_captions.dart:20 `NightPaused` prints "Round $r paused", but a pause is now legal at a scoreboard (night_flow.dart:288-289 and :303, tested at night_flow_test.dart:104), so the caption reads wrong there → word the caption for a scoreboard pause, or add a scoreboard branch (from: across jobs, w2e and wave3 review)
- **should** packages/party_host/test/night_stop_pause_test.dart:246 the "time left, not frozen" test (name at line 212) asserts only `round.isPaused`, so a wrong end time passes → assert the end time, or drop "time left" from the test name (from: w2e, wave3 review)
- **should** packages/party_host/test/city/stop_controller_test.dart:255 "the stop lasts stopDuration" checks only `secondsLeft`; the round's own 30 s end timer is never driven, so the close at `stopDuration` is untested → add a fake_async case that closes at stopDuration, or rename the test (from: w2a, wave3 review)
- **should** packages/party_host/lib/src/city/stop_controller.dart:103 the all-seats-absent branch (`_finish(const {})`) has no test; w2a's hand-over says so → add a test with every seat absent: one reveal per seat, no round built (from: w2a, wave3 review)
- **should** docs/briefs/m17/stop3a/w2e-report.md:1 the report has no Part A self-check and no Summary block (guidelines §11) → add both, with the pairs the controller cases test (from: wave3 review, run-findings)
- **could** packages/party_host/test/night_flow_test.dart:96 the test name "pause is illegal outside a round and when already paused" is wrong now that a scoreboard pause with a stop is legal → rename it to name the scoreboard rule (from: w2e, wave3 review)
- **could** packages/party_host/test/city/stop_controller_test.dart:42 `int graceMs` on `_Rig` is never read → delete it (from: wave3 review)
- **could** packages/party_host/test/city/stop_controller_test.dart:244 and packages/party_host/test/night_stop_pause_test.dart:95 flush with `Future<void>.delayed(Duration.zero)` → use an explicit microtask flush, so the test does not depend on zero-delay ordering (from: wave3 review)
- **could** packages/party_host/test/night_stop_pause_test.dart:98 the no-hook scoreboard test checks only the stage, not that the wait is `pacing.scoreboard` → assert the clock elapsed at the move to howTo (from: wave3 review)
- **could** docs/briefs/m17/stop3a/w2a-report.md:3 says "11 tests" in stop_controller_test.dart; the file has 12 `test(` cases (lines 111-280) → correct the count (from: w2a, wave3 review)
- **could** docs/briefs/m17/stop3a/w2a-report.md:18 "Tested: a host with no phones (grace default)": no test asserts the default grace; the only grace test uses 50 ms → reword to "no phones, grace not asserted" (from: wave3 review)
- **could** packages/party_host/lib/src/night/night_flow_controller.dart:374 the file grew from 332 to 374 lines across this run, past the ~300 target and close to the 380 limit; city_night.dart grew from 301 to 368 (w2i) → split the next change, as the brief allowed: move `_stop`, `_stopEnded` and `_afterStop` into night_flow_stop.dart, and move city_night's build methods out (across jobs)
- **could** docs/code-health.md (the two-line additions) records the wave 1 and wave 2 minors but nothing from wave 3 → add a stop3a wave 3 line with the items above that are not fixed (across jobs)

## Open questions

1. Does every placing game send `place`? Team rounds are inferred from its absence (city_night_provider.dart:38, verdicted as an owner question). Suggested answer: confirm yes, or pass the team flag explicitly.
2. Should a throwing stop hook be logged? Suggested answer: yes, through an injected `LogSink` (finding 2).
3. Is a gated Build with enough Bolts meant to spend nothing and give nothing (stop_controller.dart:192-195)? Suggested answer: keep as briefed, and say so in the reveal text.
4. Should `stopHook` (night_flow_controller.dart:129) stay a public settable field? A late assignment can attach a hook mid-stop. Suggested answer: set it once in the constructor, or assert it is unset when a stop starts.
5. Can the gate UI still offer the Plaza tile, which would now throw `ArgumentError` in `placeGate` (pz report, hand-over Q1)? Suggested answer: check before gate3a; the rule holds only in the pure functions until then.
6. Should the Plaza gate dropped on restore be logged through LogSink (pz report, hand-over Q2; guidelines §7)? Suggested answer: yes.
7. Keep the pz changes to two existing `rules_test.dart` expectations (roadLength - 1 became roadLength - 2)? Suggested answer: keep; it is disclosed and is a rule change, not a weakened check.
8. k1's briefs cases (b) and (d) were not duplicated (k1 Q1, Q2). Suggested answer: keep as they are; the existing tests cover them.
9. Keep the mid-night-joiner team-winner filter in city_night_provider.dart:40-43? Suggested answer: keep it, with the test the verdicts already ask for.
10. Should the w2m wiring call `StopController.pause`/`resume` rather than the round (w2a decision, finding 5)? Suggested answer: yes.
11. The late joiner takes the fewest built tiles (city_night.dart, w2i decision): confirm. Suggested answer: keep.
12. Is `CitySnapshot` better beside `citySnapshot` (w2i Q1)? Suggested answer: leave it in art/ for now; it is a move outside the allow list.

## Numbers against targets

- `stopDuration` 30 s (stop_controller.dart:17) meets "30 s or less" (owner Q-J).
- Text floor: 22 px × 0.667 = 14.7 dp, which meets 12 dp, but the floor never engages in the test frames (stop_view_test.dart:120), so it is unverified (verdicted, w2h).
- Line targets (~300, hard 400 in lib; 380 in the brief): night_flow_controller.dart 374 (base 332) and city_night.dart 368 (base 301) are over the ~300 target; both are under 380. Misses the target, not the limit.
- Arithmetic checked by hand against the reports: w2a 30 → 18 after 12 s → 0; pause at +4 s gives 26, then 25 one second after resume; w2i 20 − 18 = 2, 12 − 6 = 6, min(3, 1) = 1; w2d team game [12, 12, 4, 4] after 4 games and [18, 18, 6, 6] after the doubled 5th; team loss [6, 6, 6, 6]; w2b min(6, 3, 5) = 2. All match the stated rules.
- Test counts in the reports (k1 186, w2b 199, pz 296, w2d 86, w2i 76) are touched-test counts from `mine.sh`, not package totals, so they cannot be compared; wave 1 could not reconcile them.

## Could not check

- HAND-FIX: `docs/briefs/m17/stop3a/run.log` has no `HAND-FIX` line (grep found none), so there are no hand-fixes to list.
- Fixed, unverified: none found. The only fix with a stated cause, k1's Kids chip, has a tests-first revert proof in k1-report.md. The Plaza fix (pz) also has a before-fix run recorded; the wave 1 review could not see that output.
- The gate UI and any screen that calls `StopController` or `stopHook`: none exist in lib, so the pause and hook paths are checked only by tests.
- Not run: analyzer, format, tests (read-only job). Evidence is the code read and the reports' own results.
- Device looks (the menu look and the TV look at the 12 dp floor) were not checked.
- Findings already in REVIEW-VERDICTS.md were skipped, not re-checked: wave 1 gateTargets/gateOffered, Plaza index three ways, restored! in city_night_restore_test.dart, stop_cards test items, k1 self-check; wave 2 party_night.dart:96 stale City save, city_snapshot.dart:12 `!`, stop_view_test.dart:120 and :148, the could items. No f<n> fix job is committed in this range, so the verdicts' must items are presumably still open; I did not re-read party_night.dart:96 or city_snapshot.dart:12 to confirm.
- Whether the start card can start a City night with zero players (party_night.dart:83) was not checked.

## Commit message — a draft

stop3a run review: findings for the stop controller and night hook

Read-only review of aed9d06e..02c16cc7 against the guidelines and review
rules. No code changed; this report is the only file written.
Four must: an unclosed changes stream, a swallowed hook error, a real-time
grace test, and a six-parameter constructor. Six should and seven could,
with the pause-path design choice for Claude.
Owner questions are listed; the stop is not yet wired (w2m).

## Status row

stop3a run review: done, read-only; 4 must, 6 should, 7 could (verdicted items skipped). Open: Claude to pick the pause design (finding 5), the fix batch, and the owner questions.

## Delete

- none
