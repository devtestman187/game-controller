STOP 2026-11-30 17:33:10 docs/briefs/m17/remoteshop1a
cause: a touched lib file is over 380 lines and must be split: packages/party_host/lib/src/city/city_night.dart:1 (394 lines) packages/party_host/lib/src/ui/score_row.dart:1 (400 lines) ; nothing of this wave is committed
class: size
repair: split the lib file named in the cause to under 380 lines (docs/coding-guidelines.md G3), append "HAND-FIX <job>: ..." to run.log, restart.
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 17:25:22 HAND-FIX j5: size gates, score_row.dart 401->400 (comment line), city_night_test.dart 503->500 (compact decider), 8 lines changed
  2026-11-30 17:25:22 HAND-FIX-EVENT j5: 8 lines changed, class gate (size limit)
  2026-11-30 17:25:25 RUN_MAX_MIN=275 min (computed backstop of the jobs still to do)
  2026-11-30 17:25:25 start at ef4d5ca2 on m17
  2026-11-30 17:25:25 worker: claude
  2026-11-30 17:25:26 proc-sweep: ORPHAN 59740 flutter_tester 231976s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 17:25:26 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 17:25:26 removed the last stop's STOP.md
  2026-11-30 17:25:52 phase: preflight
  2026-11-30 17:25:59 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 17:26:15 phase: worker (preflight took 23s)
  2026-11-30 17:26:15 skip j1 (already done)
  2026-11-30 17:26:31 phase: worker (worker took 16s)
  2026-11-30 17:26:32 resume j2 (applied by hand, not committed yet)
  2026-11-30 17:26:32 resume j4 (applied by hand, not committed yet)
  2026-11-30 17:26:33 resume j5 (applied by hand, not committed yet)
  2026-11-30 17:26:33 phase: tests-first (worker took 2s)
  2026-11-30 17:27:08 phase: check (tests-first took 35s)
  2026-11-30 17:27:39 combined check: skips protocol metrics look tools (no job's change reaches them)
  2026-11-30 17:33:09 STOPPED: a touched lib file is over 380 lines and must be split: packages/party_host/lib/src/city/city_night.dart:1 (394 lines) packages/party_host/lib/src/ui/score_row.dart:1 (400 lines) ; nothing of this wave is committed
