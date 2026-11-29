STOP 2026-11-29 15:05:25 docs/briefs/m17/map3fix3
cause: the base does not compile: FAIL format (exit 65, 3s) log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-150514/format.log (log .dart_tool/run-jobs/docs_briefs_m17_map3fix3/run-base-check.log); no job of wave 1 was started
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 126s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-150031/host.log
        15:01:02.497 [host] Best times: FormatException: Unexpected character (at character 1)
        15:01:02.510 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: true
          Actual: <false>
        00:17 +270 ~1 -1: E:/AI/game-controller-m17/packages/party_host/test/city/art/city_overlay_painter_test.dart: the Centre Plaza pill on the phone host frame a token standing under the pill is painted over it [E]
          Test failed. See exception logs above.
        01:58 +2139 ~105 -1: Some tests failed.
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 15:02:54 STOPPED: checks failed twice on the combined tree after badge1 plaza1
  RESULT: STOPPED: checks failed twice on the combined tree after badge1 plaza1
  2026-11-29 15:03:56 RUN_MAX_MIN=188 min (computed backstop of the jobs still to do)
  2026-11-29 15:03:56 start at 292f1329 on m17
  2026-11-29 15:03:56 worker: claude
  2026-11-29 15:03:57 proc-sweep: ORPHAN 59740 flutter_tester 137087s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 15:03:57 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 15:04:06 phase: preflight
  2026-11-29 15:04:13 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 15:04:28 STOPPED: the base does not compile: FAIL  analyze     (exit 1, 9s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-150413/analyze.log (log .dart_tool/run-jobs/docs_briefs_m17_map3fix3/run-base-check.log); no job of wave 1 was started
  RESULT: STOPPED: the base does not compile: FAIL  analyze     (exit 1, 9s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-150413/analyze.log (log .dart_tool/run-jobs/docs_briefs_m17_map3fix3/run-base-check.log); no job of wave 1 was started
  2026-11-29 15:04:54 RUN_MAX_MIN=188 min (computed backstop of the jobs still to do)
  2026-11-29 15:04:55 start at aaa20d02 on m17
  2026-11-29 15:04:55 worker: claude
  2026-11-29 15:04:56 proc-sweep: ORPHAN 59740 flutter_tester 137146s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 15:04:56 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 15:04:56 removed the last stop's STOP.md
  2026-11-29 15:05:07 phase: preflight
  2026-11-29 15:05:14 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 15:05:24 STOPPED: the base does not compile: FAIL  format      (exit 65, 3s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-150514/format.log (log .dart_tool/run-jobs/docs_briefs_m17_map3fix3/run-base-check.log); no job of wave 1 was started
