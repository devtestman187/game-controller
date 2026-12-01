STOP 2026-12-01 12:22:38 docs/briefs/m17/guards1
cause: a wave has more than 3 jobs: x1 g2a g2b g2c
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 2, 510s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-111323/tools.log
files outside allow (flash log):
  none found
run.log (last 20 lines):
  RESULT: STOPPED: checks failed twice on the combined tree after g2
  2026-12-01 12:20:39 RUN_MAX_MIN=119 min (computed backstop of the jobs still to do)
  2026-12-01 12:20:40 start at e6e0249b on m17
  2026-12-01 12:20:40 worker: claude
  2026-12-01 12:20:41 proc-sweep: ORPHAN 59740 flutter_tester 300091s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-12-01 12:20:41 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-12-01 12:20:41 removed the last stop's STOP.md
  2026-12-01 12:20:55 phase: preflight
  2026-12-01 12:21:02 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 12:21:22 phase: worker (preflight took 27s)
  2026-12-01 12:21:23 skip g1 (already done)
  2026-12-01 12:21:24 skip g3 (already done)
  2026-12-01 12:21:44 phase: worker (worker took 22s)
  2026-12-01 12:21:45 skip f1 (already done)
  2026-12-01 12:21:46 skip f2 (already done)
  2026-12-01 12:22:06 phase: worker (worker took 22s)
  2026-12-01 12:22:07 skip f3 (already done)
  2026-12-01 12:22:22 phase: worker (worker took 16s)
  2026-12-01 12:22:23 skip f4 (already done)
  2026-12-01 12:22:38 STOPPED: a wave has more than 3 jobs: x1 g2a g2b g2c
