# Review of wave5 (f3): plan1 f3, commit c7cf220b

## Summary

Verdict: small fixes. Counts: must 0, should 2, could 3.
Top findings:
1. C18 (`docs/test/system-test-plan.md:142`) claims "landscape shop cards fit" with no cite.
2. `docs/briefs/m17/plan1/f3-report.md:1`: the report has no review-rules part A self-check.
3. C11 (`docs/test/system-test-plan.md:135`) Must see is narrower than the code it cites.
Checked and true: all 10 cites in C10-C19 point at the behaviour they name; the intro line matches C11 and C15; the C19 Escape binding exists at `night_scoreboard_screen.dart:181-183`; the diff is one hunk (C7-C19 area), so C1-C9, section 0 and section 6 are untouched.

## Findings

- **should** docs/test/system-test-plan.md:142 C18 says "landscape shop cards fit" with no cite and no test named in the row → add the cite of the code that lays out the landscape cards, or write "no line found" in the row (the job's own report points at `local_shop_panel_test.dart:351`, which I did not read).
- **should** docs/briefs/m17/plan1/f3-report.md:1 the report has no part A self-check (guidelines §11 asks for one line each on A1-A6, "not affected" counts) → add the six lines; for a docs-only job most are "not affected" with the reason.
- **could** docs/test/system-test-plan.md:135 C11 Must see "The screen stays on while a controller is connected" omits the host case that the cited code also does (`packages/party_host/lib/src/keep_awake.dart:35`, `keepAwakeWhileHostingProvider`) → add "or, on a host that asks for it, while it hosts", or say in the row that the host case is not covered.
- **could** docs/test/system-test-plan.md:137 C13 cite `city_stop_view.dart:138-145` builds the `CityHudInfo` data; the drawing of title, dial and legend is in the HUD widget it is passed to, which the row does not cite → add that widget's paint line (I did not read it, so I cannot give its line).
- **could** docs/test/system-test-plan.md:121 the intro line uses "partly" (also in C4, C10) without saying what it means → add one clause to the intro that defines "partly".

## Decisions to confirm

- C10 "partly" (`docs/test/system-test-plan.md:134`): the job kept it, but `night_grace_save_test.dart:66` asserts `isHere` false and `:61` the roster, so the test covers the whole Must see; the owner may want "yes" (the job's Q1).
- C11 rewrite (`:135`): the job chose the controller wording, not the host case; see the could finding above (the job's Q2).
- C19 (`:143`): the Escape binding is cited at `night_scoreboard_screen.dart:181-183`, not in the beat widget; tests for it should target the scoreboard screen (the job's Q4). Consistent with the code.
- C13 and C16 (`:137`, `:140`) cite the same range 138-145 for different facts (HUD data and `locked:` at :143); accepted, but the reader has to look at the line to tell them apart.

## Could not check

- `tools/mine.sh` result in the f3 report ("RESULT: ok") was not re-run by me; the job changed no Dart, so a re-run would not add evidence.
- `packages/party_host/test/local_shop_panel_test.dart:351` (landscape cards) — not read.
- The HUD widget that draws title, dial and legend — not named in the job, not read.
- `city_audio.dart:185` is the generic `onEvent` path; I did not check the event-to-sound map that makes those sounds the stingers.
- `docs/briefs/m17/plan1/run-findings.md` exists; its only line is about f1 (no Summary block), nothing about f3.
- `docs/coding-guidelines.md` and `docs/review-rules.md` read in part (first 120 and 56 lines); the rest was not needed for a docs-only diff.
