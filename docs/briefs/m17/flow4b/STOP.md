STOP 2026-11-30 01:26:04 docs/briefs/m17/flow4b
cause: checks failed twice on the combined tree after f8 f9 f10
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 138s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261130-012329/host.log
        01:24:01.420 [host] Best times: FormatException: Unexpected character (at character 1)
        01:24:01.432 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: no matching candidates
          Actual: _DescendantWidgetFinder:<Found 1 widget with type "Scrollable" descending from widget with
           Which: means one was found but none were expected
        01:20 +1517 -1: E:/AI/game-controller-m17/packages/party_host/test/night_scoreboard_frame_test.dart: 640x360, a small phone, 4 players: no scroll, 52 px rows and the footer on screen [E]
  (+11 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 01:08:33 phase: worker (worker took 16s)
  2026-11-30 01:08:34 skip f5 (already done)
  2026-11-30 01:08:49 phase: worker (worker took 16s)
  2026-11-30 01:08:50 skip s6 (already done)
  2026-11-30 01:09:05 phase: worker (worker took 16s)
  2026-11-30 01:09:05 skip f6 (already done)
  2026-11-30 01:09:21 phase: worker (worker took 16s)
  2026-11-30 01:09:21 skip s7 (already done)
  2026-11-30 01:09:37 phase: worker (worker took 16s)
  2026-11-30 01:09:37 start f8
  2026-11-30 01:10:03 start f9
  2026-11-30 01:13:58 start f10
  2026-11-30 01:14:00 f8 finished: result 0 (25 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 28/417315/30545/13253
  2026-11-30 01:14:00 f9 finished: result 0 (12 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 16/153173/13203/4577
  2026-11-30 01:19:16 f10 finished: result 0 (43 turns, 5 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 52/1065247/48559/19988
  2026-11-30 01:19:17 phase: tests-first (worker took 580s)
  2026-11-30 01:19:23 phase: check (tests-first took 6s)
  2026-11-30 01:19:35 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 01:23:26 checks failed; fetching packages and trying once more
  2026-11-30 01:26:03 STOPPED: checks failed twice on the combined tree after f8 f9 f10
