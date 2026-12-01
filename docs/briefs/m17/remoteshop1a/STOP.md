STOP 2026-11-30 19:33:11 docs/briefs/m17/remoteshop1a
cause: PAUSED after wave 4 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 19:24:31 skip j2 (already done)
  2026-11-30 19:24:31 skip j4 (already done)
  2026-11-30 19:24:47 phase: worker (worker took 17s)
  2026-11-30 19:24:47 skip j3 (already done)
  2026-11-30 19:24:47 skip j5a (already done)
  2026-11-30 19:24:48 skip j4b (already done)
  2026-11-30 19:25:03 phase: worker (worker took 16s)
  2026-11-30 19:25:04 resume j5 (applied by hand, not committed yet)
  2026-11-30 19:25:04 resume j6 (applied by hand, not committed yet)
  2026-11-30 19:25:05 phase: tests-first (worker took 1s)
  2026-11-30 19:26:20 tests-first ok: packages/party_host/test/city/stop_gate_reveal_test.dart fails on the old code
  2026-11-30 19:26:35 tests-first ok: packages/party_host/test/city/stop_view_gate_test.dart fails on the old code
  2026-11-30 19:27:40 phase: check (tests-first took 156s)
  2026-11-30 19:28:11 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 19:33:06 phase: apply (check took 326s)
  2026-11-30 19:33:06 finding: j5's report has no Summary block in its first 40 lines
  2026-11-30 19:33:07 committed j5: e4acf8df remoteshop1a j5: crowned row shows why it won
  2026-11-30 19:33:09 committed j6: 8350094e remoteshop1a j6: gate banner gone at the reveal, seat list tells what
  2026-11-30 19:33:09 phase: review (apply took 3s)
  2026-11-30 19:33:10 STOPPED: PAUSED after wave 4 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
