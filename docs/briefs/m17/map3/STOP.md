STOP 2026-11-29 08:00:43 docs/briefs/m17/map3
cause: jobs that failed or passed their limit (parked, not committed): g2 (their logs: docs/briefs/m17/map3/flash-<job>.log)
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  docs/briefs/m17/map3/.g2-mine.txt
run.log (last 20 lines):
  2026-11-29 07:44:59 skip p2 (already done)
  2026-11-29 07:45:00 WARN: b1 was committed by hand (6545ac9c); a plain restart would skip its tests-first proof and worker review, so both run now
  2026-11-29 07:46:11 tests-first ok: packages/party_host/test/city/art/city_marks_test.dart fails on the old code
  2026-11-29 07:46:12 hand-fixed b1: tests-first proof and worker review done (marked in done.txt)
  2026-11-29 07:46:12 skip b1 (already done)
  2026-11-29 07:46:13 wave 2 review: wave2-review-report.md does not cover b1, so its review is wave2-b1
  2026-11-29 07:46:34 phase: worker (worker took 96s)
  2026-11-29 07:46:35 start s1
  2026-11-29 07:49:28 start g2
  2026-11-29 07:53:20 s1 finished: result 0 (36 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 40/1566178/100250/48816
  2026-11-29 07:56:16 g2 finished: result 4 (22 turns, 6 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/962689/73012/50205
  2026-11-29 07:56:16 job g2 parked (result 4); its siblings continue
  2026-11-29 07:56:17 phase: tests-first (worker took 583s)
  2026-11-29 07:56:28 phase: check (tests-first took 11s)
  2026-11-29 07:56:33 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-11-29 08:00:39 phase: apply (check took 251s)
  2026-11-29 08:00:41 committed s1: 67b876b9 map3 s1: static layer draws the 13x13 iso board with districts and Plaza
  2026-11-29 08:00:41 phase: review (apply took 2s)
  2026-11-29 08:00:42 reviewed wave2-b1: 11 finding(s)
  2026-11-29 08:00:42 STOPPED: jobs that failed or passed their limit (parked, not committed): g2 (their logs: docs/briefs/m17/map3/flash-<job>.log)
