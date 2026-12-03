STOP 2026-12-02 20:29:22 docs/briefs/m17/kit1
cause: commit of k2 refused (see .dart_tool/run-jobs/docs_briefs_m17_kit1/run-commit.log)
class: commit-refused
repair: read run-commit.log in the work folder, commit the job's named paths by hand, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 20:16:42 phase: worker (worker took 16s)
  2026-12-02 20:16:43 start k2
  2026-12-02 20:17:09 start k5
  2026-12-02 20:19:06 start kr
  2026-12-02 20:19:09 k2 finished: result 0 (47 turns, 1 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/595110/38277/18248
  2026-12-02 20:19:11 refusals k2: counted 1, stop 0
  2026-12-02 20:19:18 WARN: job k2 used 47 turns, over its cap of 35 (its own checks passed; accepted)
  2026-12-02 20:21:34 k5 finished: result 0 (33 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 38/665610/43526/16204
  2026-12-02 20:21:36 REFUSAL STOP k5: cd tools/tests/fixtures/brief-check/wave-overlap && find . -type f | LC_ALL=C sort && cat batch/waves.txt && cat batch/w1.md && echo ---- && cat batch/w2.md
  2026-12-02 20:21:36 job k5 parked: refused commands (owner decision)
  2026-12-02 20:21:38 job k5 parked: its files are saved in .dart_tool/run-jobs/docs_briefs_m17_kit1/parked-k5.patch and out of the tree (the siblings' check does not see them)
  2026-12-02 20:26:55 kr finished: result 0 (54 turns, 7 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 46/1143994/72772/25763
  2026-12-02 20:27:02 WARN: job kr used 54 turns, over its cap of 35 (its own checks passed; accepted)
  2026-12-02 20:27:03 phase: tests-first (worker took 621s)
  2026-12-02 20:27:03 phase: check (tests-first took 0s)
  2026-12-02 20:27:05 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 20:27:05 selftest scope: only run-refusals-test.sh,run-wave-refusals-test.sh,run-wave-refusals2-test.sh,run-wave-refusals3-test.sh,run-wave-refusals4-test.sh,run-wave-test.sh,verify-batch-test.sh (the changed tools/ files and the tests that name them)
  2026-12-02 20:29:20 phase: apply (check took 137s)
  2026-12-02 20:29:20 finding: k2's report has no Summary block in its first 40 lines
  2026-12-02 20:29:21 STOPPED: commit of k2 refused (see .dart_tool/run-jobs/docs_briefs_m17_kit1/run-commit.log)
