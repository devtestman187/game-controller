STOP 2026-11-30 16:02:31 docs/briefs/m17/remoteshop1a
cause: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 15:53:59 HAND-FIX-EVENT j1: 10 lines changed, class gate (size 380)
  2026-11-30 15:54:01 RUN_MAX_MIN=275 min (computed backstop of the jobs still to do)
  2026-11-30 15:54:01 start at 86f5a554 on m17
  2026-11-30 15:54:01 worker: claude
  2026-11-30 15:54:02 proc-sweep: ORPHAN 59740 flutter_tester 226492s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-30 15:54:03 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-30 15:54:03 removed the last stop's STOP.md
  2026-11-30 15:54:36 phase: preflight
  2026-11-30 15:54:44 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-30 15:54:59 phase: worker (preflight took 23s)
  2026-11-30 15:55:00 resume j1 (applied by hand, not committed yet)
  2026-11-30 15:55:00 phase: tests-first (worker took 1s)
  2026-11-30 15:56:26 tests-first ok: packages/party_host/test/night_start_replace_test.dart fails on the old code
  2026-11-30 15:57:01 phase: check (tests-first took 121s)
  2026-11-30 15:57:20 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 16:02:27 phase: apply (check took 326s)
  2026-11-30 16:02:27 finding: j1's report has no Summary block in its first 40 lines
  2026-11-30 16:02:29 committed j1: bb33156b j1: a replaced round route keeps the unplayed night alive
  2026-11-30 16:02:29 phase: review (apply took 2s)
  2026-11-30 16:02:30 STOPPED: PAUSED after wave 1 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
