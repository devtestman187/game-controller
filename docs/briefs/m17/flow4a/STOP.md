STOP 2026-11-29 19:09:36 docs/briefs/m17/flow4a
cause: tests-first: packages/party_host/test/city/city_stop_no_stop_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
class: tests-first
repair: fix the test so it fails on the old code (never the gate), or add "tests-first: exempt <reason>" to the brief for a pure refactor (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  HAND-FIX e3: night_scoreboard_screen build() split into _stage/_withBeat (review func 60-line limit)
  HAND-FIX-EVENT e3: 37 lines changed, replaced ladder level 1
  2026-11-29 19:07:26 RUN_MAX_MIN=20 min (computed backstop of the jobs still to do)
  2026-11-29 19:07:26 start at a7b6ec5e on m17
  2026-11-29 19:07:26 worker: claude
  2026-11-29 19:07:27 proc-sweep: ORPHAN 59740 flutter_tester 151697s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
  2026-11-29 19:07:27 proc-sweep: proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
  2026-11-29 19:07:27 removed the last stop's STOP.md
  2026-11-29 19:07:28 phase: preflight
  2026-11-29 19:07:35 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-11-29 19:07:50 phase: worker (preflight took 22s)
  2026-11-29 19:07:50 skip e1a (already done)
  2026-11-29 19:07:51 skip e1b (already done)
  2026-11-29 19:07:51 skip e2 (already done)
  2026-11-29 19:08:07 phase: worker (worker took 17s)
  2026-11-29 19:08:07 WARN: e3 was committed by hand (2bb4d147); a plain restart would skip its tests-first proof and worker review, so both run now
  2026-11-29 19:09:24 finding: tests-first: packages/party_host/test/city/city_stop_no_stop_test.dart passes on the old code, so it does not prove new behaviour
  2026-11-29 19:09:29 tests-first ok: packages/party_host/test/gate_banner_test.dart fails on the old code
  2026-11-29 19:09:35 tests-first ok: packages/party_host/test/last_round_beat_test.dart fails on the old code
  2026-11-29 19:09:36 STOPPED: tests-first: packages/party_host/test/city/city_stop_no_stop_test.dart pass on the old code (write them to fail first, or add 'tests-first: exempt <reason>' to the brief for a pure refactor); nothing of this wave is committed
