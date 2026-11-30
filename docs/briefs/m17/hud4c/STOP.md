STOP 2026-11-30 04:49:45 docs/briefs/m17/hud4c
cause: checks failed twice on the combined tree after m a
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 146s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261130-044700/host.log
        04:47:36.565 [host] Best times: FormatException: Unexpected character (at character 1)
        04:47:36.578 [host] Best times: FormatException: Unexpected character (at character 1)
        00:18 +221 -1: E:/AI/game-controller-m17/packages/party_host/test/city/art/city_marks_test.dart: the phone frame: the Plaza name pill starts right of the legend card, which ends at x 518 units [E]
          Expected: a value greater than or equal to <383.0>
            Actual: <335.4>
             Which: is not a value greater than or equal to <383.0>
        02:17 +2280 ~104 -1: Some tests failed.
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 04:34:30 RUN_MAX_MIN=75 min (computed backstop of the jobs still to do)
  2026-11-30 04:34:30 start at a4e33ef9 on m17
  2026-11-30 04:34:30 worker: claude
  2026-11-30 04:34:31 proc-sweep: ORPHAN 59740 flutter_tester 185721s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 04:34:31 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 04:34:31 run-base a4e33ef97a443ac9204219d908f65eaec09ae656
  2026-11-30 04:34:36 phase: preflight
  2026-11-30 04:34:43 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 04:34:58 phase: worker (preflight took 22s)
  2026-11-30 04:34:59 start a
  2026-11-30 04:35:24 start m
  2026-11-30 04:39:31 m finished: result 0 (19 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 30/401874/32486/12923
  2026-11-30 04:40:54 a finished: result 0 (44 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 46/988481/70654/33635
  2026-11-30 04:40:55 phase: tests-first (worker took 357s)
  2026-11-30 04:42:12 tests-first ok: packages/party_host/test/city/city_hud_test.dart fails on the old code
  2026-11-30 04:42:53 phase: check (tests-first took 118s)
  2026-11-30 04:43:05 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 04:46:57 checks failed; fetching packages and trying once more
  2026-11-30 04:49:44 STOPPED: checks failed twice on the combined tree after m a
