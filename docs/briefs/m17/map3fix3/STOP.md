STOP 2026-11-29 15:53:01 docs/briefs/m17/map3fix3
cause: jobs that failed or passed their limit (parked, not committed): head1 (their logs: docs/briefs/m17/map3fix3/flash-<job>.log)
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  mine-full.out
  packages/party_host/tmp-head1-58-11.txt
  packages/party_host/tmp-head1-80-105.txt
  packages/party_host/tmp-head1-93-9.txt
run.log (last 20 lines):
  2026-11-29 15:44:40 worker: claude
  2026-11-29 15:44:41 proc-sweep: ORPHAN 59740 flutter_tester 139531s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 15:44:41 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 15:44:44 phase: preflight
  2026-11-29 15:44:51 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 15:45:06 phase: worker (preflight took 22s)
  2026-11-29 15:45:07 skip scale1 (already done)
  2026-11-29 15:45:22 phase: worker (worker took 16s)
  2026-11-29 15:45:23 skip plaza1 (already done)
  2026-11-29 15:45:23 skip badge1 (already done)
  2026-11-29 15:45:38 phase: worker (worker took 16s)
  2026-11-29 15:45:39 skip gate1 (already done)
  2026-11-29 15:45:54 phase: worker (worker took 16s)
  2026-11-29 15:45:55 skip anchors1 (already done)
  2026-11-29 15:45:55 skip f1 (already done)
  2026-11-29 15:46:11 phase: worker (worker took 17s)
  2026-11-29 15:46:11 start head1
  2026-11-29 15:53:00 head1 finished: result 4 (56 turns, 6 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 64/1751242/67279/24283
  2026-11-29 15:53:00 job head1 parked (result 4); its siblings continue
  2026-11-29 15:53:01 STOPPED: jobs that failed or passed their limit (parked, not committed): head1 (their logs: docs/briefs/m17/map3fix3/flash-<job>.log)
