STOP 2026-12-01 10:35:42 docs/briefs/m17/guards1
cause: checks failed twice on the combined tree after g2
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 2, 480s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-102721/tools.log
        FAIL  tools/tests/run-affected-test.sh (19s)
          FAIL turn_cap accepts an over-cap job with result 0 and its report, with a WARN
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 09:47:19 phase: preflight
  2026-12-01 09:47:25 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 09:47:41 phase: worker (preflight took 22s)
  2026-12-01 09:47:41 skip g1 (already done)
  2026-12-01 09:47:42 skip g3 (already done)
  2026-12-01 09:47:57 phase: worker (worker took 16s)
  2026-12-01 09:47:58 skip f1 (already done)
  2026-12-01 09:47:58 skip f2 (already done)
  2026-12-01 09:48:13 phase: worker (worker took 16s)
  2026-12-01 09:48:14 skip f3 (already done)
  2026-12-01 09:48:29 phase: worker (worker took 16s)
  2026-12-01 09:48:30 skip f4 (already done)
  2026-12-01 09:48:45 phase: worker (worker took 16s)
  2026-12-01 09:48:46 start g2
  2026-12-01 10:18:55 g2 finished: result 0 (86 turns, 30 min) model claude-haiku-5-5, ladder 2, tokens in/read/write/out 92/7404686/219555/150313
  2026-12-01 10:18:55 phase: tests-first (worker took 1810s)
  2026-12-01 10:18:56 phase: check (tests-first took 1s)
  2026-12-01 10:18:57 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 10:27:18 checks failed; fetching packages and trying once more
  2026-12-01 10:35:42 STOPPED: checks failed twice on the combined tree after g2
