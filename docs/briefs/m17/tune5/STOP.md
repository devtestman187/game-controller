STOP 2026-12-02 07:28:23 docs/briefs/m17/tune5
cause: jobs that failed or passed their limit (parked, not committed): t1a (their logs: docs/briefs/m17/tune5/flash-<job>.log) owner decision: refused commands: t1a: tools/mine.sh 2>&1 | tail -n 60 | head -n 0; tools/mine.sh > "$TMPDIR/mine-out.txt" 2>&1; tail -n 40 "$TMPDIR/mine-out.txt"
class: job-failed
repair: open the job's flash-<job>.log, apply its result by hand, append "HAND-FIX <job>: ..." to run.log, restart; two failed repairs of one job: report (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 07:16:06 proc-sweep: proc-sweep: 0 process(es) listed (0 orphaned flutter_tester/dart)
  2026-12-02 07:16:07 run-base 2342c0c861cca0b0704712ce9dcd9406664e6ecc
  2026-12-02 07:16:47 phase: preflight
  2026-12-02 07:16:55 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-02 07:16:55 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-02 07:17:16 phase: worker (preflight took 28s)
  2026-12-02 07:17:16 start t1a
  2026-12-02 07:17:42 start t4
  2026-12-02 07:20:54 t4 finished: result 0 (8 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 14/108121/10888/2458
  2026-12-02 07:23:34 t1a finished: result 0 (35 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 40/1129278/76041/45824
  2026-12-02 07:23:35 REFUSAL STOP t1a: tools/mine.sh 2>&1 | tail -n 60 | head -n 0; tools/mine.sh > "$TMPDIR/mine-out.txt" 2>&1; tail -n 40 "$TMPDIR/mine-out.txt"
  2026-12-02 07:23:35 job t1a parked: refused commands (owner decision)
  2026-12-02 07:23:36 job t1a parked: its files are saved in .dart_tool/run-jobs/docs_briefs_m17_tune5/parked-t1a.patch and out of the tree (the siblings' check does not see them)
  2026-12-02 07:23:37 phase: tests-first (worker took 382s)
  2026-12-02 07:23:37 phase: check (tests-first took 0s)
  2026-12-02 07:23:40 combined check: skips protocol connection metrics kit look arena puzzle tools (no job's change reaches them)
  2026-12-02 07:28:19 phase: apply (check took 282s)
  2026-12-02 07:28:21 committed t4: a21f9e16 tune5: correct the saveBonus doc comment
  2026-12-02 07:28:22 phase: review (apply took 3s)
  2026-12-02 07:28:23 STOPPED: jobs that failed or passed their limit (parked, not committed): t1a (their logs: docs/briefs/m17/tune5/flash-<job>.log) owner decision: refused commands: t1a: tools/mine.sh 2>&1 | tail -n 60 | head -n 0; tools/mine.sh > "$TMPDIR/mine-out.txt" 2>&1; tail -n 40 "$TMPDIR/mi...
