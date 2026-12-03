STOP 2026-12-03 13:24:28 docs/briefs/m17/rec1
cause: checks failed twice on the combined tree after f1
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  tools       (exit 1, 585s)  log: tools.log in the newest thumbparty-check-* folder under the system temp dir
        FAIL  tools/tests/run-wave-refusals-test.sh (51s)
          FAIL a job with a STOP refusal is parked alone, its sibling is committed, STOP.md names the command (exit 1)
          FAIL a job with a COUNTED refusal and result 0 is committed and its counted line is in run.log (exit 0)
        FAIL  tools/tests/run-wave-refusals2-test.sh (47s)
          FAIL a review's STOP parks nothing, writes a finding and a review row, and the run ends STOPPED naming it (exit 1)
          FAIL a debug leftover parks only the job whose allow: holds the file; its sibling is committed (exit 1)
          FAIL a debug leftover in a file no job allows stops the wave, nothing parked or committed (exit 1)
        FAIL  tools/tests/run-wave-refusals3-test.sh (53s)
          FAIL a paused wave's review STOP is named by the next start (exit 1), once; the start after it ends DONE
          FAIL a job STOP already named in STOP.md does not stop the next start, which ends DONE
        FAIL  tools/tests/run-wave-refusals4-test.sh (50s)
          FAIL a tracked run-refusals.sh missing next to the runner stops the run, naming the guard (exit 1)
          FAIL a repo where run-refusals.sh is not tracked at HEAD runs as before: DONE, no guard line
          FAIL a job past its limit is parked with a killed REFUSALS.md row, no refusal-stops line; the sibling is committed (exit 1)
          FAIL a job idle for RUN_JOB_IDLE_MIN is parked with a killed REFUSALS.md row, no refusal-stops line (exit 1)
        FAIL  tools/tests/run-wave-test.sh (48s)
          FAIL one wave's job past its limit is parked while its two siblings are committed, then the run stops naming it (20s)
          FAIL a restart runs the parked job only and skips the two committed ones (exit 0)
          FAIL a job over its 120-turn cap with result 0 and a report is accepted with the WARN and committed (exit 0)
          FAIL a job over its 120-turn cap with result 5 is parked, not accepted (exit 1)
        FAIL  tools/tests/run-worker-switch-test.sh (41s)
          FAIL WORKER unset runs tools/flash.sh and logs worker: flash (exit 0)
          FAIL WORKER=claude without FLASH_CMD logs worker: claude and calls tools/claude-worker.sh (exit 0)
          FAIL WORKER=claude with an explicit FLASH_CMD uses that command (exit 0)
          FAIL a finished run appends the METRICS lines of tools/job-metrics.sh before RESULT: DONE (exit 0)
          FAIL a folder without tools/job-metrics.sh finishes with no METRICS line and no error (exit 0)
failing tests and errors (run-check.log):
  (+27 more)
files outside allow (flash log):
  none found
run.log (last 4 lines):
  2026-12-03 13:04:11 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-03 13:04:12 selftest scope: every script (a changed file is run-wire-lib.sh)
  2026-12-03 13:14:21 checks failed; fetching packages and trying once more
  2026-12-03 13:24:27 STOPPED: checks failed twice on the combined tree after f1
