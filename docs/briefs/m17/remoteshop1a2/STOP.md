STOP 2026-12-01 00:37:22 docs/briefs/m17/remoteshop1a2
cause: checks failed twice on the combined tree after k3 k1
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 189s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261201-003352/host.log
        00:34:23.978 [host] Best times: FormatException: Unexpected character (at character 1)
        00:34:23.990 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: exactly one matching candidate
          Actual: _TypeWidgetFinder:<Found 0 widgets with type "NightVoteScreen": []>
           Which: means none were found but one was expected
        01:44 +1881 -1: E:/AI/game-controller-m17/packages/party_host/test/night_vote_screen_test.dart: the start card with the vote as picker opens the vote screen with the 5 s vote [E]
  (+11 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 00:09:53 RUN_MAX_MIN=294 min (computed backstop of the jobs still to do)
  2026-12-01 00:09:53 start at 92e94bc8 on m17
  2026-12-01 00:09:53 worker: claude
  2026-12-01 00:09:54 proc-sweep: ORPHAN 59740 flutter_tester 256244s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-12-01 00:09:54 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-12-01 00:09:54 run-base 92e94bc8984471aff149892b17c2fa83eb202fef
  2026-12-01 00:10:19 phase: preflight
  2026-12-01 00:10:26 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 00:10:41 phase: worker (preflight took 22s)
  2026-12-01 00:10:41 start k1
  2026-12-01 00:11:07 start k3
  2026-12-01 00:12:29 k3 finished: result 0 (13 turns, 1 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 24/304521/25032/6545
  2026-12-01 00:25:29 k1 finished: result 0 (124 turns, 14 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 144/6401201/130046/44691
  2026-12-01 00:26:38 WARN: job k1 used 124 turns, over its cap of 80 (its own checks passed; accepted)
  2026-12-01 00:26:38 phase: tests-first (worker took 957s)
  2026-12-01 00:27:58 tests-first ok: packages/party_host/test/night_start_empty_test.dart fails on the old code
  2026-12-01 00:28:33 phase: check (tests-first took 115s)
  2026-12-01 00:28:56 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-12-01 00:33:49 checks failed; fetching packages and trying once more
  2026-12-01 00:37:22 STOPPED: checks failed twice on the combined tree after k3 k1
