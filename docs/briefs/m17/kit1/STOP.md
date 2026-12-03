STOP 2026-12-02 23:23:51 docs/briefs/m17/kit1
cause: checks failed on the combined tree after f1 f2 f3: analyze cannot be fixed by a retry
class: check-failed
repair: run tools/check.sh <suite> for the failing name above, fix the one cause, append "HAND-FIX <job>: ..." to run.log and restart (docs/flash-digest.md "Repair a stop").
  FAIL  analyze     (exit 3, 11s)  log: analyze.log in the newest thumbparty-check-* folder under the system temp dir
failing tests and errors (run-check.log):
  FAIL  analyze     (exit 3, 11s)  log: analyze.log in the newest thumbparty-check-* folder under the system temp dir
          error - tools\tests\fixtures\brief-check\test-imports-missing\test\a_test.dart:5:3 - The function 'test' isn't defined. Try importing the library that defines 'test', correcting the name to the name of an existing function, or defining a function named 'test'. - undefined_function
          error - tools\tests\fixtures\brief-check\test-imports-ok\test\a_test.dart:5:3 - The function 'test' isn't defined. Try importing the library that defines 'test', correcting the name to the name of an existing function, or defining a function named 'test'. - undefined_function
          error - tools\tests\fixtures\brief-check\test-imports-pkg-missing\test\b_test.dart:1:8 - Target of URI doesn't exist: 'package:party_host/b.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist. - uri_does_not_exist
          error - tools\tests\fixtures\brief-check\test-imports-pkg-missing\test\b_test.dart:4:3 - The function 'test' isn't defined. Try importing the library that defines 'test', correcting the name to the name of an existing function, or defining a function named 'test'. - undefined_function
          error - tools\tests\fixtures\brief-check\test-imports-pkg-ok\test\b_test.dart:1:8 - Target of URI doesn't exist: 'package:party_host/b.dart'. Try creating the file referenced by the URI, or try using a URI for a file that does exist. - uri_does_not_exist
          error - tools\tests\fixtures\brief-check\test-imports-pkg-ok\test\b_test.dart:4:3 - The function 'test' isn't defined. Try importing the library that defines 'test', correcting the name to the name of an existing function, or defining a function named 'test'. - undefined_function
          error - tools\tests\fixtures\brief-check\test-imports-read-forms\test\a_test.dart:5:3 - The function 'test' isn't defined. Try importing the library that defines 'test', correcting the name to the name of an existing function, or defining a function named 'test'. - undefined_function
files outside allow (flash log):
  none found
run.log (last 20 lines):
  2026-12-02 23:14:32 phase: worker (worker took 23s)
  2026-12-02 23:14:33 skip ka (already done)
  2026-12-02 23:14:34 skip k6 (already done)
  2026-12-02 23:14:34 skip ke (already done)
  2026-12-02 23:14:55 phase: worker (worker took 23s)
  2026-12-02 23:14:56 start f1
  2026-12-02 23:15:22 start f2
  2026-12-02 23:17:25 start f3
  2026-12-02 23:17:27 f1 finished: result 0 (23 turns, 2 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 24/309399/28370/11690
  2026-12-02 23:17:31 f2 finished: result 0 (12 turns, 1 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 16/205042/28681/10967
  2026-12-02 23:22:57 f3 finished: result 0 (36 turns, 5 min) model claude-haiku-5-5, ladder 1, tokens in/read/write/out 30/465566/41127/19637
  2026-12-02 23:23:04 WARN: job f3 used 36 turns, over its cap of 35 (its own checks passed; accepted)
  2026-12-02 23:23:04 phase: tests-first (worker took 489s)
  2026-12-02 23:23:12 tests-first ok: tools/tests/fixtures/brief-check/test-imports-pkg-missing/test/b_test.dart fails on the old code
  2026-12-02 23:23:13 tests-first ok: tools/tests/fixtures/brief-check/test-imports-pkg-ok/test/b_test.dart fails on the old code
  2026-12-02 23:23:15 tests-first ok: tools/tests/fixtures/brief-check/test-imports-read-forms/test/a_test.dart fails on the old code
  2026-12-02 23:23:18 phase: check (tests-first took 14s)
  2026-12-02 23:23:30 combined check: the tools suite runs (a job changed a file under tools/)
  2026-12-02 23:23:30 selftest scope: every script (a changed file is check.sh)
  2026-12-02 23:23:51 STOPPED: checks failed on the combined tree after f1 f2 f3: analyze cannot be fixed by a retry
