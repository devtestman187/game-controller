STOP 2026-12-01 23:23:11 docs/briefs/m17/tools6
cause: checks failed twice on the combined tree after fx1 k12 k13
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 562s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-231332/tools.log
        FAIL  tools/tests/run-affected-test.sh (19s)
          FAIL a wave touching tools/check.sh runs every suite, the tools suite included, with one log line
        FAIL  tools/tests/run-tune2-test.sh (1s)
          FAIL leftovers-dirty: got '1' want '7'
          FAIL leftovers-finding-names-line: got '2' want '0'
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 562s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-231332/tools.log
        FAIL  tools/tests/run-affected-test.sh (19s)
          FAIL a wave touching tools/check.sh runs every suite, the tools suite included, with one log line
        FAIL  tools/tests/run-tune2-test.sh (1s)
          FAIL leftovers-dirty: got '1' want '7'
          FAIL leftovers-finding-names-line: got '2' want '0'
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 22:51:39 removed the last stop's STOP.md
  2026-12-01 22:52:05 phase: preflight
  2026-12-01 22:52:11 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 22:52:11 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-01 22:52:32 phase: worker (preflight took 27s)
  2026-12-01 22:52:32 skip k10a (already done)
  2026-12-01 22:52:33 skip k10b (already done)
  2026-12-01 22:52:33 skip k11 (already done)
  2026-12-01 22:52:49 phase: worker (worker took 17s)
  2026-12-01 22:52:49 start k12
  2026-12-01 22:53:15 start k13
  2026-12-01 22:53:40 start fx1
  2026-12-01 22:55:44 fx1 finished: result 0 (14 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 20/199449/19193/8011
  2026-12-01 22:59:01 k12 finished: result 0 (31 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 42/1295596/89341/51997
  2026-12-01 23:04:08 k13 finished: result 0 (33 turns, 10 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 44/1172716/68238/28276
  2026-12-01 23:04:10 phase: tests-first (worker took 681s)
  2026-12-01 23:04:10 phase: check (tests-first took 0s)
  2026-12-01 23:04:12 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-01 23:13:29 checks failed; fetching packages and trying once more
  2026-12-01 23:23:11 STOPPED: checks failed twice on the combined tree after fx1 k12 k13
