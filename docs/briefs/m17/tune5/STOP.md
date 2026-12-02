STOP 2026-12-02 11:32:08 docs/briefs/m17/tune5
cause: jobs that failed or passed their limit (parked, not committed): t2c (their logs: docs/briefs/m17/tune5/flash-<job>.log) owner decision: refused commands: t2c: dart run tools/sim/arrival_test.dart
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 11:17:00 hand-fixed t2a: tests-first proof and worker review done (marked in done.txt)
  2026-12-02 11:17:00 skip t2a (already done)
  2026-12-02 11:17:00 wave 5 review skipped: the committed wave5-review-report.md already covers t2a
  2026-12-02 11:17:15 phase: worker (worker took 24s)
  2026-12-02 11:17:16 resume t2b (applied by hand, not committed yet)
  2026-12-02 11:17:16 phase: tests-first (worker took 1s)
  2026-12-02 11:17:21 tests-first ok: tools/sim/variants_test.dart fails on the old code
  2026-12-02 11:17:40 phase: check (tests-first took 24s)
  2026-12-02 11:17:47 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 11:17:47 selftest scope: every script (no test names the changed files)
  2026-12-02 11:26:45 phase: apply (check took 545s)
  2026-12-02 11:26:47 committed t2b: 363d32e7 sim: add the save rule and study variants V0, V1, V2, V4, V5 and B
  2026-12-02 11:26:47 phase: review (apply took 2s)
  2026-12-02 11:27:09 phase: worker (review took 22s)
  2026-12-02 11:27:09 start t2c
  2026-12-02 11:32:05 t2c finished: result 0 (40 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 40/953888/69102/37096
  2026-12-02 11:32:07 REFUSAL STOP t2c: dart run tools/sim/arrival_test.dart
  2026-12-02 11:32:07 job t2c parked: refused commands (owner decision)
  2026-12-02 11:32:08 job t2c parked: its files are saved in .dart_tool/run-jobs/docs_briefs_m17_tune5/parked-t2c.patch and out of the tree (the siblings' check does not see them)
  2026-12-02 11:32:08 STOPPED: jobs that failed or passed their limit (parked, not committed): t2c (their logs: docs/briefs/m17/tune5/flash-<job>.log) owner decision: refused commands: t2c: dart run tools/sim/arrival_test.dart
