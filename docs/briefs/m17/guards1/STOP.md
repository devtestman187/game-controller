STOP 2026-12-01 06:22:39 docs/briefs/m17/guards1
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 05:55:13 worker: claude
  2026-12-01 05:55:14 proc-sweep: ORPHAN 59740 flutter_tester 276964s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-12-01 05:55:15 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-12-01 05:55:15 run-base cbf0e61206074eb84b3910fa42d16e13b35a1e2e
  2026-12-01 05:55:24 phase: preflight
  2026-12-01 05:55:32 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 05:55:52 phase: worker (preflight took 28s)
  2026-12-01 05:55:53 start g1
  2026-12-01 05:56:18 start g3
  2026-12-01 06:03:32 g3 finished: result 0 (33 turns, 7 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 40/1060986/69187/52009
  2026-12-01 06:13:58 g1 finished: result 0 (56 turns, 17 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 74/4587541/201456/169370
  2026-12-01 06:13:58 phase: tests-first (worker took 1086s)
  2026-12-01 06:14:29 phase: check (tests-first took 31s)
  2026-12-01 06:14:32 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 06:22:34 phase: apply (check took 485s)
  2026-12-01 06:22:34 finding: g3's report has no Summary block in its first 40 lines
  2026-12-01 06:22:36 committed g3: 4e19803a brief-check: FAIL a worker do: line that asks for a banned thing
  2026-12-01 06:22:37 committed g1: 86af1e5b guards1 g1: tools/refusals.dart classes refused tool calls
  2026-12-01 06:22:38 phase: review (apply took 4s)
  2026-12-01 06:22:39 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
