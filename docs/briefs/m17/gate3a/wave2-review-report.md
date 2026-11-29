# wave2 review (g3p2)

## Summary

Verdict: small fixes
Counts: must 1 · should 2 · could 2
1. must: seven new "no pick" and guard tests in stop_gate_test.dart pass on the old code, so they prove nothing about the new rule (lines 146, 156, 163, 171, 178, 201, 245).
2. should: the StopController class doc (stop_controller.dart:1-3) still says the stop is one round where every seat picks Build or Save.
3. should: the test "no pick before the time is up" (stop_gate_test.dart:136) never times out; it closes the round by hand, so the brief's timeout case is untested.

## Findings

- **must** packages/party_host/test/city/stop_gate_test.dart:146 the old-app test, and the same pattern at :156 (round 2), :163 (gate placed), :171 (kids), :178 (tie), :201 (cancel) and :245 (short of Bolts), assert only that the build round starts with all seats and no gate; the old code does exactly that, so each passes without the change → add a positive control to each (the same rig with the guard lifted starts the gatePickTitle round, and the guard test asserts that round's absence), so it fails on the old code.
- **should** packages/party_host/lib/src/city/stop_controller.dart:1 the library doc still says "a single choice round where every present player picks Build or Save at once", which is no longer the whole stop → name the gate pick round that comes first for the sole winner.
- **should** packages/party_host/test/city/stop_gate_test.dart:136 the test is named "no pick before the time is up" but calls `_pickAndClose(rig, null)` (line 139), which closes the round at once; the brief's timeout case never runs a timeout → use fakeAsync to elapse gatePickDuration, or rename the test to say the round is closed with no pick.
- **could** packages/party_host/lib/src/city/stop_controller.dart:159 `_pausedAtMs` (set at :191) is not cleared when a pick closes; `_startBuildRound` keeps it, so if a paused pick were ever closed, `secondsLeft` (:106) would stay frozen on the build round → set `_pausedAtMs = null` in `_endGatePick`. Nothing in the repo closes a paused round today (only night_vote.dart:59 calls `close()`, and `pause` cancels the timer), so this is latent.
- **could** packages/party_host/lib/src/city/stop_controller.dart:31 the `StopRounds` constructor doc lists the parameters but not `nameOf` (:54-55 has its own doc) → add "[nameOf] names a gate card's rival".
- **could** packages/party_host/test/city/stop_gate_test.dart:194 and :198 the bare `1000` in `_pauseAtMs ~/ 1000` → use `Duration.millisecondsPerSecond`, as stop_controller.dart:108 does.

## Decisions to confirm

- stop_controller.dart:177-179 a gate is placed on a rival's road even when that rival is away at the stop, because `gateRivals` (gate_round.dart:33) reads `night.playerIds`, not the present seats; confirm an away player may be gated.
- stop_controller.dart:131-137 the pick round starts only when the winner is present and `listsChoices` holds; an absent or old-app winner gets no pick and no gate, as the owner's Q-G asked.
- stop_controller_test.dart:252 the existing "Open gate" test was rewritten to the new rule (bolts spent, gate open, no tile). The report lists it, but not as a decision.
- stop_controller.dart:172-185 the timeout is "closed with no pick" (decided in the report, not by a fake clock); see the should finding on stop_gate_test.dart:136.
- stop_controller.dart:85 and :130 `_present` is kept as a field so the build round can start after the pick; listed in the report.

## Could not check

- Whether the new tests were written and failing before the code (tests-first): run.log has start, finish and commit lines only, no test output.
- Whether `tools/mine.sh` (95 tests, analyze clean) passes: I did not run tests (read-only job); the claim rests on run.log.
- The host-phone panel (city_stop_panel.dart:78) re-reads `controller.round` on a `Timer.periodic` tick (:42), so it should pick up the build round within a tick; not tested, and `controller.changes` is not fired when the round is swapped.
- Whether `ChoiceRound.start()` emits on its changes stream, and whether `night.board.placeGate` can throw inside `_endGatePick`: not read in full.
- A dropped link during the pick round: not tested by the job and not judged here.
- docs/briefs/m17/gate3a/run-findings.md does not exist, so no run-findings entries were checked.

## Commit message

review: wave2 review of gate3a g3p2 (report only)

Reads the g3p2 change against the coding guidelines, the review rules and
its brief. Writes findings only: no code or other document changed.
Findings: seven guard tests in stop_gate_test.dart pass on the old code;
the StopController doc and the timeout test name are out of date.

## Status row

wave2 review of g3p2: report written, verdict small fixes (1 must, 2 should, 3 could); open: the guard tests, the StopController doc, the timeout test, and the latent _pausedAtMs reset, all for Claude to confirm.

## Delete

- none
