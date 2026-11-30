STOP 2026-11-30 01:46:24 docs/briefs/m17/flow4b
cause: checks failed twice on the combined tree after f9 f8 f10
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 144s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261130-014339/host.log
        01:44:11.644 [host] Best times: FormatException: Unexpected character (at character 1)
        01:44:11.657 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: a value less than or equal to <212.0>
          Actual: <420.0>
           Which: is not a value less than or equal to <212.0>
        01:07 +1188 -1: E:/AI/game-controller-m17/packages/party_host/test/local_shop_panel_test.dart: on a landscape phone all three cards end above the lock button with no scrolling, in every look [E]
  (+2 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 01:28:36 phase: worker (worker took 17s)
  2026-11-30 01:28:36 skip f5 (already done)
  2026-11-30 01:28:52 phase: worker (worker took 16s)
  2026-11-30 01:28:52 skip s6 (already done)
  2026-11-30 01:29:07 phase: worker (worker took 15s)
  2026-11-30 01:29:08 skip f6 (already done)
  2026-11-30 01:29:23 phase: worker (worker took 16s)
  2026-11-30 01:29:24 skip s7 (already done)
  2026-11-30 01:29:39 phase: worker (worker took 16s)
  2026-11-30 01:29:40 start f8
  2026-11-30 01:30:06 start f9
  2026-11-30 01:33:35 start f10
  2026-11-30 01:33:36 f9 finished: result 0 (11 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 14/131598/14468/6576
  2026-11-30 01:34:14 f8 finished: result 0 (28 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 30/528135/40415/17360
  2026-11-30 01:39:04 f10 finished: result 0 (35 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 42/826678/45548/18198
  2026-11-30 01:39:04 phase: tests-first (worker took 565s)
  2026-11-30 01:39:22 phase: check (tests-first took 18s)
  2026-11-30 01:39:35 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 01:43:37 checks failed; fetching packages and trying once more
  2026-11-30 01:46:24 STOPPED: checks failed twice on the combined tree after f9 f8 f10
