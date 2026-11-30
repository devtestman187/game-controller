STOP 2026-11-30 17:20:11 docs/briefs/m17/remoteshop1a
cause: checks failed twice on the combined tree after j2 j4 j5
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 448s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261130-171109/tools.log
        FAIL  tools/tests/symbols-guard-test.sh (2s)
          FAIL 10 iOS TestFlight block: groups, ios symbols, Sentry upload step fails the build
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 16:48:07 start at 33a92f19 on m17
  2026-11-30 16:48:07 worker: claude
  2026-11-30 16:48:08 proc-sweep: ORPHAN 59740 flutter_tester 229738s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 16:48:08 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 16:48:08 removed the last stop's STOP.md
  2026-11-30 16:48:31 phase: preflight
  2026-11-30 16:48:37 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 16:48:53 phase: worker (preflight took 22s)
  2026-11-30 16:48:53 skip j1 (already done)
  2026-11-30 16:49:09 phase: worker (worker took 16s)
  2026-11-30 16:49:09 resume j2 (applied by hand, not committed yet)
  2026-11-30 16:49:10 resume j4 (applied by hand, not committed yet)
  2026-11-30 16:49:11 start j5
  2026-11-30 16:58:16 j5 finished: result 0 (98 turns, 8 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 100/3303679/82180/31142
  2026-11-30 16:59:29 WARN: job j5 used 98 turns, over its cap of 80 (its own checks passed; accepted)
  2026-11-30 16:59:29 phase: tests-first (worker took 620s)
  2026-11-30 17:00:05 phase: check (tests-first took 36s)
  2026-11-30 17:00:33 combined check: skips protocol metrics look (no job's change reaches them)
  2026-11-30 17:11:04 checks failed; fetching packages and trying once more
  2026-11-30 17:20:10 STOPPED: checks failed twice on the combined tree after j2 j4 j5
