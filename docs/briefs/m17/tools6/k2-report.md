# tools6 k2 — report

## Summary

k2 asked for two small fixes: `run-wire-test.sh` unsets `WORKER` and `MAX_JOBS`, and `brief-check` FAILs a Haiku brief (no model line, or `model: haiku`) whose `turns:` is above 35. Both are done and checked. No other brief-check rule changed and no existing brief file was edited.

Files changed (all within `allow:`):
- `tools/tests/brief-check-rules-test.sh`: three new cases (`turns-haiku-36-fails`, `turns-haiku-35-ok`, `turns-sonnet-50-ok`) and the header comment updated for the turns rule.
- `tools/brief-check-rules.sh`: new `turns` FAIL in `rules_check` (Haiku or empty model, `turns` above 35); header comment updated; the sonnet branch is unchanged except that it reuses the local `t`.
- `tools/tests/run-wire-test.sh`: `unset WORKER MAX_JOBS` added after the `RUN_*` unset block, before `cd`.
- `docs/briefs/m17/tools6/k2-report.md`: this report.

Red and green (tests first):
- Red, before the rule change: `FAIL turns-haiku-36-fails (rc 0)`. The other 11 cases passed, so 36 on a Haiku brief was accepted.
- Green, after the change: all 12 cases `PASS` (the 9 old ones and the 3 new ones).

Unset lines, quoted as written:
- `tools/tests/run-wire-test.sh` line 25: `unset WORKER MAX_JOBS`
- `tools/tests/run-wire2-test.sh` line 22: `unset WORKER MAX_JOBS`
As the brief asked, there was no red run for the unset line.

`bash tools/tests/run-wire-test.sh 2>&1 | tail -n 30` (run once): `RESULT: ok: 12 case(s) passed`, with every case `PASS`. Elapsed seconds were not measured (the command was only piped through `tail`); the 120 s limit was not hit. Git printed LF/CRLF warnings on the working copy; these are not test failures.

`tools/mine.sh 2>&1 | tail -n 30`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. No `.dart` file was changed.

Self-check (review-rules part A): this is a tools-only job with no host, state or look, so items 1-3 and 6 do not apply. Item 4: only the `allow:` files changed. Item 5: nothing needed a stop. The turns rule is shown by `turns-haiku-36-fails`, `turns-haiku-35-ok` and `turns-sonnet-50-ok`. The unset is shown by the 12/12 run-wire result.

## Questions

1. The turns check uses `[ "${t:-0}" -gt 35 ] 2> /dev/null`, so a non-numeric value such as `turns: about 50` on a Haiku brief passes silently. Should it FAIL instead?
2. A brief with `model: opus` and `turns: 50` gets only the model FAIL, not the turns FAIL. This is intended, since the turns rule is only for Haiku or empty models; please confirm.
3. The new unset line sits after the `RUN_*` unset block, not at the position of `run-wire2-test.sh:22` (which is after its own unset block). Both are equivalent; say if you want the exact position.

## Suggestions

- Consider a test for a Haiku brief with no model line and `turns: 36`, so the empty-model branch of the rule has its own case (the brief asked for three cases only, so I did not add it).

## Commit message — a draft

tools: FAIL a Haiku brief over 35 turns; unset WORKER in run-wire-test

Brief-check now FAILs a brief whose model is haiku (or unset) and whose turns: is above
35, because a Haiku job is capped at 35 turns and an over-limit job must be split.
Sonnet briefs are not checked. Tests: three new cases in brief-check-rules-test.sh;
36 failed before the change and all 12 pass after it.
run-wire-test.sh now unsets WORKER and MAX_JOBS like run-wire2-test.sh, so a caller's
worker settings cannot reach the nested runner.

## Status row

tools6 k2: done — Haiku brief turns above 35 FAIL in brief-check (3 tests, red then green); run-wire-test unsets WORKER/MAX_JOBS (12/12). Open: turns value that is not a number passes silently (question 1).

## Delete

- none
