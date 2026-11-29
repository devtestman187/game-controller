STOP 2026-11-29 12:26:26 docs/briefs/m17/map3fix
cause: checks failed twice on the combined tree after f6 f5
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 133s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-122351/host.log
        12:24:28.002 [host] Best times: FormatException: Unexpected character (at character 1)
        12:24:28.015 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: empty
          Actual: [
        00:16 +176 -1: E:/AI/game-controller-m17/packages/party_host/test/city/art/city_gate_test.dart: the gate pill and tail clear every token head on any road or lane tile, and the Plaza name, on every road tile and frame [E]
          Test failed. See exception logs above.
        02:05 +2105 ~104 -1: Some tests failed.
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 12:09:00 f2 finished: result 0 (28 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 34/681043/49433/24399
  2026-11-29 12:09:01 phase: tests-first (worker took 273s)
  2026-11-29 12:10:09 tests-first: packages/party_host/test/city/art/city_token_tile_test.dart passes on the old code, exempt by its brief
  2026-11-29 12:10:21 phase: check (tests-first took 80s)
  2026-11-29 12:10:30 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 12:14:15 phase: apply (check took 234s)
  2026-11-29 12:14:17 committed f3: 543add58 none (no change)
  2026-11-29 12:14:18 committed f2: 8cf24b86 map3fix f2: stand render tokens on the last built tile
  2026-11-29 12:14:19 phase: review (apply took 4s)
  2026-11-29 12:14:20 reviewed wave1: 5 finding(s)
  2026-11-29 12:14:41 phase: worker (review took 22s)
  2026-11-29 12:14:41 start f5
  2026-11-29 12:16:54 start f6
  2026-11-29 12:18:51 f6 finished: result 0 (16 turns, 1 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 24/319308/39165/12257
  2026-11-29 12:19:28 f5 finished: result 0 (32 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 36/675041/42235/13527
  2026-11-29 12:19:28 phase: tests-first (worker took 287s)
  2026-11-29 12:19:35 phase: check (tests-first took 7s)
  2026-11-29 12:19:44 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 12:23:47 checks failed; fetching packages and trying once more
  2026-11-29 12:26:25 STOPPED: checks failed twice on the combined tree after f6 f5
