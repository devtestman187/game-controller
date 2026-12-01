STOP 2026-12-01 00:52:33 docs/briefs/m17/remoteshop1a2
cause: jobs that failed or passed their limit (parked, not committed): k1 (their logs: docs/briefs/m17/remoteshop1a2/flash-<job>.log)
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-01 00:38:34 start at dc66741e on m17
  2026-12-01 00:38:34 worker: claude
  2026-12-01 00:38:35 proc-sweep: ORPHAN 59740 flutter_tester 257965s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-12-01 00:38:35 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-12-01 00:38:59 phase: preflight
  2026-12-01 00:39:05 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-01 00:39:21 phase: worker (preflight took 21s)
  2026-12-01 00:39:21 start k1
  2026-12-01 00:39:46 start k3
  2026-12-01 00:40:19 k1 finished: result 0 (5 turns, 0 min) model claude-sonnet-5-5, ladder 2, tokens in/read/write/out 10/73401/5503/889
  2026-12-01 00:40:19 job k1 parked (result 0); its siblings continue
  2026-12-01 00:45:53 k3 finished: result 0 (39 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 34/777154/66464/36543
  2026-12-01 00:45:53 phase: tests-first (worker took 393s)
  2026-12-01 00:47:03 tests-first ok: packages/party_host/test/night_director_level_test.dart fails on the old code
  2026-12-01 00:47:20 phase: check (tests-first took 87s)
  2026-12-01 00:47:33 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-12-01 00:52:30 phase: apply (check took 310s)
  2026-12-01 00:52:32 committed k3: 11fa6019 remoteshop1a2 k3: the same level again only for the same tier
  2026-12-01 00:52:32 phase: review (apply took 2s)
  2026-12-01 00:52:33 STOPPED: jobs that failed or passed their limit (parked, not committed): k1 (their logs: docs/briefs/m17/remoteshop1a2/flash-<job>.log)
