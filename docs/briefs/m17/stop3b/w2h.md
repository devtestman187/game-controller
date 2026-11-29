job: stop3b w2h — the night's pause also stops a puzzle round (board and present fuse) and resume restarts it
stop: no change to the Pausable widget or pause_menu.dart; no change to puzzle_game; no change to the choice round or the stop; puzzle_screen.dart gets a small hook only (it is 377 lines).
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/night/choice_round_pausable.dart (pattern) · packages/party_host/lib/src/night/night_flow_controller.dart:20-35 and 195-230 (NightPausable, addPausable, removePausable, pause, resume) · packages/party_host/lib/src/ui/puzzle_screen.dart:300-360 (Pausable builder, `paused` passed to PuzzlePlayView and PresentConfetti) · packages/party_host/test/night_stop_pause_test.dart (pause test pattern) · packages/puzzle_game/lib/src/present_rules.dart (FuseParams) · docs/code-health.md (search "puzzle" and "pausable") · plan: "Done when pausing the night stops the puzzle round and the present fuse and resume restarts them; the fuse test reads FuseParams (no hard-coded values)."
changes: PuzzleNightPause (new class, NightPausable) · puzzle_screen.dart registers it with nightFlowControllerProvider
model: sonnet
turns: 80
expected-min: 40
tests-first: exempt new class with no earlier behaviour; the new test file is written and run first
touch-target: exempt no layout change
do:
1 Tests first: NEW packages/party_host/test/puzzle_night_pause_test.dart. Mount PuzzleScreen the way puzzle_screen_test.dart does, inside a night whose NightFlowController is in the round stage. Cases: controller.pause() makes the round stand still (board time and the present fuse do not move over several pumps; read fuse and tick values through FuseParams, no hard-coded numbers); controller.resume() restarts them from where they stood; a round started while the night is already paused starts paused; leaving the screen removes the pausable (no later pause calls reach a disposed state).
2 NEW packages/party_host/lib/src/night/puzzle_night_pause.dart: `final class PuzzleNightPause extends ChangeNotifier implements NightPausable` with `bool get isPaused`, pause()/resume() that set it and notify; ctor takes the NightFlowController? (null = a night with none), adds itself, starts paused when controller.isPaused, and `detach()` removes itself.
3 puzzle_screen.dart: create it in initState from ref.read(nightFlowControllerProvider), listen with setState, detach/dispose in dispose, and pass `paused || _nightPause.isPaused` where the Pausable builder's `paused` goes to PuzzlePlayView and PresentConfetti. Keep the diff small.
4 Run dart analyze on the changed files and fix every info, warning and error. Then write the report.
allow: packages/party_host/lib/src/night/puzzle_night_pause.dart · packages/party_host/lib/src/ui/puzzle_screen.dart · packages/party_host/test/puzzle_night_pause_test.dart
check: format analyze
report: docs/briefs/m17/stop3b/w2h-report.md
