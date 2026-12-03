STOP 2026-12-03 02:04:34 docs/briefs/m17/kit1
cause: checks failed twice on the combined tree after f5
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 333s)  log: tools.log in the newest thumbparty-check-* folder under the system temp dir
        FAIL  tools/tests/process3-fix1-test.sh (33s)
          FAIL a wave's second job over its own limit is parked while the first finishes and is committed (13s) (rc=1, last: bash: tools/log-mask.sh: No such file or directory)
          FAIL a failed format check stops at once with one check run and no package fetch (1 run(s), 6s, exit 1) (rc=1, last: bash: tools/log-mask.sh: No such file or directory)
          FAIL a failed suite is tried once more (2 check runs) and then stops the run (8s, exit 1) (rc=1, last: bash: tools/log-mask.sh: No such file or directory)
        FAIL  tools/tests/run-base-test.sh (32s)
          FAIL a base with an analyze error stops before the job with its first failing line (no job started)
          FAIL a base that passes lets the wave start and the job finish with RESULT: DONE (exit 0)
          FAIL RUN_BASE_CHECK_SKIP=1 skips the base check, notes it in run.log and the wave runs
          FAIL a base check over RUN_BASE_CHECK_MAX_MIN (2 s) stops the run with the limit named (6s)
        FAIL  tools/tests/run-gate-test.sh (50s)
          FAIL a start stops with `brief gate: brief-check failed:` and the first FAIL line, no job started
          FAIL BRIEF_CHECK_SKIP=<reason> turns the start's refusal into a logged WARN and the jobs are committed
          FAIL a clean batch starts (exit 0) and the passing check adds nothing to run.log
          FAIL a repo without run-gate.sh runs the same overlapping batch as before (exit 0)
          FAIL a start's stop carries the check's first FAIL line only (stub BRIEF_CHECK_CMD)
        FAIL  tools/tests/run-limits-wire-test.sh (37s)
          FAIL a job over its limit (2 min x1.5 = 3 s) is parked and the run stops naming it (8s)
          FAIL a job at 130 turns with result 0 is accepted with the WARN on the 120-turn cap and committed (exit 0)
          FAIL a brief's turns: 140 raises the cap and 130 turns finishes with RESULT: DONE (exit 0)
          FAIL the computed backstop is the logged RUN_MAX_MIN (one job, 20 min default -> floor 45 min) and FLASH_CMD ran the preflight
        FAIL  tools/tests/run-stops-test.sh (278s)
          FAIL rc-4 churn is handled before the turn cap: a job over its cap with only generated churn outside is accepted (exit 0)
          FAIL an over-cap job is checked by the runner before it is accepted; a broken one is parked, its sibling committed
          FAIL a parked job's diff is saved to the work folder and removed from the tree, so the sibling's combined check passes
          FAIL a parked job keeps a sibling's shared file and its own pre-run dirty file in the tree; only its own new file leaves
          FAIL a restart after a pause runs the next wave and does not pause again (first exit 1, second 0)
          FAIL a usage row that covers the last resume only gets a WARN with the job's wall time
          FAIL a job with no file change for RUN_JOB_IDLE_MIN is logged hung and parked; its sibling is committed (exit 1)
  (+12 more)
failing tests and errors (run-check.log):
  (+41 more)
files outside allow (flash log):
  none found
run.log (last 1 lines):
  2026-12-03 02:04:34 STOPPED: checks failed twice on the combined tree after f5
