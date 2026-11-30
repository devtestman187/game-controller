# wave6 review (f5, hud4c): report

## Summary
Verdict: small fixes
Counts: must 0 · should 2 · could 3
1. SPEC.md still pins the old legend (780, 150 high, 470 wide phone) and the 420 phone deviation; f5 changed them (see Findings).
2. f5-report.md has no part A self-check (A1 to A6), which review-rules.md requires of every job.
3. The f5 decisions move the legend top and height on TV and tablet too; the report does not show those frames needed it (see Decisions).

## Findings
- **should** docs/briefs/m17/hud4c/SPEC.md:22 Legend is still pinned at (48,780) 360x150 and 470x150; the code now has top 784, height 146, phone width 380 (city_hud.dart:29, :31, :32) → update the SPEC rect line, and the provisional pick at SPEC.md:33 (phone 420) and the deviation at SPEC.md:30 (phone 420), to the new numbers, or record the change as a decision.
- **should** docs/briefs/m17/hud4c/f5-report.md:1 The report has no part A self-check (host setups, kept state, state combinations, folder, stop, every look), which review-rules.md:8 and coding-guidelines.md §11 require → add the six one-line answers, each with its test, from the banner and pill tests in city_hud_real_font_test.dart.
- **could** packages/party_host/test/city/city_hud_real_font_test.dart:62 The `_banner()` GateBanner helper is now copied in four test files (also hud4c_render_test.dart:95, city_hud_mount_test.dart:79, stop_view_test.dart:90) → move it to one shared test support file and import it in all four.
- **could** docs/briefs/m17/hud4c/f5-report.md:16 The report gives no computed values after the change ("I did not read the new legend rect numbers"), while coding-guidelines.md §9 asks for every computed value → list the new legend rect and its margin to the Plaza pill and the nearest gate marker, for the phone frame with the banner.
- **could** docs/briefs/m17/hud4c/run-findings.md:5 Run finding says f5's report has no Summary block in its first 40 lines; the f5 report starts with its STATUS line and has no Summary → keep this as a report-format note for the runner; no code change.

## Decisions to confirm
- city_hud.dart:29 and :32 Legend top 780 to 784 and height 150 to 146 apply to every frame (TV, tablet, phone), not only the phone; the brief's reason is a gate marker that met the card top, and the report does not say which frame that was. Confirm the TV and tablet change is needed, or limit it to the phone.
- city_hud.dart:31 Phone legend width 420 to 380 is a further deviation from SPEC's 470; the text fit at 380 is checked only by the existing legend tests (no overflow), not by a new test. Confirm the owner accepts 380.
- city_hud_test.dart:107 The new pins (784, 380 phone, 146) are asserted from the same numbers as the lib change, so they only prove the constants, not the clearance; the clearance rests on city_hud_real_font_test.dart (the banner loop).

## Could not check
- Test results: the report's "31 tests" and "tools/mine.sh is ok" were not re-run here (this review runs no tests; hud4c_render_test rewrites PNGs).
- Gate marker clearance "about 3 units" and the "0.8 px" before the change: no numbers in the code or the tests beyond the comment at city_hud.dart:27.
- Whether the real-font banner loop fails on the old code: the report's before-numbers (legend 161.2 to 276.7 against a pill at 267.2) are from the worker's run, which I did not repeat.
- Whether the legend text fits 380 units on every look: no overflow test was read beyond the existing legend tests.
- Lines of the new code within 120 columns: checked with a grep for lines over 120 characters in the four changed files; none found.

## Commit message
hud4c wave6 review: report on the f5 legend fix (no code change)

Review of the f5 job (phone legend vs Plaza pill in the banner frame).
Findings: SPEC.md still pins the old legend numbers; f5-report.md has no
part A self-check; the legend top and height change applies to TV and
tablet too (decision to confirm). No code or test changed by this review.

## Status row
hud4c wave6 review (f5): report written, verdict small fixes (2 should, 3 could); open: SPEC legend numbers, f5 self-check, TV/tablet legend decision, shared GateBanner test helper.

## Delete
- none
