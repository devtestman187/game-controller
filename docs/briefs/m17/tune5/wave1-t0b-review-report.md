# Review of wave1-t0b (tune5 t0b)

## Summary

- Verdict: small fixes
- Counts: must 1, should 0, could 0
- 1. The brief's red proof was not run: docs/briefs/m17/tune5/t0b-report.md:9 says so itself. Nothing yet shows the case fails on the old file.
- 2. The code fix is one line and correct: tools/tests/check-scope-test.sh:225 adds `env -u SELFTEST_ONLY`, matching the unset at :150.
- 3. Plain green run confirmed by me: `bash tools/tests/check-scope-test.sh` → `RESULT: ok: 14 case(s) passed`.

## Findings

- **must** docs/briefs/m17/tune5/t0b-report.md:9 The red run on the old file (step 2 of the brief, required by "show the red run in the report") was not done, so the new case has no proof that it fails without the fix → Claude runs `SELFTEST_ONLY=x-test.sh bash tools/tests/check-scope-test.sh` by hand on the old file (expect the case FAIL) and records the red and green `PASS`/`FAIL` lines in the report.

## Decisions to confirm

- `env -u SELFTEST_ONLY` on the one nested call (tools/tests/check-scope-test.sh:225) rather than a surrounding unset: it keeps the change to one call and is the brief's first option. Safe.

## Could not check

- not read: the red run on the old file: the `env SELFTEST_ONLY=x-test.sh bash ...` form needed approval and was not retried; no copy of the old file exists to run against.
- not read: `tools/mine.sh` result (`0 file(s) formatted ...`) claimed in t0b-report.md:8; not run by me.
- not read: docs/coding-guidelines.md and docs/review-rules.md in full; I relied on the worker extract in my standing prompt.
- not read: docs/briefs/m17/tune5/run-findings.md: it does not exist (read failed), so no run findings to check.
