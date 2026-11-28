STOP 2026-11-28 12:31:01 docs/briefs/m17/cityhost1
cause: checks failed twice on the combined tree after p2
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 114s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261128-122847/host.log
        12:29:18.227 [host] Best times: FormatException: Unexpected character (at character 1)
        12:29:18.243 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: ['Symbol("drawImage")']
          Actual: ['Symbol("drawImageRect")']
           Which: at location [0] is 'Symbol("drawImageRect")' instead of 'Symbol("drawImage")'
        00:15 +178 -1: E:/AI/game-controller-m17/packages/party_host/test/city/art/city_frame_test.dart: frame budget a cached CityPainter frame at 1920x1080 is one drawImage and nothing else [E]
  (+8 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-28 12:04:27 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-28 12:04:43 phase: worker (preflight took 22s)
  2026-11-28 12:04:43 start p1
  2026-11-28 12:09:55 p1 finished: result 0 (24 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 28/552162/49938/30038
  2026-11-28 12:09:55 phase: tests-first (worker took 312s)
  2026-11-28 12:11:11 tests-first ok: packages/party_host/test/city/art/city_map_view_scale_test.dart fails on the old code
  2026-11-28 12:11:26 phase: check (tests-first took 91s)
  2026-11-28 12:11:31 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 12:14:49 phase: apply (check took 203s)
  2026-11-28 12:14:50 committed p1: 9f308d03 city map: chip and token floors in real dp via the frame scale
  2026-11-28 12:14:51 phase: review (apply took 2s)
  2026-11-28 12:15:07 phase: worker (review took 16s)
  2026-11-28 12:15:08 start p2
  2026-11-28 12:23:42 p2 finished: result 0 (40 turns, 8 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 42/815197/58159/20357
  2026-11-28 12:23:43 phase: tests-first (worker took 516s)
  2026-11-28 12:24:57 tests-first ok: packages/party_host/test/city/art/city_static_cache_ratio_test.dart fails on the old code
  2026-11-28 12:25:22 phase: check (tests-first took 99s)
  2026-11-28 12:25:28 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-28 12:28:44 checks failed; fetching packages and trying once more
  2026-11-28 12:31:00 STOPPED: checks failed twice on the combined tree after p2
