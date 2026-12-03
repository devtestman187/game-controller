STOP 2026-12-03 01:28:29 docs/briefs/m17/kit1
cause: jobs that failed or passed their limit (parked, not committed): f5 (their logs: docs/briefs/m17/kit1/flash-<job>.log) owner decision: refused commands: f5: wc -l tools/run-jobs.sh tools/verify-batch.sh tools/run-stop.sh tools/log-mask.sh tools/tests/log-mask-test.sh tools/tests/verify-batch-test.sh;...
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-03 01:19:35 skip k5 (already done)
  2026-12-03 01:19:36 skip kr (already done)
  2026-12-03 01:19:57 phase: worker (worker took 22s)
  2026-12-03 01:19:57 skip ka (already done)
  2026-12-03 01:19:58 skip k6 (already done)
  2026-12-03 01:19:59 skip ke (already done)
  2026-12-03 01:20:19 phase: worker (worker took 23s)
  2026-12-03 01:20:20 skip f1 (already done)
  2026-12-03 01:20:20 skip f2 (already done)
  2026-12-03 01:20:21 skip f3 (already done)
  2026-12-03 01:20:41 phase: worker (worker took 22s)
  2026-12-03 01:20:42 skip f4 (already done)
  2026-12-03 01:20:57 phase: worker (worker took 16s)
  2026-12-03 01:20:58 start f5
  2026-12-03 01:28:26 f5 finished: result 0 (44 turns, 7 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 70/1690599/68646/36021
  2026-12-03 01:28:27 REFUSAL STOP f5: wc -l tools/run-jobs.sh tools/verify-batch.sh tools/run-stop.sh tools/log-mask.sh tools/tests/log-mask-test.sh tools/tests/verify-batch-test.sh; for f in tools/log-mask.sh tools/run-jobs.sh tools/run-stop.sh tools/verify-batch.sh tools/tests/log-mask-test.sh tool...
  2026-12-03 01:28:27 REFUSAL STOP f5: wc -l tools/run-jobs.sh tools/verify-batch.sh tools/run-stop.sh tools/log-mask.sh tools/tests/log-mask-test.sh tools/tests/verify-batch-test.sh; awk 'length($0) > 120 { print FILENAME": "FNR": "length($0) }' tools/log-mask.sh tools/run-jobs.sh tools/run-stop.sh t...
  2026-12-03 01:28:27 job f5 parked: refused commands (owner decision)
  2026-12-03 01:28:29 job f5 parked: its files are saved in .dart_tool/run-jobs/docs_briefs_m17_kit1/parked-f5.patch and out of the tree (the siblings' check does not see them)
  2026-12-03 01:28:29 STOPPED: jobs that failed or passed their limit (parked, not committed): f5 (their logs: docs/briefs/m17/kit1/flash-<job>.log) owner decision: refused commands: f5: wc -l tools/run-jobs.sh tools/verify-batch.sh tools/run-stop.sh tools/log-mask.sh tools/tests/log-mask-test.sh tool...
