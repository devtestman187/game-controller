STOP 2026-12-02 01:14:00 docs/briefs/m17/tools6
cause: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 00:56:44 skip k13 (already done)
  2026-12-02 00:56:44 skip fx1 (already done)
  2026-12-02 00:56:59 phase: worker (worker took 16s)
  2026-12-02 00:57:00 start k14a
  2026-12-02 00:57:26 start fx2
  2026-12-02 00:57:51 start fx3
  2026-12-02 01:01:41 k14a finished: result 0 (33 turns, 3 min) model claude-haiku-5-5, ladder 2, tokens in/read/write/out 36/725547/50070/27621
  2026-12-02 01:01:51 fx2 finished: result 0 (19 turns, 3 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 26/395048/38107/15864
  2026-12-02 01:04:48 fx3 finished: result 0 (4 turns, 0 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 10/223184/3342/1463
  2026-12-02 01:04:49 WARN: fx3 logged 4 turns, 0 min but ran 6 min wall: a resumed session's usage row covers its last resume only, its real turns are unknown
  2026-12-02 01:04:51 phase: tests-first (worker took 472s)
  2026-12-02 01:04:51 phase: check (tests-first took 0s)
  2026-12-02 01:04:55 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 01:13:53 phase: apply (check took 542s)
  2026-12-02 01:13:55 committed k14a: 58e49080 Refused Read, Glob and Grep counted for any path (owner decision Dec 1)
  2026-12-02 01:13:57 committed fx2: 0d98c2a9 verify-batch: handcommit checks when the refusals guard is MISSING
  2026-12-02 01:13:59 committed fx3: 58eff061 tools6 fx3: run-stop header and named reserves, cut and turn-cap guards
  2026-12-02 01:13:59 phase: review (apply took 6s)
  2026-12-02 01:13:59 wave 3 review: wave3-review-report.md does not cover k14a fx2 fx3, so its review is wave3-k14a
  2026-12-02 01:14:00 STOPPED: PAUSED after wave 3 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
