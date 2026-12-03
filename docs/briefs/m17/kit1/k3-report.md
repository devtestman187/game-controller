# k3 report: brief-check FAILs `dart run` and `dart format` in numbered do: lines

## Summary

- Tests first: six cases added after `sentence-break` in tools/tests/brief-check-workers-test.sh. The red run showed the two banned cases passing through (rc 0).
- Rule: new `WORKER_CMD` (case-insensitive, `\bdart (run|format)\b`) checked in `workers_check` on the same masked text, with the same negation and backtick rules as the other words. A hit reports `worker-cmd <job>: do: line <n> asks for <command>: <line, 120 chars>`.
- The existing `worker` rule and its `FAIL worker <job>` text are unchanged. `bash tools/fmt.sh` and `bash tools/tests/<name>-test.sh` lines still pass.
- Dart files: none changed, so `dart analyze` has nothing to check.
- The test script ends with all cases PASS, real_ k1/k2/k6 PASS, corpus done.

## Files changed

- tools/tests/brief-check-workers-test.sh: six cases (`worker-dart-run`, `worker-dart-format`, `worker-sim-test`, `worker-fmt-sh`, `worker-dart-run-negated`, `worker-dart-run-quoted`) after `sentence-break`.
- tools/brief-check-workers.sh: header comment gains "dart run or dart format" (re-wrapped to stay under 120 columns); new `WORKER_CMD` pattern; a third `grep -obiE "$WORKER_CMD"` in the `hits` pipeline (split over two lines to stay under 120 columns); `label` local, set to `worker-cmd` when the hit starts with `dart `, else `worker`, used in the `fail` call.
- docs/briefs/m17/kit1/k3-report.md: this report (new).

## Red run (tests first, before the rule change)

```
FAIL worker-dart-run (rc 0)
    | RESULT: ok: 1 job(s), 0 WARN
FAIL worker-dart-format (rc 0)
    | RESULT: ok: 1 job(s), 0 WARN
```

The other four new cases (`worker-sim-test`, `worker-fmt-sh`, `worker-dart-run-negated`, `worker-dart-run-quoted`) passed already, since they are allowed or negated lines.

## First attempt (not green)

My first rule change reported the hit with the existing `worker` label, so the two cases printed `FAIL worker-dart-run (rc 1)` and `FAIL worker-dart-format (rc 1)`: the wanted text `FAIL worker-cmd j` did not match `FAIL worker j: ...`. The fix was to label dart hits `worker-cmd` and leave the other hits on `worker`.

## Green run (after the label fix)

```
PASS worker-dart-run
PASS worker-dart-format
PASS worker-sim-test
PASS worker-fmt-sh
PASS worker-dart-run-negated
PASS worker-dart-run-quoted
PASS real k1
PASS real k2
PASS real k6
```

The output of the two banned cases shows the new label: `FAIL worker-cmd j: do: line 1 asks for dart run: Run dart run tools/sim/x.dart` and `FAIL worker-cmd j: do: line 1 asks for dart format: Run dart format lib`. Every earlier case still PASSes, and the corpus ends with `corpus: done`.

Wall seconds: not shown by the script.

## Corpus (false-hit check, not a failure)

New `dart format` hits in real briefs, now labelled `worker-cmd`:

- docs/briefs/m17/remoteshop1a/f1.md:4 (`dart format`)
- docs/briefs/m17/remoteshop1a/f2.md:2 (`dart format`)
- docs/briefs/m17/remoteshop1a/f3.md:3 (`dart format`)

docs/briefs/m17/remoteshop1a/r1.md:4 also has `dart run` after `RS1A_SIDE=a`, but the first hit on that line is the existing worker rule, so only one FAIL is shown per line. These briefs ask a worker to run the command; under the new rule they would FAIL in brief-check. Not edited (outside allow:).

## Checks

- `bash tools/tests/brief-check-workers-test.sh`: red run and green run as above.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no Dart files changed), run after the first change and again after the label fix.
- `dart analyze`: nothing to check (no Dart files).

## Self-check (review-rules part A)

1. Host setups: not applicable (script and test only).
2. Kept state: none.
3. Combination with other states: not applicable.
4. Stayed inside allow:.
5. Nothing stopped.
6. Looks: not applicable.

## Commit message — a draft

Ban dart run and dart format in worker do: lines

Brief-check now FAILs a numbered do: line that asks a worker to run
dart run or dart format, with the worker-cmd rule name. The check is
case-insensitive, uses word boundaries, and follows the same negation
and backtick rules as the other worker words. Tests added first in
brief-check-workers-test.sh, covering the cases and the negated and
quoted forms. No Dart files changed.

## Status row

k3 done: brief-check FAILs `dart run` and `dart format` in worker do: lines (rule worker-cmd); open: real briefs remoteshop1a f1-f3 (and r1) ask workers to run them.

## Questions

1. Briefs remoteshop1a f1, f2, f3 ask a worker to run `dart format`, and r1 asks for `dart run`. Should they be reworded (for example to `bash tools/fmt.sh`), or is the rule meant to FAIL them as written?
2. The brief's `case_` wanted text for the dart cases is `FAIL worker-cmd j`, and the rule emits `worker-cmd` only for dart hits, so the existing `FAIL worker j` text stays for every other rule. Confirm this split is what the owner wants.

## Delete

- none
