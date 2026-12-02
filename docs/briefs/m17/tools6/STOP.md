STOP 2026-12-01 23:57:44 docs/briefs/m17/tools6
cause: checks failed twice on the combined tree after fx1 k12 k13
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 542s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-234825/tools.log
        FAIL  tools/tests/run-affected-test.sh (19s)
          FAIL a wave touching tools/check.sh runs every suite, the tools suite included, with one log line
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 542s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-234825/tools.log
        FAIL  tools/tests/run-affected-test.sh (19s)
          FAIL a wave touching tools/check.sh runs every suite, the tools suite included, with one log line
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 23:25:48 removed the last stop's STOP.md
  2026-12-01 23:26:13 phase: preflight
  2026-12-01 23:26:19 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 23:26:19 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-01 23:26:35 phase: worker (preflight took 22s)
  2026-12-01 23:26:35 skip k10a (already done)
  2026-12-01 23:26:36 skip k10b (already done)
  2026-12-01 23:26:36 skip k11 (already done)
  2026-12-01 23:26:51 phase: worker (worker took 16s)
  2026-12-01 23:26:52 start k12
  2026-12-01 23:27:18 start k13
  2026-12-01 23:27:43 start fx1
  2026-12-01 23:29:42 fx1 finished: result 0 (12 turns, 1 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 16/152561/19149/8103
  2026-12-01 23:34:06 k12 finished: result 0 (33 turns, 7 min) model claude-haiku-5-5, ladder 2, tokens in/read/write/out 46/1598626/91340/50475
  2026-12-01 23:38:39 k13 finished: result 0 (33 turns, 11 min) model claude-haiku-5-5, ladder 2, tokens in/read/write/out 52/1479958/79311/45177
  2026-12-01 23:38:41 phase: tests-first (worker took 710s)
  2026-12-01 23:38:42 phase: check (tests-first took 1s)
  2026-12-01 23:38:43 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 23:48:22 checks failed; fetching packages and trying once more
  2026-12-01 23:57:44 STOPPED: checks failed twice on the combined tree after fx1 k12 k13
