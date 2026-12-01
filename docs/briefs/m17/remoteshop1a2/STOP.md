STOP 2026-12-01 01:45:48 docs/briefs/m17/remoteshop1a2
cause: debug leftovers in the wave's added Dart lines (1 found; run tools/debug-leftovers.sh); nothing of this wave is committed
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  RESULT: STOPPED: jobs that failed or passed their limit (parked, not committed): k2 (their logs: docs/briefs/m17/remoteshop1a2/flash-<job>.log)
  2026-12-01 01:22:32 RUN_MAX_MIN=169 min (computed backstop of the jobs still to do)
  2026-12-01 01:22:32 start at d2f05366 on m17
  2026-12-01 01:22:32 worker: claude
  2026-12-01 01:22:33 proc-sweep: ORPHAN 59740 flutter_tester 260603s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-12-01 01:22:33 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-12-01 01:22:43 phase: preflight
  2026-12-01 01:22:50 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 01:23:05 phase: worker (preflight took 22s)
  2026-12-01 01:23:06 start k6
  2026-12-01 01:23:32 start k5
  2026-12-01 01:32:52 k6 finished: result 0 (65 turns, 9 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 94/3089706/90658/30674
  2026-12-01 01:40:55 k5 finished: result 0 (76 turns, 14 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 114/4143950/102158/62019
  2026-12-01 01:43:14 WARN: job k5 used 76 turns, over its cap of 60 (its own checks passed; accepted)
  2026-12-01 01:43:15 phase: tests-first (worker took 1210s)
  2026-12-01 01:44:31 tests-first ok: controller_app/test/client_keep_awake_test.dart fails on the old code
  2026-12-01 01:44:47 tests-first ok: packages/party_host/test/score_row_reason_render_test.dart fails on the old code
  2026-12-01 01:45:04 tests-first ok: packages/party_host/test/score_row_reason_test.dart fails on the old code
  2026-12-01 01:45:48 finding: debug leftovers after k6 k5: FAIL leftover packages/party_host/test/score_row_reason_test.dart:167:               debugPrint('$where row $i: overlap bar=$onBar total=$onTotal nextRow=$onNext');;
  2026-12-01 01:45:48 STOPPED: debug leftovers in the wave's added Dart lines (1 found; run tools/debug-leftovers.sh); nothing of this wave is committed
