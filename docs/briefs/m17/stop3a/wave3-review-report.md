## Summary

Verdict: needs Claude
Counts: must 4, should 6, could 6
- **must** stop_controller.dart:182: the `changes` stream is never closed on a normal finish, and `cancel()` returns early once finished (line 134), so the broadcast controller leaks.
- **must** night_flow_controller.dart:339: the hook's error is discarded with `onError: (Object _)` and never logged (no LogSink), which the swallowed-errors rule forbids.
- **must** stop_controller_test.dart:193: "phone away longer than the grace" waits on a real 50 ms timer (choice_round.dart:255) and a real Stopwatch poll (line 45); §9 forbids real time.
- **must** stop_controller.dart:28: the constructor takes 6 parameters; the rule allows at most 5, so a value object is needed.

## Findings

- **must** packages/party_host/lib/src/city/stop_controller.dart:182 `_changes` is never closed on the normal close (`_finish`), and `cancel()` returns early once the stop has finished (line 134), so the broadcast StreamController leaks → close `_changes` in `_finish` after its last add, and let `cancel()` close it whatever the state.
- **must** packages/party_host/lib/src/night/night_flow_controller.dart:339 `onError: (Object _) => _stopEnded(round)` drops the hook's error with no log, so a failing stop is invisible → inject a LogSink through the constructor, log a short tag with the error, then call `_stopEnded`.
- **must** packages/party_host/test/city/stop_controller_test.dart:193 the grace case uses a real 50 ms round timer (choice_round.dart:255) and a real Stopwatch poll in `_until` (line 45) → run it under fake_async and advance the fake clock instead of polling.
- **must** packages/party_host/lib/src/city/stop_controller.dart:28 the constructor has 6 parameters (night, seatIds, roundFor, nowMs, onRound, roundNumber); guideline §3 allows 5 → fold roundFor, nowMs and onRound (or roundNumber) into a value object.
- **should** packages/party_host/lib/src/city/stop_controller.dart:83 `secondsLeft` records the pause start lazily on first read, and `resume()` (line 127) uses it, so a pause that is not called through `StopController.pause()` (as night_stop_pause_test.dart:243 does with ChoiceRoundPausable) shifts the countdown by the gap before the first read → make the night pause path call `StopController.pause`/`resume`, or read the round's own time left.
- **should** packages/party_host/test/night_stop_pause_test.dart:246 the "time left, not frozen" test checks only `round.isPaused`, but the brief asked for the time left to stay unchanged; a wrong end time would pass → assert the end time through a read-only getter on ChoiceRound (connection, not in allow:) or drop the claim from the test name.
- **should** packages/party_host/test/city/stop_controller_test.dart:255 the test "the stop lasts stopDuration" checks `secondsLeft` only; the round's own 30 s end timer (choice_round.dart:85) is never driven, so the close at stopDuration is untested → add a fake_async case that closes at stopDuration, or rename the test to what it checks.
- **should** packages/party_host/lib/src/city/stop_controller.dart:103 the all-seats-absent branch (`_finish(const {})`) has no test (w2a-report.md hand-over says so) → add a test with every seat absent: one reveal per seat, no round built.
- **should** docs/briefs/m17/stop3a/w2a-report.md:3 says "11 tests" in stop_controller_test.dart; the file has 12 (lines 111, 124, 148, 163, 181, 193, 204, 220, 234, 255, 266, 280) → correct the count.
- **should** docs/briefs/m17/stop3a/w2e-report.md:1 has no Part A self-check (guidelines §11, review-rules A1–A3: no host-setup lines, no kept-state lines, no pair table) and no Summary block (run-findings.md) → add the self-check with a line per rule and the pairs tested.
- **could** packages/party_host/test/night_flow_test.dart:98 the test name "pause is illegal outside a round and when already paused" is now wrong for a scoreboard pause with a stop → rename it to name the scoreboard rule.
- **could** packages/party_host/test/city/stop_controller_test.dart:42 `int graceMs` on `_Rig` is never read → delete it.
- **could** packages/party_host/lib/src/night/night_flow_controller.dart:374 the file is at 374 lines, under the 380 limit but far over the ~300 target; the next stop change will hit the limit → move `_stop`, `_stopEnded` and `_afterStop` into night_flow_stop.dart, as the brief allowed.
- **could** docs/briefs/m17/stop3a/w2a-report.md:18 "Tested: a host with no phones (grace default)" — no test asserts the default grace; the only grace test uses 50 ms → reword to "no phones, grace not asserted".
- **could** packages/party_host/test/night_stop_pause_test.dart:95 and stop_controller_test.dart:244 flush with `Future<void>.delayed(Duration.zero)` → use a flush helper that completes the microtask queue explicitly (no timer), so the test does not depend on zero-delay ordering.
- **could** packages/party_host/test/night_stop_pause_test.dart:98 the no-hook test checks only the stage, not that the wait is `pacing.scoreboard` → assert the clock elapsed at the howTo move.

## Decisions to confirm

- `stopHook` (night_flow_controller.dart:129) is a public settable field, as the brief said; guideline §2 prefers constructor injection, and a late assignment can attach a hook mid-stop → owner or Claude to say which.
- Controller cases went into night_stop_pause_test.dart, not night_flow_controller_test.dart as the brief asked (w2e-report.md:10) → accepted under G9; confirm.
- `roundNumber` (stop_controller.dart:34) was added, and it is the sixth parameter (see the must above); the night must pass the real round number.
- A gated Build with enough Bolts returns `openedGate` and spends nothing (stop_controller.dart:192–195) and does not save either, so the pick gives the player nothing → as briefed ("changes nothing"); confirm with the owner.
- A hook that throws ends the stop silently (night_flow_controller.dart:339), the same issue as the must above.
- NightPaused is now legal at a scoreboard (night_flow.dart:288, 303); any phone view or caption that assumes a pause is in a round needs a check in w2m (night_captions.dart:20 prints "Round n paused").

## Could not check

- Tests-first: run.log:92–93 says both new test files fail on the old code; I did not re-run tests (read-only job), and the analyzer and format were not run.
- Whether `ChoiceRound` disposes its own timers on a normal close (choice_round.dart:198–204), which decides whether `_finish` needs to dispose the round.
- Whether the night wiring (job w2m) will call `StopController.pause`/`resume` rather than pausing the round directly; the must-level impact depends on it.
- Whether docs/architecture.md lists the night stages and needs the new scoreboard stop; not read.

## Commit message — a draft

Review wave 3 (w2a, w2e) findings for stop3a

Writes the review of the StopController and night stop-hook jobs
against the guidelines, review rules and their briefs. No code is
changed. Four must findings: unclosed changes stream, a swallowed
hook error, a real-time grace test, and a six-parameter constructor.
Six should findings and six could findings are listed in the report.

## Status row

stop3a wave3 review: w2a and w2e reviewed, verdict needs Claude (4 must, 6 should, 6 could); open: Claude to verify and fix the must and should items in the report.

## Delete

- none
