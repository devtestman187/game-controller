STOP 2026-11-29 22:50:46 docs/briefs/m17/flow4b
cause: checks failed twice on the combined tree after s5 f1 s4
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 135s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-224811/host.log
        22:48:43.722 [host] Best times: FormatException: Unexpected character (at character 1)
        22:48:43.737 [host] Best times: FormatException: Unexpected character (at character 1)
        00:21 +525 -1: E:/AI/game-controller-m17/packages/party_host/test/city/city_stop_mount_test.dart: a stop after a scoreboard builds the picks, saves the night, shows the reveal and goes idle [E]
          Expected: Duration:<0:00:03.900000>
            Actual: Duration:<0:00:03.000000>
        02:07 +2258 ~104 -1: Some tests failed.
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 22:29:26 removed the last stop's STOP.md
  2026-11-29 22:29:41 phase: preflight
  2026-11-29 22:29:47 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 22:30:02 phase: worker (preflight took 21s)
  2026-11-29 22:30:03 skip s1 (already done)
  2026-11-29 22:30:03 skip s2 (already done)
  2026-11-29 22:30:04 skip s3 (already done)
  2026-11-29 22:30:19 phase: worker (worker took 17s)
  2026-11-29 22:30:20 start s4
  2026-11-29 22:30:45 start s5
  2026-11-29 22:38:25 start f1
  2026-11-29 22:38:26 s5 finished: result 0 (43 turns, 7 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 62/1073633/39863/16498
  2026-11-29 22:41:52 f1 finished: result 0 (17 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 26/372952/29664/11484
  2026-11-29 22:42:08 s4 finished: result 0 (78 turns, 11 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 84/2405199/75072/32039
  2026-11-29 22:42:08 phase: tests-first (worker took 709s)
  2026-11-29 22:43:23 tests-first ok: packages/party_host/test/city/stop_reveal_map_test.dart fails on the old code
  2026-11-29 22:43:56 phase: check (tests-first took 108s)
  2026-11-29 22:44:16 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 22:48:09 checks failed; fetching packages and trying once more
  2026-11-29 22:50:45 STOPPED: checks failed twice on the combined tree after s5 f1 s4
