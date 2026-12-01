STOP 2026-12-01 09:46:27 docs/briefs/m17/guards1
cause: checks failed twice on the combined tree after g2
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 2, 509s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-093739/tools.log
        FAIL  tools/tests/run-jobs-split-test.sh (11s)
          FAIL the sizes hold (runner 380 <= 380, wave 266, steps 249 and review 174 < 250)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 08:56:06 phase: preflight
  2026-12-01 08:56:12 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 08:57:29 phase: worker (preflight took 83s)
  2026-12-01 08:57:29 skip g1 (already done)
  2026-12-01 08:57:30 skip g3 (already done)
  2026-12-01 08:57:45 phase: worker (worker took 16s)
  2026-12-01 08:57:46 skip f1 (already done)
  2026-12-01 08:57:46 skip f2 (already done)
  2026-12-01 08:58:01 phase: worker (worker took 16s)
  2026-12-01 08:58:02 skip f3 (already done)
  2026-12-01 08:58:17 phase: worker (worker took 16s)
  2026-12-01 08:58:18 skip f4 (already done)
  2026-12-01 08:58:33 phase: worker (worker took 16s)
  2026-12-01 08:58:34 start g2
  2026-12-01 09:28:08 g2 finished: result 0 (91 turns, 29 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 92/6569322/199861/135117
  2026-12-01 09:28:09 phase: tests-first (worker took 1776s)
  2026-12-01 09:28:09 phase: check (tests-first took 0s)
  2026-12-01 09:28:11 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 09:37:34 checks failed; fetching packages and trying once more
  2026-12-01 09:46:27 STOPPED: checks failed twice on the combined tree after g2
