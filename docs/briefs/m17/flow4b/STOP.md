STOP 2026-11-29 22:12:53 docs/briefs/m17/flow4b
cause: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
class: tests-first
repair: fix the test so it fails on the old code (never the gate), or add "tests-first: exempt <reason>" to the brief for a pure refactor (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 22:10:15 STOPPED: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
  RESULT: STOPPED: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
  2026-11-29 22:10:28 RUN_MAX_MIN=319 min (computed backstop of the jobs still to do)
  2026-11-29 22:10:28 start at b30052d4 on m17
  2026-11-29 22:10:28 worker: claude
  2026-11-29 22:10:29 proc-sweep: ORPHAN 59740 flutter_tester 162679s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 22:10:29 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 22:10:29 removed the last stop's STOP.md
  2026-11-29 22:10:56 phase: preflight
  2026-11-29 22:11:03 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 22:11:18 phase: worker (preflight took 22s)
  2026-11-29 22:11:18 resume s1 (applied by hand, not committed yet)
  2026-11-29 22:11:19 resume s2 (applied by hand, not committed yet)
  2026-11-29 22:11:19 resume s3 (applied by hand, not committed yet)
  2026-11-29 22:11:19 phase: tests-first (worker took 1s)
  2026-11-29 22:12:33 finding: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart passes on the old code, so it does not prove new behaviour
  2026-11-29 22:12:39 tests-first ok: packages/party_host/test/city/stop_reveal_steps_test.dart fails on the old code
  2026-11-29 22:12:44 tests-first ok: packages/party_host/test/local_road_strip_test.dart fails on the old code
  2026-11-29 22:12:51 tests-first ok: packages/party_host/test/night_scoreboard_escape_beat_test.dart fails on the old code
  2026-11-29 22:12:52 STOPPED: tests-first: packages/party_host/test/city/city_stop_mount_screen_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
