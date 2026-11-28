# w2e report

## Files changed
- packages/party_host/lib/src/night/night_flow.dart: NightPaused/NightResumed legal in round and scoreboard stage (`_canPause`).
- packages/party_host/lib/src/night/night_flow_controller.dart (374 lines): `stopHook`, `isStopActive`, `_stop`, `_stopEnded`, `_afterStop`; pause() refuses a scoreboard with no stop; resume() moves on a held stop; startNow ignored during a stop.
- packages/party_host/test/night_flow_test.dart: line 98 flipped (scoreboard resume needs pause), new scoreboard pause test.
- packages/party_host/test/night_stop_pause_test.dart (new): fake-clock stop cases, incl. a real ChoiceRound with ChoiceRoundPausable.

## Notes
- Controller cases went in the new file (G9: new tests in a new file), not night_flow_controller_test.dart.
- The last-round path used to wait pacing.scoreboard again after the stop; `_afterStop` now emits the ceremony directly, so the total wait is unchanged without a hook.
- A hook that throws (sync or async) ends the stop; there is no LogSink in the controller, so nothing is logged.
- Computed values: 2-round night, hook asked (1,false); 1-round night asked with last=true; 3-round night used where the next card is not the doubled last round.
- The ChoiceRound test checks isPaused only (not time left), as the API exposes no time-left getter; the clock moves 5000 ms during the hold.

## Questions
1. Should a throwing hook be logged? Needs a LogSink injected into the controller.

## Commit message
Run a stop between a scoreboard and the next card, pausable

NightFlowController.stopHook runs after the scoreboard wait and holds the
night until its future completes. The night pause now works during a stop,
freezes the pausables and, if the stop ends while paused, moves on at
resume. NightFlow accepts pause and resume in the scoreboard stage.

## Status row
w2e: stop hook and night pause at the scoreboard done in NightFlowController; open: wiring a screen/provider to stopHook (w2a, w2m).

## Delete
- none
