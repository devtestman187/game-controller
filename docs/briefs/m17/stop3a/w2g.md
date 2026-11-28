job: stop3a w2g — fix wave 3 review of StopController: close the stream, five constructor parameters, pause start recorded by pause(), tests on a fake clock
stop: no change to the stop's rules, cards, reveal or payouts; no screen; only the StopController file and its tests (wave3-review-report.md must findings, plus secondsLeft and the missing cases).
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/stop_controller.dart (whole file) · packages/party_host/test/city/stop_controller_test.dart (whole file) · packages/party_host/lib/src/choices/choice_round.dart (grep: timer, isPaused, pause, resume, outcomes) · packages/party_host/test/choice_round_pausable_test.dart:1-60 (fake clock style)
changes: StopController constructor (roundFor, nowMs, onRound fold into one value object StopRounds; night, seatIds, roundNumber stay) · StopController.changes (closed) · StopController.secondsLeft
model: sonnet
turns: 80
expected-min: 45
do:
1 Tests first in stop_controller_test.dart, run them: (a) after a normal finish and after cancel() the `changes` stream is done (a listener's onDone fires); (b) the grace case runs under fake_async, no real timer and no Stopwatch poll; (c) the round closes at stopDuration (fake_async, drive the clock); (d) every seat absent: one reveal per seat, byDefault, no round built; (e) pause() then resume() leaves secondsLeft where it was, with no read between them.
2 stop_controller.dart: `_finish` closes `_changes` after its last add and cancel() closes it whatever the state; the constructor takes night, seatIds, roundNumber and one value object `StopRounds({required roundFor, required nowMs, onRound})` (5 parameters at most); pause() records the pause start itself, secondsLeft no longer starts a pause lazily (`??=` gone).
3 Update every caller (grep lib and test for `StopController(`). Delete the unused `graceMs` of the test rig. Run dart analyze on the changed files and fix every info, warning and error.
allow: packages/party_host/lib/src/city/stop_controller.dart · packages/party_host/test/city/stop_controller_test.dart · packages/party_host/test/night_stop_pause_test.dart
check: format analyze
report: docs/briefs/m17/stop3a/w2g-report.md
