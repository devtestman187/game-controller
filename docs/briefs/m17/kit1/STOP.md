STOP 2026-12-02 23:54:17 docs/briefs/m17/kit1
cause: stop file
class: stop-file
repair: a person or Claude asked for this stop: delete <batch>/STOP (the runner does at the next start), fix the cause, then restart.
failing tests and errors (run-check.log):
  none found
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 23:30:50 skip kr (already done)
  2026-12-02 23:31:06 phase: worker (worker took 17s)
  2026-12-02 23:31:06 skip ka (already done)
  2026-12-02 23:31:07 skip k6 (already done)
  2026-12-02 23:31:07 skip ke (already done)
  2026-12-02 23:31:22 phase: worker (worker took 16s)
  2026-12-02 23:31:23 resume f1 (applied by hand, not committed yet)
  2026-12-02 23:31:24 resume f2 (applied by hand, not committed yet)
  2026-12-02 23:31:24 resume f3 (applied by hand, not committed yet)
  2026-12-02 23:31:24 phase: tests-first (worker took 2s)
  2026-12-02 23:31:31 tests-first ok: tools/tests/fixtures/brief-check/test-imports-pkg-missing/test/b_test.dart fails on the old code
  2026-12-02 23:31:33 tests-first ok: tools/tests/fixtures/brief-check/test-imports-pkg-ok/test/b_test.dart fails on the old code
  2026-12-02 23:31:35 tests-first ok: tools/tests/fixtures/brief-check/test-imports-read-forms/test/a_test.dart fails on the old code
  2026-12-02 23:31:38 phase: check (tests-first took 14s)
  2026-12-02 23:31:42 formatted tools/tests/fixtures/brief-check/test-imports-pkg-missing/test/b_test.dart for f3
  2026-12-02 23:31:46 formatted tools/tests/fixtures/brief-check/test-imports-pkg-ok/test/b_test.dart for f3
  2026-12-02 23:31:50 combined check: the tools suite runs (a job changed a file under tools/)
  2026-12-02 23:31:50 selftest scope: every script (a changed file is check.sh)
  2026-12-02 23:45:47 checks failed; fetching packages and trying once more
  2026-12-02 23:54:17 STOPPED: stop file
