STOP 2026-11-29 15:02:55 docs/briefs/m17/map3fix3
cause: checks failed twice on the combined tree after badge1 plaza1
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  host        (exit 1, 126s)  log: C:\Users\mrman\AppData\Local\Temp/thumbparty-check-20261129-150031/host.log
        15:01:02.497 [host] Best times: FormatException: Unexpected character (at character 1)
        15:01:02.510 [host] Best times: FormatException: Unexpected character (at character 1)
        Expected: true
          Actual: <false>
        00:17 +270 ~1 -1: E:/AI/game-controller-m17/packages/party_host/test/city/art/city_overlay_painter_test.dart: the Centre Plaza pill on the phone host frame a token standing under the pill is painted over it [E]
          Test failed. See exception logs above.
        01:58 +2139 ~105 -1: Some tests failed.
files outside allow (flash log):
  none found
run.log (last 20 lines):
  RESULT: STOPPED: brief gate: brief-check failed: FAIL changes gate1: cityGateMarkerRect is used in packages/party_host/test/city/art/city_gate_head_test.dart, which only head1 of wave 5 allows, after wave 3
  2026-11-29 14:49:16 RUN_MAX_MIN=275 min (computed backstop of the jobs still to do)
  2026-11-29 14:49:17 start at 69e67393 on m17
  2026-11-29 14:49:17 worker: claude
  2026-11-29 14:49:17 proc-sweep: ORPHAN 59740 flutter_tester 136207s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 14:49:18 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 14:49:30 phase: preflight
  2026-11-29 14:49:37 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 14:49:52 phase: worker (preflight took 22s)
  2026-11-29 14:49:52 skip scale1 (already done)
  2026-11-29 14:50:08 phase: worker (worker took 16s)
  2026-11-29 14:50:08 start plaza1
  2026-11-29 14:50:34 start badge1
  2026-11-29 14:54:35 badge1 finished: result 0 (30 turns, 3 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 28/399272/29141/10809
  2026-11-29 14:56:24 plaza1 finished: result 0 (42 turns, 6 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 48/948927/48177/20068
  2026-11-29 14:56:24 phase: tests-first (worker took 376s)
  2026-11-29 14:56:38 phase: check (tests-first took 14s)
  2026-11-29 14:56:45 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 15:00:28 checks failed; fetching packages and trying once more
  2026-11-29 15:02:54 STOPPED: checks failed twice on the combined tree after badge1 plaza1
