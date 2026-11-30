STOP 2026-11-30 16:46:16 docs/briefs/m17/remoteshop1a
cause: checks failed twice on the combined tree after j4 j5 j2
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 272s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261130-163542/host.log
        16:37:30.028 [host] Best times: FormatException: Unexpected character (at character 1)
        16:37:30.047 [host] Best times: FormatException: Unexpected character (at character 1)
        03:28 +2135 ~104 -1: E:/AI/game-controller-m17/packages/party_host/test/night_start_replace_test.dart: a screen that replaces itself keeps the night (a) join -> Start keeps the night at the joinStart frame and after round 1, HostLook.menu, City Rush on [E]
          Test failed. See exception logs above.
        16:40:51.734 [sound] Sound engine could not start, sounds are off: MissingPluginException(No implementation found for method getTemporaryDirectory on channel plugins.flutter.io/path_provider)
        16:40:53.160 [sound] Sound engine could not start, sounds are off: MissingPluginException(No implementation found for method getTemporaryDirectory on channel plugins.flutter.io/path_provider)
  (+7 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 16:12:06 phase: preflight
  2026-11-30 16:12:12 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 16:13:08 phase: worker (preflight took 62s)
  2026-11-30 16:13:09 WARN: j1 was committed by hand (bb33156b); a plain restart would skip its tests-first proof and worker review, so both run now
  2026-11-30 16:14:34 tests-first ok: packages/party_host/test/night_start_replace_test.dart fails on the old code
  2026-11-30 16:14:36 hand-fixed j1: tests-first proof and worker review done (marked in done.txt)
  2026-11-30 16:14:36 skip j1 (already done)
  2026-11-30 16:14:36 wave 1 review skipped: the committed wave1-review-report.md already covers j1
  2026-11-30 16:14:51 phase: worker (worker took 103s)
  2026-11-30 16:14:52 start j2
  2026-11-30 16:15:18 start j4
  2026-11-30 16:20:00 start j5
  2026-11-30 16:20:01 j4 finished: result 0 (25 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/624827/39023/18186
  2026-11-30 16:21:33 j5 finished: result 0 (29 turns, 1 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 28/412002/39966/5614
  2026-11-30 16:22:36 j2 finished: result 0 (53 turns, 7 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 88/2657258/80949/38486
  2026-11-30 16:22:37 phase: tests-first (worker took 466s)
  2026-11-30 16:22:51 phase: check (tests-first took 14s)
  2026-11-30 16:23:21 combined check: skips protocol metrics look (no job's change reaches them)
  2026-11-30 16:35:40 checks failed; fetching packages and trying once more
  2026-11-30 16:46:15 STOPPED: checks failed twice on the combined tree after j4 j5 j2
