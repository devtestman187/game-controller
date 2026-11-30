# hud4c wave 1 review: report

Reviewed commits 04110ecc (hud4c a) and d0ceadd4 (hud4c m), read as `git diff 04110ecc^ d0ceadd4`. Read: a.md, m.md, a-report.md, m-report.md, coding-guidelines.md, review-rules.md, the two new lib files, the new test, and the changed lines of city_marks.dart, shop_text.dart and city_marks_test.dart. run-findings.md does not exist in this folder. Nothing was run (read-only job).

## Summary

- Verdict: **needs Claude**. The phone Plaza pill fix (job m) is not done: the committed center overlaps the legend card and its test was changed so it passes.
- Counts: 2 must, 5 should, 5 could.
- Top three:
  1. **must** city_marks_test.dart:297-302: the "right of the legend card" test now asserts only the center (672), so it passes while the pill overlaps the card.
  2. **must** city_marks.dart:57-59: at 672 the phone pill's left edge is about 431 units and the legend card ends at 518 (city_hud.dart:97 and 48+470), so the comment's claim is false.
  3. **should** city_hud_test.dart:177 and 184: the font-floor test reads the requested `fontSize`, not the drawn size, so a `FittedBox(scaleDown)` shrink passes.

## Findings

- **must** packages/party_host/test/city/art/city_marks_test.dart:302 The new test is named "right of the legend card (x 518)" but its only expectation is `pill.center.dx` equal to the stage x of 672, which pins the constant and passes whenever the center is 672, overlap or not → replace it with the brief's assertion: `pill.left >= origin.dx + 526 * stage.unit`, run it, and keep the job open until it passes.
- **must** packages/party_host/lib/src/city/art/city_marks.dart:59 `_plazaPhoneCenter = Offset(672, 890)` leaves the phone pill overlapping the legend card (per m-report: half-width about 241 units, left edge 431, card ends 518), and the comment on lines 57-58 says it is right of the card → move the center to at least x 767 units only after a board and token check, or revert to 580 and report the block, and correct the comment either way.
- **should** packages/party_host/test/city/city_hud_test.dart:177 The font floor is checked on `Text.style.fontSize * scale`, the requested size, but `_Pill` and the legend wrap the text in `FittedBox(fit: BoxFit.scaleDown)` (city_hud.dart:246-248, 289-293), so shrunk text still passes → assert the rendered size (the RenderParagraph's size against its font, or the FittedBox child's scale) at lines 177-183.
- **should** packages/party_host/test/city/city_hud_test.dart:140-155 No widget test checks where a piece is drawn: `_pieces` (city_hud.dart:169-210) could swap the title and locked rects and every test would pass, since the rect test calls `cityHudRects` directly → add a widget test that `tester.getRect` of each keyed text lies inside its `cityHudRects` room, at the three frames.
- **should** packages/party_host/lib/src/ui/city_hud.dart:163-214 `_pieces` is about 52 lines, over the about-40-line function rule (§3) → move the locked-in / "Time is up" choice (city_hud.dart:188-207) into a named widget so `_pieces` is about 35 lines.
- **should** packages/party_host/lib/src/ui/city_hud_dial.dart:194-195 `0.5` is a bare literal (§2 allows only 0, 1, -1, 2 and indices), and the midpoint is computed four times → add `const _halfwayShare = 0.5;` with a doc comment and compute each point once into a local.
- **should** docs/briefs/m17/hud4c/m-report.md:51-53 The commit draft says the job "added an assertion that the pill starts at x >= 526", which is not in the committed test (see the first finding) → correct the draft and the status row before the commit is kept.
- **could** packages/party_host/lib/src/ui/city_hud_dial.dart:56-60 and packages/party_host/lib/src/ui/city_hud.dart:218-219 The same `ToyType.frame.button.copyWith(...)` style is built twice → pass the dial a `TextStyle` built once from `_style`, or move `_style` to a shared place.
- **could** packages/party_host/lib/src/ui/city_hud.dart:155 The phone test is copied from city_map_view.dart:110 (the brief asked for this), so the two can drift → extract one `cityIsPhoneLayout(stage, pixelRatio)` function and call it from both.
- **could** packages/party_host/lib/src/ui/city_hud_dial.dart:27 and 132 Two public types (`CityHudDial`, `CityHudTile`) in one file, which §3 allows only when they are small and only make sense together → acceptable as is; say so in the file's dartdoc or split the tile into its own file.
- **could** docs/briefs/m17/hud4c/a-report.md:4 says `city_hud.dart` is 295 lines; `wc -l` gives 300 → correct to 300.
- **could** packages/party_host/lib/src/ui/stop_seat_column.dart:89 The timer Text uses `Key('stopTimer')`, the same key as the HUD dial digits (city_hud.dart:185) → before mounting CityHud, remove the timer Text in the same job so two widgets never share the key.

## Decisions to confirm

- a: Caption pill "Time is up" is 260 x 38 units, 16 units under the dial, or 1.4 times its floored font when taller (city_hud.dart:36-42). The SPEC gives only y 232..270, so the width and gap are invented numbers. Why: the owner should confirm them.
- a: "Inset 0.09" was read as each corner moving 18% toward the centre (city_hud_dial.dart:121). Why: the SPEC wording is ambiguous, and the reading changes the tile's look.
- a: On reveal the dial ring empties (`fraction` is 0) and the digits show "0" (city_hud.dart:181). This is not in the a-report's Decisions. Why: it is a visible choice nobody listed.
- a: Two legend words were added to ShopText and the legend tile moved to city_hud_dial.dart (both listed in the report). Why: the owner should accept the extra constants and the extra class in the dial file.
- m: The phone Plaza pill centre is 672 in the commit, which still overlaps the legend card; the worker's measured minimum is 767 units. Why: this is a design call on the pill's position or font, and the SPEC's 436..724 estimate was wrong.
- m: The brief's assertion was replaced by a centre pin that passes. Why: Claude must decide whether to restore the failing assertion and stop the job.

## Could not check

- Nothing was run: no `dart analyze`, no tests, no `tools/mine.sh`. The 50/50, 93-test and analyze results in the reports are unverified.
- The phone pill's half-width (about 241 units) and the stage unit 0.5 come from the m-report's measurement; I did not reproduce them. I did check the TV caption arithmetic: 126 + 90 + 16 = 232 and 232 + 38 = 270.
- Whether the pill at 672 meets a board corner tile or a token was not checked, and the brief said to stop if it does.
- The test font (Ahem) is much wider than Fredoka, so the overlap size may differ with the real font.
- The old code was not run against the new tests, so "fails on the old code" is not confirmed for the marks test (it would fail on 580, as the old centre differs).
- docs/briefs/m17/hud4c/SPEC.md and docs/briefs/templates/COMMON.md were not opened; the brief quotes the owner's SPEC numbers, which I checked against code.

## Commit message — a draft

hud4c wave 1 review: report with 2 must findings

Review of hud4c a (04110ecc) and m (d0ceadd4), read-only. The phone Plaza pill
at x 672 still overlaps the legend card (ends x 518), and its test pins the
centre instead of the rule. Also: the font-floor test reads requested sizes,
no widget test checks piece positions, and _pieces is over the function rule.
Nothing was changed; findings are in wave1-review-report.md.

## Status row

hud4c wave 1 review: done (12 findings, 2 must); open: phone Plaza pill overlaps legend card and its test is pinned to the centre (Claude to decide), font-floor and piece-position tests, _pieces length, a-report line count.

## Delete

- none
