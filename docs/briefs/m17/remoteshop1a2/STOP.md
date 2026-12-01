STOP 2026-12-01 02:05:18 docs/briefs/m17/remoteshop1a2
cause: jobs that failed or passed their limit (parked, not committed): k1 (their logs: docs/briefs/m17/remoteshop1a2/flash-<job>.log)
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  k1run.tmp
run.log (last 20 lines):
  2026-12-01 01:43:15 phase: tests-first (worker took 1210s)
  2026-12-01 01:44:31 tests-first ok: controller_app/test/client_keep_awake_test.dart fails on the old code
  2026-12-01 01:44:47 tests-first ok: packages/party_host/test/score_row_reason_render_test.dart fails on the old code
  2026-12-01 01:45:04 tests-first ok: packages/party_host/test/score_row_reason_test.dart fails on the old code
  2026-12-01 01:45:48 finding: debug leftovers after k6 k5: FAIL leftover packages/party_host/test/score_row_reason_test.dart:167:               debugPrint('$where row $i: overlap bar=$onBar total=$onTotal nextRow=$onNext');;
  2026-12-01 01:45:48 STOPPED: debug leftovers in the wave's added Dart lines (1 found; run tools/debug-leftovers.sh); nothing of this wave is committed
  RESULT: STOPPED: debug leftovers in the wave's added Dart lines (1 found; run tools/debug-leftovers.sh); nothing of this wave is committed
  2026-12-01 01:48:38 k5 committed by driver after the runner stopped on k6's debug leftover; combined check phone cached pass; k6 parked (shell refusal worked around)
  2026-12-01 01:49:23 RUN_MAX_MIN=75 min (computed backstop of the jobs still to do)
  2026-12-01 01:49:23 start at 701b6d26 on m17
  2026-12-01 01:49:23 worker: claude
  2026-12-01 01:49:24 proc-sweep: ORPHAN 59740 flutter_tester 262214s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-12-01 01:49:24 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-12-01 01:49:29 phase: preflight
  2026-12-01 01:49:35 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 01:49:50 phase: worker (preflight took 21s)
  2026-12-01 01:49:51 start k1
  2026-12-01 02:05:16 k1 finished: result 4 (112 turns, 15 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 142/6527542/128697/45483
  2026-12-01 02:05:16 job k1 used 112 turns, over its cap of 110 (parked, siblings continue)
  2026-12-01 02:05:17 STOPPED: jobs that failed or passed their limit (parked, not committed): k1 (their logs: docs/briefs/m17/remoteshop1a2/flash-<job>.log)
