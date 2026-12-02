# k6 report: STOP.md quotes TIMEOUT lines and the repair note quotes every FAIL and TIMEOUT

## Summary

- The INTERESTING pattern in tools/run-stop.sh and the pattern in tools/check.sh both gain `^ *TIMEOUT[ :]`. They stay equal.
- A check-failed or timeout stop now quotes every FAIL and TIMEOUT line of run-check.log in its repair note, each cut to STOP_COL. The quoted lines come right after the `repair:` line.
- The quoted lines take room from the run.log tail first. The tail keeps at least one line. The quotes are capped at STOP_MAX_LINES - 10 (the last one "(+N more)" when cut).
- The 30 s and 120 s limits are unchanged. No .dart file changed. No other file changed.
- Decisions:
  - "Quotes every line" means no de-duplication for the quoted block. The errors section still de-duplicates, so a repeated FAIL line can appear once in the errors section and again in the repair note.
  - The tail cap moved from before the input files to after the failing-lines count, so one block decides the tail. The NOTE text is the same.
  - Quotes are only added for the check-failed and timeout classes, as the brief names.

Self-check (docs/review-rules.md part A):
1. Host setups: not affected (shell-only tool; the test uses fixtures). Test: "a check stop quotes every FAIL and TIMEOUT line in its repair note".
2. Kept state: none; STOP.md is replaced atomically. Test: "an old STOP.md is replaced", "only STOP.md is added to the folder".
3. Combinations: the quoted block is per stop class; the other classes get no quotes. Test: "every class's repair names the digest section or a command" and the class cases.
4. Stayed inside allow: yes, four files listed below.
5. Stops: none needed.
6. Looks: no UI change; not applicable.

Test counts:
- Before the change (red): `bash tools/tests/run-stop-test.sh` gave `FAIL a check stop quotes every FAIL and TIMEOUT line in its repair note (15 lines)`, and `RESULT: FAILED: 1 of 39 case(s) failed`. The old code wrote 15 lines and did not put the TIMEOUT line in the repair note.
- After the change (green): `RESULT: ok: 39 case(s) passed`. The new case printed `PASS ... (20 lines)`. The count 20 is 4 head + 4 quoted + 5 failing-tests section (header + 4 errors) + 2 outside section (header + none found) + 5 run.log section (header + 4 lines) = 20.
- The script prints no timing, so no seconds are reported.
- `tools/mine.sh` printed `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`. It does not run shell tests, so the test was run on its own (above).

Grep of tools/tests for another test pinning the old pattern text: none. The matches for "Some tests failed" are fixture output in check-cache-test.sh, check-par-test.sh, mine-test.sh, run-wire-lib.sh and run-stop-test.sh; none asserts the pattern.

## Files changed

- tools/run-stop.sh: INTERESTING gets `^ *TIMEOUT[ :]`; new fail_lines(); the tail cap moved after the quote count; the quoted FAIL and TIMEOUT lines are added after the repair line for check-failed and timeout stops; the room formula counts the quoted lines.
- tools/check.sh: the interesting pattern gets the same `^ *TIMEOUT[ :]`.
- tools/tests/run-stop-test.sh: one new case, "a check stop quotes every FAIL and TIMEOUT line in its repair note", placed before the RESULT block.
- docs/briefs/m17/tools6/k6-report.md: this report.

## Questions and suggestions

1. The header comment of tools/run-stop.sh (lines 9-14) does not yet say that the repair note quotes the FAIL and TIMEOUT lines. I left it unchanged to keep the usage line range (sed '2,27p') right. Should the header be updated in a later job?
2. At STOP_MAX_LINES=10 the quoted block is empty (qmax is 0), so no quotes appear. Is that acceptable at the smallest limit?
3. The tail is now reduced silently except for the NOTE line. Should the NOTE also say how many quoted lines took the room?
4. The brief says the TIMEOUT line is "the exact word as selftest.sh prints it". selftest prints `TIMEOUT <script> (<n>s)` and `TIMEOUT: <script> exceeded <n>s`. The pattern `^ *TIMEOUT[ :]` matches both.

## Commit message — a draft

Quote FAIL and TIMEOUT lines in STOP.md repair notes

Add TIMEOUT to the interesting pattern in run-stop.sh and check.sh, so a
selftest timeout line is kept in STOP.md and in the failing-lines section.
A check-failed or timeout stop now quotes every FAIL and TIMEOUT line of
run-check.log in its repair note, each cut to STOP_COL. The quoted lines
take room from the run.log tail first, and the tail keeps at least one
line. Limits are unchanged. The new case fails on the old code (15 lines,
no TIMEOUT in the repair note) and passes now (20 lines, 39 cases).

## Status row

k6 done: TIMEOUT lines are kept in STOP.md and check.sh; check-failed and timeout repair notes quote every FAIL and TIMEOUT line (run-stop-test 39/39). Open: header comment of run-stop.sh not updated; quotes are empty at STOP_MAX_LINES=10.

## Delete

- none
