STOP 2026-11-29 22:10:15 docs/briefs/m17/flow4b
cause: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
class: tests-first
repair: fix the test so it fails on the old code (never the gate), or add "tests-first: exempt <reason>" to the brief for a pure refactor (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  RESULT: STOPPED: tools/review.sh found a FAIL after s2 s1 s3 (see .dart_tool/run-jobs/docs_briefs_m17_flow4b/run-review.log); nothing of this wave is committed
  2026-11-29 22:07:47 HAND-FIX-EVENT s1: test split (city_stop_mount_screen_test.dart moved out of city_stop_mount_test.dart, 55 lines moved, size gate 537 base lines) done without apply-job.sh; class: environment (base file already 537 lines)
  2026-11-29 22:07:49 RUN_MAX_MIN=319 min (computed backstop of the jobs still to do)
  2026-11-29 22:07:49 start at 9d03c0e1 on m17
  2026-11-29 22:07:49 worker: claude
  2026-11-29 22:07:50 proc-sweep: ORPHAN 59740 flutter_tester 162520s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 22:07:50 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 22:07:50 removed the last stop's STOP.md
  2026-11-29 22:08:17 phase: preflight
  2026-11-29 22:08:23 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 22:08:39 phase: worker (preflight took 22s)
  2026-11-29 22:08:39 resume s1 (applied by hand, not committed yet)
  2026-11-29 22:08:39 resume s2 (applied by hand, not committed yet)
  2026-11-29 22:08:40 resume s3 (applied by hand, not committed yet)
  2026-11-29 22:08:40 phase: tests-first (worker took 1s)
  2026-11-29 22:09:55 finding: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart passes on the old code, so it does not prove new behaviour
  2026-11-29 22:10:01 tests-first ok: packages/party_host/test/city/stop_reveal_steps_test.dart fails on the old code
  2026-11-29 22:10:06 tests-first ok: packages/party_host/test/local_road_strip_test.dart fails on the old code
  2026-11-29 22:10:14 tests-first ok: packages/party_host/test/night_scoreboard_escape_beat_test.dart fails on the old code
  2026-11-29 22:10:15 STOPPED: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
