# tune5 t0 report: tools/sim/*_test.dart run with `dart run`

## Summary

What changed: a touched `tools/sim/*_test.dart` file is no longer sent to `dart test` (mine.sh) or
`cd "$tmp/$pkg"` + `dart test` (run-steps.sh tests_first). Both now run it with `dart run` from the
repository root (pass = exit 0), the way tools/tests/sim-test.sh does. Package tests are unchanged.

Files changed:
- tools/mine.sh: new `run_sim_test` (one OK/FAILED line per file, counted in `tested`/`failed`);
  `run_tests` sends `tools/sim/*_test.dart` to it and leaves them out of the package's `dart test` list;
  a package whose only touched tests are sim files runs no `dart test`.
- tools/run-steps.sh: line 87 (tests_first) only: `tools/sim/*_test.dart` runs `dart run "$t"` from `$tmp`;
  everything else as before. Still 249 lines (run-jobs-split-test: sizes hold).
- tools/tests/sim-steps-test.sh (new, exempt: a shell test): 5 cases, stub dart and flutter.

Test counts seen in this job:
- sim-steps-test on the old code: 4 of 5 FAIL (red). On the new code: 5 of 5 PASS (green).
- mine-test.sh: 17 case(s) passed.
- run-jobs-split-test.sh: 13 case(s) passed.
- tools/mine.sh: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no .dart file in the change list).

Decisions:
- Sim files are matched by `tools/sim/*_test.dart`, the same glob as tools/tests/sim-test.sh.
- The sim run in mine.sh uses the `$root` folder as its directory, so `dart run` gets the repo-relative path.
- In run-steps.sh the case statement sits on the existing line 87; a new line would have broken the
  run-jobs-split size check (fewer than 250 lines), and the line is about 200 columns, as lines 80 and 97 already are.

Self-check (review-rules part A):
1. Host setups: n/a, no app code; the shell tests use stub dart/flutter only.
2. Kept state: none. The temp folders are removed by the test's trap.
3. Combination with other states: n/a; the change is in the test runner only.
4. Folder and allow: only the allowed files changed.
5. Stops: none needed. The runner's own stop on a passing new sim file is tested (case 5).
6. Looks: n/a, no UI.

## Red run (old code, before the change; abridged: the stderr noise of git and grep is left out)

```
FAIL a touched tools/sim test runs with dart run from the root, not as a package test, and passes
    | OK tests .
    | RESULT: ok: 1 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested
FAIL a touched tools/sim test that exits 1 prints FAILED tests and mine.sh exits 1
    | OK tests .
    | RESULT: ok: 1 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested
PASS a touched package test still runs with flutter test or dart test, and no sim script runs
FAIL a new tools/sim test that fails on the old code is a tests-first ok, run from the worktree root
    | NOTE: tests-first ok: tools/sim/x_test.dart fails on the old code
    | (cd: ...tools/sim/x_test.dart: Not a directory)
FAIL a new tools/sim test that passes on the old code is a finding and stops the runner
    | NOTE: tests-first ok: tools/sim/x_test.dart fails on the old code
4 of 5 case(s) failed
```

## Green run (new code)

```
PASS a touched tools/sim test runs with dart run from the root, not as a package test, and passes
PASS a touched tools/sim test that exits 1 prints FAILED tests and mine.sh exits 1
PASS a touched package test still runs with flutter test or dart test, and no sim script runs
PASS a new tools/sim test that fails on the old code is a tests-first ok, run from the worktree root
PASS a new tools/sim test that passes on the old code is a finding and stops the runner
5 case(s) passed
```

Values the cases expect: the sim pass case ends with `1 package(s) tested`; the package case ends with
`2 package(s) tested` (app and pure); the tests-first cases check the stub log line
`dart run tools/sim/x_test.dart @ <worktree>/old-<pid>` and the notes `tests-first ok` / `FINDING` / `STOP`.

Flutter detection: mine.sh detects Flutter by pubspec `flutter:`/`flutter_test:` lines, run-steps.sh by
`sdk: flutter` (left as it is).

## Questions and suggestions

1. The mine.sh header (lines 2-4 and 13-17) still says "one dart test/flutter test per package"; it is now
   true only for package tests. Left unchanged, since the brief says nothing else in the file changes.
2. The test's temp git repos print CRLF warnings and tests_first's `grep` prints a missing-file message
   (s1.md); both are harmless and come from the existing runner code, which was not changed.
3. Line 87 of tools/run-steps.sh is long; a later job could move the sim choice into a helper function
   once the file has room (it is at 249 of 250 lines).

## Commit message — a draft

tools: run tools/sim tests with dart run in mine.sh and tests-first

A touched tools/sim/*_test.dart file is a plain script, not a package test, so mine.sh and the
runner's tests-first step now run it with `dart run` from the repository root (pass = exit 0), as
tools/tests/sim-test.sh does. Package tests still run with dart test or flutter test.
tools/tests/sim-steps-test.sh covers both paths with stub dart and flutter (5 cases, red before).

## Status row

tune5 t0 done: mine.sh and run-steps.sh tests_first run tools/sim/*_test.dart with dart run (sim-steps-test 5/5, mine-test 17, split 13 pass). Open: the mine.sh header still says dart test per package.

## Delete

- none
