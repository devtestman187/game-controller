STOP 2026-12-01 08:33:24 docs/briefs/m17/guards1
cause: checks failed twice on the combined tree after f4
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 2, 504s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-082437/tools.log
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 07:55:26 removed the last stop's STOP.md
  2026-12-01 07:55:36 phase: preflight
  2026-12-01 07:55:42 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 07:55:58 phase: worker (preflight took 22s)
  2026-12-01 07:55:58 skip g1 (already done)
  2026-12-01 07:55:59 skip g3 (already done)
  2026-12-01 07:56:14 phase: worker (worker took 16s)
  2026-12-01 07:56:15 skip f1 (already done)
  2026-12-01 07:56:15 skip f2 (already done)
  2026-12-01 07:56:30 phase: worker (worker took 16s)
  2026-12-01 07:56:31 skip f3 (already done)
  2026-12-01 07:56:46 phase: worker (worker took 16s)
  2026-12-01 07:56:47 start f4
  2026-12-01 08:15:44 f4 finished: result 0 (2 turns, 0 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 6/136404/3343/607
  2026-12-01 08:15:44 WARN: f4 logged 2 turns, 0 min but ran 18 min wall: a resumed session's usage row covers its last resume only, its real turns are unknown
  2026-12-01 08:15:45 phase: tests-first (worker took 1139s)
  2026-12-01 08:15:46 phase: check (tests-first took 1s)
  2026-12-01 08:15:52 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 08:24:35 checks failed; fetching packages and trying once more
  2026-12-01 08:33:23 STOPPED: checks failed twice on the combined tree after f4
