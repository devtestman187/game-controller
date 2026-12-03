STOP 2026-12-02 21:34:30 docs/briefs/m17/kit1
cause: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
class: other
repair: read the cause and the lines below, fix the one cause, append "HAND-FIX <job>: ..." to run.log, then restart (docs/flash-digest.md "Repair a stop").
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 21:25:15 phase: preflight
  2026-12-02 21:25:23 preflight ok: the worker ran flutter --version and tools/check.sh --list
  2026-12-02 21:25:23 REFUSAL UNKNOWN preflight: no worker log line
  2026-12-02 21:27:05 phase: worker (preflight took 110s)
  2026-12-02 21:27:06 skip k1 (dropped)
  2026-12-02 21:27:06 skip k3 (already done)
  2026-12-02 21:27:07 skip k4 (already done)
  2026-12-02 21:27:22 phase: worker (worker took 17s)
  2026-12-02 21:27:23 skip k2 (already done)
  2026-12-02 21:27:23 start k5
  2026-12-02 21:27:24 skip kr (already done)
  2026-12-02 21:32:07 k5 finished: result 0 (33 turns, 4 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 30/449072/35396/14931
  2026-12-02 21:32:09 phase: tests-first (worker took 287s)
  2026-12-02 21:32:10 phase: check (tests-first took 1s)
  2026-12-02 21:32:12 combined check: skips protocol connection metrics kit look arena puzzle host phone tv (no job's change reaches them)
  2026-12-02 21:32:12 selftest scope: only brief-check-pins-test.sh,brief-check-rules-test.sh,brief-check-test.sh,brief-check-testonly-test.sh,brief-check-workers-test.sh,replay-identity1-test.sh,run-gate-test.sh (the changed tools/ files and the tests that name them)
  2026-12-02 21:34:26 phase: apply (check took 136s)
  2026-12-02 21:34:28 committed k5: b26d5027 k5 brief-check: WARN dirty-target for shared allow paths
  2026-12-02 21:34:28 phase: review (apply took 2s)
  2026-12-02 21:34:30 STOPPED: PAUSED after wave 2 (RUN_PAUSE_AFTER_WAVE=1): its review is committed; verdict it, add fix jobs to the next wave of waves.txt, commit, restart
