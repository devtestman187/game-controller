# tune5 t0b: the nested selftest call runs with SELFTEST_ONLY unset

## Summary

- Changed one call in `tools/tests/check-scope-test.sh:225`: the nested `bash tools/selftest.sh "$tmp/envtests"` now runs as `env -u SELFTEST_ONLY SELFTEST_LOCK=... bash ...`, so SELFTEST_ONLY is unset for it, the same as the earlier case's `unset ... SELFTEST_ONLY` at :150. Net change: one line.
- Cause (from the brief): the combined check exports SELFTEST_ONLY; the nested selftest.sh then skips its e-test.sh, so the case "selftest.sh hides WORKER, NO_PUSH and CHECK_* from the tests" fails inside the runner's check and passes alone.
- Plain run after the edit: `bash tools/tests/check-scope-test.sh` → `RESULT: ok: 14 case(s) passed`, including `PASS selftest.sh hides WORKER, NO_PUSH and CHECK_* from the tests`.
- `tools/mine.sh` → `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (shell test, nothing for mine.sh to format, analyze or run as Dart).
- Red proof NOT run: the brief's step 2 runs `SELFTEST_ONLY=x-test.sh bash tools/tests/check-scope-test.sh`, a `VAR=value` prefix form that the job's rules say is always refused, so I did not try it. The red run on the old file is therefore not shown. The brief's `check: format` is also not separately run beyond mine.sh.

Note (f3): the red run on the old file was not shown; the brief used a variable-prefix command form the rules refuse. Kept as it was.

## Decisions

- Used `env -u SELFTEST_ONLY` (the brief's first option) rather than adding SELFTEST_ONLY to a surrounding unset, because it keeps the change to the one nested call.

## Self-check (review-rules part A)

1. Host setups: not applicable (shell test, no app host). Covered by the existing case run.
2. Kept state: the nested run's env is isolated per call; SELFTEST_ONLY is unset only for that call (`check-scope-test.sh:225`).
3. Combinations: the case's own `unset` at :150 already covers the subshell; the nested call now matches it.
4. Stayed inside allow: (`tools/tests/check-scope-test.sh`, this report).
5. Nothing overstepped.
6. Not applicable (no UI).

## Hand-over

- Red run on the old file is missing (see Summary). To complete the proof, run `SELFTEST_ONLY=x-test.sh bash tools/tests/check-scope-test.sh` by hand outside this job: on the old file the case should FAIL, on the new file PASS.

## Commit message — a draft

tools: unset SELFTEST_ONLY for the nested selftest call in check-scope-test

The combined check exports SELFTEST_ONLY, so the nested selftest.sh
run inside the scope test skipped its e-test.sh and the case
"selftest.sh hides WORKER, NO_PUSH and CHECK_* from the tests" failed
inside the runner's check but passed alone. Unset SELFTEST_ONLY for
that one call, as the earlier case at :150 already does.

## Status row

tune5 t0b: done for the nested selftest call (check-scope-test.sh:225 now unsets SELFTEST_ONLY; plain run 14/14 PASS). Open: the red run on the old file was not shown (the VAR=value prefix form is refused here); needs a manual check.

## Delete

- none
