# k4 report: brief-check FAILs a test file's import that is in neither allow: nor read:

## Summary

STATUS: stopped. The rule and its tests are written and green under `tools/tests/brief-check-test.sh`, but `tools/mine.sh` stays red on the tests step, which I cannot fix inside this job's allow: (details below).

What changed:
- New `tools/brief-check-imports.sh` (51 lines): `resolve`, `read_of`, `imports_check`. For each `*_test.dart` in a job's allow: or NEW do: lines, it reads the `import '...'` and `import 'package:party_host/...'` lines, resolves them, and FAILs with `test-imports <job>: <test file> imports <path>` when the path is not allowed and not a read: entry.
- `tools/brief-check.sh`: `imports` added to the source list, and one guarded call `imports_check` after the `workers_check` line. Nothing else changed.
- `tools/tests/brief-check-test.sh`: cases 9 and 10 added.
- Fixtures `test-imports-missing` and `test-imports-ok`: a batch with one job `t1` (`batch/waves.txt`, `batch/t1.md`), `test/a_test.dart` importing `../lib/a.dart`, and `lib/a.dart`.

Decisions:
- The fixture briefs carry `tests-first: exempt fixture: the brief only feeds the test-imports rule`, because the testonly WARN would otherwise break the exact RESULT line of case 9.
- `resolve` collapses `.` and `..` by string splitting. The first version used IFS splitting on the literal `/` and did not collapse anything; the red-then-green cases caught it.
- The read: parser drops a ` (...)` note and a `:<from>-<to>` range, as the brief asks.

## Checks

Red run (before the rule existed), `bash tools/tests/brief-check-test.sh`:
```
FAIL a test file importing a lib file in neither allow: nor read: FAILs with rule test-imports
    | WARN testonly t1: its allow: holds only test files and no tests-first: exempt line
    | RESULT: ok: 1 job(s), 1 WARN
```
The line `FAIL test-imports t1: test/a_test.dart imports lib/a.dart` was missing, as expected. The red run was done before the `tests-first: exempt` line was added to the fixture brief.

Green runs:
- `bash tools/tests/brief-check-test.sh`: `RESULT: ok: 12 case(s) passed`. Case 9 output: `FAIL test-imports t1: test/a_test.dart imports lib/a.dart` with `RESULT: FAILED: 1 FAIL, 0 WARN (1 job(s) checked)`. Case 10 (`test-imports-ok`): rc 0, no `FAIL test-imports` line.
- `bash tools/tests/brief-check-workers-test.sh`: all cases PASS, then four `HIT` lines from other jobs' briefs (`remoteshop1a/r1.md`, `cityS1/s1phone.md`, `hud4c/r.md`) and `corpus: done`. These HITs are in briefs I did not touch and are not from this change; I did not check whether they were there before.
- `tools/mine.sh`: `dart analyze` clean after the `A();` fix in both fixture tests. `tests .` FAILS: `loading tools/tests/fixtures/brief-check/test-imports-missing/test/a_test.dart — No tests ran. No tests were found.`
- `dart analyze` on Dart files: no Dart files changed by me, so none to check.

Line counts: `tools/brief-check-imports.sh` 51 lines; `tools/brief-check.sh` 317 lines (under the 380 limit); `tools/tests/brief-check-test.sh` 145 lines.

Self-check (R part A): items 1-6 do not apply; this is a shell tool with no host, state, UI, or lib/ code. The test that shows the rule is case 9 (FAIL) and case 10 (pass).

## Blocked

`tools/mine.sh` runs `dart test` on every touched `*_test.dart`, and the brief requires a fixture named `test/a_test.dart`. A fixture test has to contain a `test(...)` call, which needs `package:test`. The root `pubspec.yaml` (`name: game_controller_workspace`) has no `test` dependency, so the file cannot be made to run as a test without changes outside this job's allow:. I did not add a pubspec or a dependency, and I did not weaken the check.

## Questions

1. Should `tools/mine.sh` skip the tests step for `tools/tests/fixtures/` (or only run a `*_test.dart` that has a `test(` call)? That is a file outside this allow:, so I have not touched it.
2. Or should the fixture test be renamed so mine does not treat it as a test (the brief names `test/a_test.dart`, so this is your call)?
3. The header of `tools/brief-check.sh` lists the rules; it does not yet name `test-imports`. The brief said to leave that file to one source line and one call line, so I did not add it. Should it be added in a later job?

## Suggestions

- The `workers` HIT lines above are worth a look by whoever owns those briefs, since the workers rule reports them.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

brief-check: FAIL test-imports when a test imports an unnamed lib file

A test file the job allows (allow: or a NEW do: line) that imports a
lib file neither allow: nor read: names now FAILs with rule test-imports.
The rule lives in tools/brief-check-imports.sh and is sourced and called
like the other rules. Fixtures test-imports-missing and test-imports-ok
and cases 9-10 of brief-check-test.sh show the FAIL and the pass.

## Status row — one line for the milestone's STATUS.md: what is now done, and what is open.

k4: test-imports rule written and green in brief-check-test.sh (12/12); open: tools/mine.sh tests step fails on the fixture test/a_test.dart (no package:test) and needs a decision on mine.sh or the fixture name.

## Delete

- none
