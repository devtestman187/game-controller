STOP 2026-12-03 12:21:53 docs/briefs/m17/rec1
cause: jobs that failed or passed their limit (parked, not committed): f1 (their logs: docs/briefs/m17/rec1/flash-<job>.log)
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  FAIL  tools       (exit 1, 559s)  log: tools.log in the newest thumbparty-check-* folder under the system temp dir
        FAIL  tools/tests/process3-fix1-test.sh (33s)
          FAIL a wave's second job over its own limit is parked while the first finishes and is committed (13s) (rc=1, last: RESULT: STOPPED: record commit refused (see run-commit.log): tools/commit-record.sh)
          FAIL a failed format check stops at once with one check run and no package fetch (1 run(s), 6s, exit 1) (rc=1, last: RESULT: STOPPED: record commit refused (see run-commit.log): tools/commit-record.sh)
        FAIL  tools/tests/run-base-test.sh (30s)
          FAIL a base with an analyze error stops before the job with its first failing line (no job started)
          FAIL a base that passes lets the wave start and the job finish with RESULT: DONE (exit 0)
  (+34 more)
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-03 11:02:37 STOPPED: checks failed twice on the combined tree after c4 c5 c3
  RESULT: STOPPED: checks failed twice on the combined tree after c4 c5 c3
  2026-12-03 12:04:53 RUN_MAX_MIN=188 min (computed backstop of the jobs still to do)
  2026-12-03 12:04:53 start at 5fa734dd on m17
  2026-12-03 12:04:53 worker: claude
  2026-12-03 12:04:54 refusals guard: park (guards1)
  2026-12-03 12:04:55 proc-sweep: proc-sweep: 0 process(es) listed (0 orphaned flutter_tester/dart)
  2026-12-03 12:04:55 removed the last stop's STOP.md
  2026-12-03 12:05:12 phase: preflight
  2026-12-03 12:05:19 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-03 12:05:20 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-03 12:05:40 phase: worker (preflight took 28s)
  2026-12-03 12:05:41 skip c1 (already done)
  2026-12-03 12:06:02 phase: worker (worker took 22s)
  2026-12-03 12:06:02 skip c2 (already done)
  2026-12-03 12:06:23 phase: worker (worker took 21s)
  2026-12-03 12:06:24 start f1
  2026-12-03 12:21:51 job f1 hung: no file of its worktree or log changed for 10 min (RUN_JOB_IDLE_MIN) (parked, siblings continue)
  2026-12-03 12:21:51 REFUSAL UNKNOWN f1: killed: no file changed for 10 min
  2026-12-03 12:21:52 STOPPED: jobs that failed or passed their limit (parked, not committed): f1 (their logs: docs/briefs/m17/rec1/flash-<job>.log)
