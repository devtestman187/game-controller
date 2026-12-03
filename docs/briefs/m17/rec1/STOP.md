STOP 2026-12-03 15:54:31 docs/briefs/m17/rec1
cause: jobs that failed or passed their limit (parked, not committed): report (their logs: docs/briefs/m17/rec1/flash-<job>.log)
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  docs/briefs/m17/rec1/report.md
run.log (last 20 lines):
  2026-12-03 15:51:26 phase: worker (worker took 16s)
  2026-12-03 15:51:26 skip c2 (already done)
  2026-12-03 15:51:42 phase: worker (worker took 16s)
  2026-12-03 15:51:42 skip f1 (already done)
  2026-12-03 15:51:43 skip f2 (already done)
  2026-12-03 15:51:58 phase: worker (worker took 16s)
  2026-12-03 15:51:59 skip c3 (already done)
  2026-12-03 15:51:59 skip c4 (already done)
  2026-12-03 15:51:59 skip c5 (already done)
  2026-12-03 15:52:15 phase: worker (worker took 17s)
  2026-12-03 15:52:15 skip f3 (already done)
  2026-12-03 15:52:31 phase: worker (worker took 16s)
  2026-12-03 15:52:31 skip f4 (already done)
  2026-12-03 15:52:47 phase: worker (worker took 16s)
  2026-12-03 15:52:47 skip f5 (already done)
  2026-12-03 15:53:03 phase: worker (worker took 16s)
  2026-12-03 15:53:03 start report
  2026-12-03 15:54:28 report finished: result 4 (11 turns, 1 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 14/187174/34453/12110
  2026-12-03 15:54:30 job report parked (result 4); its siblings continue
  2026-12-03 15:54:31 STOPPED: jobs that failed or passed their limit (parked, not committed): report (their logs: docs/briefs/m17/rec1/flash-<job>.log)
