# fx1 report: brief-check turns rule

## Summary

- Brief: docs/briefs/m17/tools6/fx1.md. Stage: tests first, then the rule change, then checks.
- `turns:` on a Haiku brief (or a brief with no model line) that is not a whole number now FAILs,
  naming the value. Before, `turns: about 50` passed silently because the numeric test errored and was hidden.
- The cap 35 is now the named value `HAIKU_MAX_TURNS=35` in tools/brief-check-rules.sh, used in the check and in the message.
- Sonnet rule unchanged. No other brief-check rule changed.
- Tests run:
  - tools/tests/brief-check-rules-test.sh: red before the rule change (`FAIL turns-haiku-about-50-fails (rc 0)`,
    the case passed silently); green after (14 of 14 PASS).
  - tools/tests/brief-check-test.sh: `RESULT: ok: 10 case(s) passed`.
  - tools/mine.sh: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`
    (no Dart file changed, so no analyze or format run applied; run once before and once after the comment fix).
- Decisions:
  - The non-digit test is `*[!0-9]*`, so a value with a trailing space (`turns: 35 `) also FAILs. Field strips a
    leading space and a `\r`, not a trailing space. Left as is; see Questions.
  - The regression guard `turns-no-model-36-fails` already FAILed on the old code; labelled in a comment as a guard.
- Self-check (review-rules part A):
  1. Host setups: not applicable (tooling job, no app code).
  2. Kept state: none; the rule is a pure check on brief text.
  3. Combinations: not applicable.
  4. Stayed inside allow: (two script files, this report).
  5. No stop needed.
  6. Looks: not applicable.

## Files changed

- tools/brief-check-rules.sh: `HAIKU_MAX_TURNS=35` named value with a doc line; the `turns:` rule for Haiku
  (and no model line) now checks the value is a whole number (FAIL names it) and is at most `HAIKU_MAX_TURNS`
  (message names the cap); header doc updated.
- tools/tests/brief-check-rules-test.sh: two new cases, `turns-haiku-about-50-fails` (FAIL expected; red on old code)
  and `turns-no-model-36-fails` (regression guard, comment says so); header comment updated.
- docs/briefs/m17/tools6/fx1-report.md: this report (new).

## Red and green runs

Red (before the rule change, after the new case was added):

```
PASS turns-haiku-35-ok
FAIL turns-haiku-about-50-fails (rc 0)
    | RESULT: ok: 1 job(s), 0 WARN
PASS turns-no-model-36-fails
PASS turns-sonnet-50-ok
```

Green (after the rule change): all 14 cases PASS, including `turns-haiku-about-50-fails` and `turns-no-model-36-fails`.

## Hand-over

Checks: tools/tests/brief-check-rules-test.sh green (14 PASS); tools/tests/brief-check-test.sh `RESULT: ok: 10 case(s) passed`;
tools/mine.sh ok. Only the two script files and this report changed.

## Commit message — a draft

brief-check: a non-number turns: on a Haiku brief FAILs; cap is HAIKU_MAX_TURNS

Haiku briefs were checked with a numeric test whose error was hidden, so
`turns: about 50` passed silently. The rule now FAILs any non-number turns:
on a Haiku brief (or a brief with no model line), naming the value.
The 35-turn cap is one named value, HAIKU_MAX_TURNS, used in the check and
in its message. Sonnet rule unchanged. Tests: two new cases in
brief-check-rules-test.sh, one red before the change.

## Status row

fx1 done: brief-check FAILs a non-number turns: on Haiku briefs; cap is the named HAIKU_MAX_TURNS=35. Open: whether a trailing space in turns: should be trimmed (now FAILs).

## Questions

1. A `turns: 35 ` value with a trailing space now FAILs. Should field trim trailing spaces, or should the rule keep FAILing?
2. tools/mine.sh reported 0 files, so it ran none of the touched .sh tests; the two test scripts were run directly. Should .sh tools be added to mine.sh's scope?

## Delete

- none
