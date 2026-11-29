STOP 2026-11-29 12:01:54 docs/briefs/m17/map3fix
cause: checks failed twice on the combined tree after f4 f1
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 129s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-115925/host.log
        11:59:56.689 [host] Best times: FormatException: Unexpected character (at character 1)
        11:59:56.703 [host] Best times: FormatException: Unexpected character (at character 1)
        00:16 +246 -1: E:/AI/game-controller-m17/packages/party_host/test/city/art/city_overlay_painter_test.dart: CityOverlayPainter in the menu look at Size(960.0, 540.0) phone:false shows the 4 district names and the Centre Plaza, phone:true only the Plaza [E]
          Expected: <1>
            Actual: <5>
        Expected: <1>
  (+5 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 11:49:46 RUN_MAX_MIN=219 min (computed backstop of the jobs still to do)
  2026-11-29 11:49:46 start at d285b258 on m17
  2026-11-29 11:49:46 worker: claude
  2026-11-29 11:49:47 proc-sweep: ORPHAN 59740 flutter_tester 125437s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 11:49:47 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 11:49:47 run-base d285b258290568a6027e4c1a7d8c4a8bb8915079
  2026-11-29 11:50:05 phase: preflight
  2026-11-29 11:50:12 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 11:50:33 phase: worker (preflight took 28s)
  2026-11-29 11:50:34 start f1
  2026-11-29 11:50:59 start f4
  2026-11-29 11:54:48 f4 finished: result 0 (20 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 34/417859/24651/11966
  2026-11-29 11:55:24 f1 finished: result 0 (41 turns, 4 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 50/647906/38043/9930
  2026-11-29 11:55:25 phase: tests-first (worker took 292s)
  2026-11-29 11:55:28 phase: check (tests-first took 3s)
  2026-11-29 11:55:39 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 11:59:23 checks failed; fetching packages and trying once more
  2026-11-29 12:01:54 STOPPED: checks failed twice on the combined tree after f4 f1
