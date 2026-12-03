# rec1 f2 report: commit-record stub in the wave and worker-switch fixtures

## Summary

- Added a `tools/commit-record.sh` stub to the fixture `stubs()` in `tools/tests/run-wave-lib.sh`, after the commit-job stub. Body as in run-wire-lib.sh:137-140, except the log goes to `${STUB_RECORD_ARGS:-/dev/null}` so an unset variable does not fail the write.
- Added the same stub to `tools/tests/run-worker-switch-test.sh`, after its commit-job stub. The existing `chmod +x "$repo"/tools/*.sh` covers it in both files.
- No Dart files changed, so `dart analyze` has nothing to check. `tools/mine.sh` reported `0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`.
- Line counts after the change: run-wave-lib.sh 160, run-worker-switch-test.sh 192 (both under 300).

## Test runs (each run once, in this job)

| Script | RESULT line | Seconds (wall) |
|---|---|---|
| tools/tests/run-wave-refusals-test.sh | RESULT: ok: 4 case(s) passed | 43.0 (second run, for timing) |
| tools/tests/run-wave-refusals2-test.sh | RESULT: ok: 3 case(s) passed | 43.7 |
| tools/tests/run-wave-refusals3-test.sh | RESULT: ok: 2 case(s) passed | 61.5 |
| tools/tests/run-wave-refusals4-test.sh | RESULT: ok: 4 case(s) passed | 42.5 |
| tools/tests/run-wave-test.sh | RESULT: ok: 5 case(s) passed | 48.3 |
| tools/tests/run-worker-switch-test.sh | RESULT: ok: 6 case(s) passed | 38.8 |

The first run of run-wave-refusals-test.sh also printed `RESULT: ok: 4 case(s) passed` (its timing was not captured). All six are green and under 120 s. No case was trimmed.

## Self-check (review-rules part A)

1. Host setups: these are fixture tests of the wave and worker-switch runners, not a TV/phone build. Not applicable to the UI; the stub is used by the runner's save() path, which the refusals cases cover.
2. Kept state: the stub only appends to `STUB_RECORD_ARGS` when set and commits the given paths; it keeps no state of its own.
3. Combinations: the `STUB_RECORD_FAIL=1` refusal path is the one the refusal cases exercise (exit 2, which the runner reports as a record refusal).
4. Files: only the two allow-listed test scripts changed.
5. Stops: none.
6. Looks: not applicable, no UI.

## Questions

1. The wire-lib stub appends to `"$STUB_RECORD_ARGS"` without a default; I used `${STUB_RECORD_ARGS:-/dev/null}` as the brief asked. If a test expects the record args to be written, it must set the variable. None of the six runs needed that.

## Commit message — a draft

Give the wave and worker-switch fixtures a commit-record stub

tools/commit-record.sh is called by save() in run-jobs.sh, which has
no fallback. The two fixture builders in run-wave-lib.sh and
run-worker-switch-test.sh did not write that stub, so every case that
reached save() ended in a record-commit refusal. Add the stub with the
same body as run-wire-lib.sh, logging args to STUB_RECORD_ARGS when set.

## Status row

rec1 f2: done: commit-record stub added to the wave and worker-switch fixtures; six runner tests green. Open: none for f2.

## Delete

- none

## Hand-over

Changed: tools/tests/run-wave-lib.sh, tools/tests/run-worker-switch-test.sh, this report. Checks: six test scripts above all green; tools/mine.sh ran no Dart checks (no Dart files).
