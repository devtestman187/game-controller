STOP 2026-11-30 15:51:08 docs/briefs/m17/remoteshop1a
cause: a touched lib file is over 380 lines and must be split: packages/party_host/lib/src/ui/puzzle_screen.dart:1 (381 lines) ; nothing of this wave is committed
class: size
repair: split the lib file named in the cause to under 380 lines (docs/coding-guidelines.md G3), append "HAND-FIX <job>: ..." to run.log, restart.
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 15:27:10 RUN_MAX_MIN=275 min (computed backstop of the jobs still to do)
  2026-11-30 15:27:10 start at af0dee33 on m17
  2026-11-30 15:27:10 worker: claude
  2026-11-30 15:27:12 proc-sweep: ORPHAN 59740 flutter_tester 224881s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 15:27:12 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 15:27:12 run-base af0dee33444e9447555db93c2e2361473761c0ce
  2026-11-30 15:27:44 phase: preflight
  2026-11-30 15:27:51 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 15:29:08 phase: worker (preflight took 84s)
  2026-11-30 15:29:08 start j1
  2026-11-30 15:42:28 j1 finished: result 0 (111 turns, 13 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 126/4433257/116273/39459
  2026-11-30 15:43:40 WARN: job j1 used 111 turns, over its cap of 80 (its own checks passed; accepted)
  2026-11-30 15:43:40 phase: tests-first (worker took 872s)
  2026-11-30 15:45:07 tests-first ok: packages/party_host/test/night_start_replace_test.dart fails on the old code
  2026-11-30 15:45:38 phase: check (tests-first took 118s)
  2026-11-30 15:45:53 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 15:51:08 STOPPED: a touched lib file is over 380 lines and must be split: packages/party_host/lib/src/ui/puzzle_screen.dart:1 (381 lines) ; nothing of this wave is committed
