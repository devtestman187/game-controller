STOP 2026-12-01 11:22:11 docs/briefs/m17/guards1
cause: checks failed twice on the combined tree after g2
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 2, 510s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-111323/tools.log
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 10:37:40 phase: preflight
  2026-12-01 10:37:47 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 10:38:02 phase: worker (preflight took 22s)
  2026-12-01 10:38:03 skip g1 (already done)
  2026-12-01 10:38:03 skip g3 (already done)
  2026-12-01 10:38:19 phase: worker (worker took 17s)
  2026-12-01 10:38:19 skip f1 (already done)
  2026-12-01 10:38:20 skip f2 (already done)
  2026-12-01 10:38:35 phase: worker (worker took 16s)
  2026-12-01 10:38:35 skip f3 (already done)
  2026-12-01 10:38:51 phase: worker (worker took 16s)
  2026-12-01 10:38:51 skip f4 (already done)
  2026-12-01 10:39:07 phase: worker (worker took 16s)
  2026-12-01 10:39:08 start g2
  2026-12-01 11:04:46 g2 finished: result 0 (84 turns, 25 min) model claude-sonnet-5-5, ladder 3, tokens in/read/write/out 98/4766364/144765/60308
  2026-12-01 11:04:46 phase: tests-first (worker took 1539s)
  2026-12-01 11:04:47 phase: check (tests-first took 1s)
  2026-12-01 11:04:49 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 11:13:20 checks failed; fetching packages and trying once more
  2026-12-01 11:22:10 STOPPED: checks failed twice on the combined tree after g2
