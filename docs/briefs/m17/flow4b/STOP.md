STOP 2026-11-29 23:08:08 docs/briefs/m17/flow4b
cause: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-29 23:01:32 phase: worker (preflight took 21s)
  2026-11-29 23:01:33 skip s1 (already done)
  2026-11-29 23:01:33 skip s2 (already done)
  2026-11-29 23:01:34 skip s3 (already done)
  2026-11-29 23:01:49 phase: worker (worker took 17s)
  2026-11-29 23:01:50 resume s4 (applied by hand, not committed yet)
  2026-11-29 23:01:50 resume s5 (applied by hand, not committed yet)
  2026-11-29 23:01:51 resume f1 (applied by hand, not committed yet)
  2026-11-29 23:01:51 phase: tests-first (worker took 2s)
  2026-11-29 23:03:07 tests-first ok: packages/party_host/test/city/stop_reveal_map_test.dart fails on the old code
  2026-11-29 23:03:43 phase: check (tests-first took 112s)
  2026-11-29 23:04:04 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 23:08:02 phase: apply (check took 259s)
  2026-11-29 23:08:02 finding: s4's report has no Summary block in its first 40 lines
  2026-11-29 23:08:03 committed s4: f123e8c4 flow4b s4: gate banner in the left column, seat rows measured
  2026-11-29 23:08:04 finding: s5's report has no Summary block in its first 40 lines
  2026-11-29 23:08:05 committed s5: 2d078b54 flow4b s5: StopRevealMap plays the stop reveal on the map
  2026-11-29 23:08:07 committed f1: 8b61beef Reveal: a tile over a rival level at 0 is no overtake
  2026-11-29 23:08:07 phase: review (apply took 5s)
  2026-11-29 23:08:08 STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
