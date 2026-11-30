## Summary

STOPPED at step 3. The move to (672, 890) is in, but the new assertion still fails, so the job is not done.

- Step 1 (done): added the test "the phone frame: the Plaza name pill starts right of the legend card, which ends at x 518 units" in city_marks_test.dart, with the constant `_pillLeftMinUnits = 526.0`. Run before the move: FAILED, left 289.4 px, needs >= 383.0 px.
- Step 2 (done): `_plazaPhoneCenter` in city_marks.dart is now Offset(672, 890), and its comment is rewritten.
- Step 3 (pins): city_marks_test.dart lines 216 and 233 moved from (580, 890) to (672, 890). The other pinned tests (city_gate_test, gate_anchor_search_test, city_overlay_painter_test, plus city_gate_head_test, which is not in allow:) use cityPlazaPillRect and have no numbers. Ran `flutter test` on all four: 50 of 50 passed.
- Step 4 (dart analyze): run by tools/mine.sh; its last run failed only on the new assertion, with no analyze findings reported.

Why the move fails the new assertion (measured, not guessed):
- Phone stage: fit of 1200x540 to 1920x1080 gives unit 0.5 and origin x 120.
- The phone Plaza pill is wide: its half-width is about 241 design units (36-unit font, "Center Plaza"). The SPEC estimated 144 (436..724), which is wrong.
- Pill left edge in units = (screen left - 120) / 0.5. At center 580 that is 338; at 672 it is 431. The legend card ends at 518, so the pill at 672 still overlaps it by about 87 units.
- For left >= 526 units the center must be at least 526 + 241 = 767 units (same font). At 767 the pill's right edge is about 1008 units. I did not test that position: it may meet the board's bottom corner or a token, and it is outside this brief.

Test values computed:
- Stage unit 0.5 px/unit; origin x 120 px.
- Pill left at center 580: 289.4 px. At center 672: 335.4 px. Required: 383.0 px.
- Phone clash test (no road token on the pill) still passes at 672 ("the phone frame: no road tile puts a token head or ring on the Plaza name pill").
- Phone pill stays inside the stage at 672 (passes).
- The TV pill is about 210 units wide (overlay test); the phone pill is about 482 units.

## Decisions

- Kept the new test name and its 526-unit bound from the brief, even though the bound is not reached at 672.
- Updated the two hard-coded (580, 890) pins in city_marks_test.dart to (672, 890), as the brief says.
- Did not change the font size, the pill padding, or the legend card: each is a design choice and not in the brief.

## Blocked

- The brief's target (672, 890) cannot satisfy its own assertion: the phone pill is about 482 units wide, so its left edge is at 431 units. This needs a decision (see Questions).
- city_gate_head_test.dart uses cityPlazaPillRect and is outside allow:. It passes, so no change is needed, but if the center moves it will need a look.

## Self-check (review-rules part A)

1. Host setups: phone host covered by the new test and the clash test; TV and tablet unchanged (their tests pass).
2. Kept state: none added.
3. Combinations: none; the pill is only placed, not changed in state.
4. Stayed inside allow:. Files touched listed below.
5. Stopped at the unresolved center: it needs a decision, see Questions.
6. Looks: the phone-frame test covers both looks (menu and TV, via the look loop); no fixed pixel height added.

## Hand-over

Next step: choose the phone pill's center (or its size). The minimum from the measured width is x 767 units at y 890; that needs a clash check on the board corner and tokens before it is used. Then the new assertion should pass.

## Commit message — a draft

hud4c m: move the phone Plaza pill right of the legend card (not yet green)

Measured on the phone frame, the Plaza pill (about 482 design units wide) at center x 672 still
overlaps the legend card (ends at x 518): its left edge is at 431. Moved the center from 580 to 672
and updated the two pinned positions, and added an assertion that the pill starts at x >= 526.
The assertion still fails; the center needs a decision (x >= 767 for that width).

## Status row

hud4c m: phone Plaza pill center moved 580 -> 672 (pins updated); open: the new "starts right of the legend card" assertion still fails, the pill is about 482 units wide, so the center needs to be at least x 767 (unchecked against the board) before it is green.

## Delete

- none

## Files changed

- packages/party_host/lib/src/city/art/city_marks.dart: `_plazaPhoneCenter` 580 -> 672, comment rewritten.
- packages/party_host/test/city/art/city_marks_test.dart: new assertion and `_pillLeftMinUnits`; pins (580, 890) -> (672, 890) at two places.

## Questions

1. Which center do you want for the phone Plaza pill? x >= 767 (y 890) clears the legend card at this font, but has not been checked against the board corner or tokens. Alternatively, a smaller phone font (currently 36 units).
2. Is the SPEC's phone pill estimate (436..724) wrong? It should be about 241 units wide each side of the center, not 144.
3. Should city_gate_head_test.dart (not in allow:) be added to the allow list for the next job? It uses cityPlazaPillRect.
