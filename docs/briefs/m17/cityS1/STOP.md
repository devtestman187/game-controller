STOP 2026-11-30 09:35:59 docs/briefs/m17/cityS1
cause: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-11-30 09:12:08 start s4next
  2026-11-30 09:12:09 s2tv finished: result 0 (98 turns, 21 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 138/4548729/100237/46100
  2026-11-30 09:12:38 WARN: job s2tv used 98 turns, over its cap of 80 (its own checks passed; accepted)
  2026-11-30 09:17:13 s1phone finished: result 0 (101 turns, 26 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 138/3843215/85000/43069
  2026-11-30 09:17:34 WARN: job s1phone used 101 turns, over its cap of 80 (its own checks passed; accepted)
  2026-11-30 09:29:17 s4next finished: result 0 (104 turns, 16 min) model claude-sonnet-5-5, ladder 1, tokens in/read/write/out 132/4096911/90795/39264
  2026-11-30 09:29:39 WARN: job s4next used 104 turns, over its cap of 80 (its own checks passed; accepted)
  2026-11-30 09:29:39 phase: tests-first (worker took 2382s)
  2026-11-30 09:30:56 tests-first: packages/party_host/test/systest/next_start_vote_test.dart passes on the old code, exempt by its brief
  2026-11-30 09:31:02 tests-first: packages/party_host/test/systest/phone_host_night_test.dart passes on the old code, exempt by its brief
  2026-11-30 09:31:08 tests-first: packages/party_host/test/systest/tv_host_night_test.dart passes on the old code, exempt by its brief
  2026-11-30 09:31:43 phase: check (tests-first took 124s)
  2026-11-30 09:31:48 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-30 09:35:52 phase: apply (check took 249s)
  2026-11-30 09:35:54 committed s2tv: 94c84073 cityS1: TV host whole-night system test (skipped, BUG)
  2026-11-30 09:35:56 committed s1phone: 4142c17a cityS1: phone host whole-night system test (skipped on a BUG)
  2026-11-30 09:35:56 finding: s4next's report has no Summary block in its first 40 lines
  2026-11-30 09:35:57 committed s4next: 96c4b233 Test: Next and Start now with the vote over the wire (3 skipped on BUG)
  2026-11-30 09:35:57 phase: review (apply took 5s)
  2026-11-30 09:35:58 STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
