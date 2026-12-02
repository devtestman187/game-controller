## Summary

STATUS: stopped at a TIMEOUT. `bash tools/tests/run-stops-test.sh` exceeded the 120 s test-script limit (the job's limit, per the brief's owner line) and is still running in the background (task bxw0xwme5). Its result is not known; the brief says stop, so I did not run it again.

Changes (all inside allow:):
- tools/tests/run-stop-test.sh: `max=${STOP_MAX_LINES:-40}` before the repair-quotes case, which now uses `-le "$max"` where it had `-le 40`; new case `repair-cut` (regression guard: old code already cut here) with max-9 FAIL lines, expecting `  (+2 more)`, the line `    FAIL case 29`, no `    FAIL case 30`, and at most max lines.
- tools/tests/run-turn-cap-test.sh: regression-guard comments on cases 2 and 3; new Case 4 `turn_case at_cap_other 30 30 2` expecting RETURN 0 and no "over its cap" note (regression guard).
- tools/run-stop.sh: header (:9-14) rewritten to 6 lines and now names the FAIL/TIMEOUT quotes at most STOP_MAX_LINES - 10 then "(+N more)"; three readonly named values after STOP_COL: STOP_QUOTE_RESERVE=10 (:142 qmax), STOP_TAIL_RESERVE=9 (:148 tail_cap), STOP_ROOM_RESERVE=7 (:162 room). No behavior change.

Test runs (after the test edits, before the code change, both scripts were run once):
- run-stop-test.sh before code change: `RESULT: ok: 40 case(s) passed` (repair-cut and the -le "$max" case PASS on the old code: regression guards).
- run-turn-cap-test.sh before code change: `PASS at the cap with another result is not over the cap`, `RESULT: ok: 4 case(s) passed`.
- run-stop-test.sh after code change: `RESULT: ok: 40 case(s) passed`; the case line reads `PASS more FAIL lines than the quote budget are cut with (+2 more) within STOP_MAX_LINES (40 lines)`. Re-run after the one-line wrap of the repair-cut `if` (the wrap changed no logic): `RESULT: ok: 40 case(s) passed`.
- run-turn-cap-test.sh after code change: `RESULT: ok: 4 case(s) passed`.
- run-stops-test.sh: TIMEOUT at 120 s in the foreground, moved to background. The background run then completed with exit 0: `RESULT: ok: 28 case(s) passed` (output file bxw0xwme5, 28 PASS lines, last PASS: "the runner starts the worker with </dev/null"). Its duration is not in the output file; it ran beyond 120 s.
- tools/mine.sh: not run (the job stopped at the timeout).
- dart analyze: no .dart file changed.

Computed values: max = 40, qmax = 30, FAIL lines in the cut case = max - 9 = 31, shown = max - 11 = 29, more = 2.

Decisions: header kept at 6 lines so `usage()` (sed 2,27) still prints the env-knob block; the knobs stay env-settable and the new named values are readonly (fixed by layout).

## Self-check (review-rules part A)
1. Host setups: not affected (shell tool only); run-stop-test covers the runner's STOP.md for every class.
2. Start/end of state: not applicable; STOP.md replaced ("an old STOP.md is replaced").
3. Combinations: not applicable.
4. Paths: only the allow: files changed.
5. Stop: the run-stops-test TIMEOUT is the stop; named above.
6. Looks: not applicable.

## Hand-over
- Check run-stops-test: look at the background output file (C:\Users\mrman\AppData\Local\Temp\claude\6376d1ce23c1a032\166d4b12-a7a2-4782-853d-fbff84dce5bb\tasks\bxw0xwme5.output) or re-run it with a longer owner-approved limit; the brief's limits stay.
- Run tools/mine.sh once (format check) before commit.

## Commit message — a draft
tools6 fx3: run-stop header and named reserves, cut and turn-cap guards

Header of run-stop.sh names the FAIL/TIMEOUT repair quotes. The
quote, tail and room offsets become readonly named values (no
behavior change). run-stop-test gets a repair-cut case that uses
STOP_MAX_LINES; run-turn-cap-test labels cases 2 and 3 as regression
guards and adds at_cap_other. Both new cases pass on the old code.

## Status row
fx3: header, named reserves and the two new test guards are in and their two test scripts are green (40 and 4 cases); run-stops-test passed 28 cases in the background run but exceeded the 120 s limit; open: tools/mine.sh has not been run, and the 120 s limit on run-stops-test needs an owner decision.

## Delete
- none

## Questions
1. Is run-stops-test expected to finish within 120 s? It timed out here; should the owner raise that limit or split the script?
2. The brief's review step asks for a diff review; not done, since the job stopped at the timeout.
