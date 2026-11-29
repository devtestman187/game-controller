# map3fix f4 — report: a number badge on every seat 1-8

## Files changed

- `packages/party_host/lib/src/city/art/city_character.dart` — `paintCityCharacter` now calls `_paintBadge` for every seat, not only `seat >= PlayerCharacter.lastSlot`. The badge text is still `seat + 1`. Two doc comments that said the badge is for seats 6+ or for "players 7 and 8" now say every seat. Ring, accessory, colour, token sizes, and `cityBadgeOffsetShare` / `cityBadgeRadiusShare` are unchanged.
- `packages/party_host/test/city/art/city_character_test.dart` — new test `every seat 0 to 7 paints a number badge disc at the badge centre, where the shadow alone is faint`. It was added first and failed on the base code (seats 0-5 have no badge there); it passes now.

The other four files in the allow list were not changed: no test in them pins the badge.

## Computed test values

- Head centre: foot (100, 150) raised by 0.9 × 30 = 27 → (100, 123).
- Badge centre: head centre + (30, 30) × `cityBadgeOffsetShare` (0.8) = (124, 147).
- Badge radius: 30 × `cityBadgeRadiusShare` (0.4) = 12 canvas units.
- Shadow ellipse: centre (100, 150), 54 × 18 wide and tall at 40% alpha. The badge centre (124, 147) lies inside it, so without a badge that pixel has alpha ≈ 0.4. The assertion is `alpha > 0.5`, which separates a badge from the shadow.
- Result on the base code: seats 0-5 fail (alpha ≈ 0.4). `mine.sh` reported the failure, which is the required failing-first step.
- Result now: 6 tests pass in `packages/party_host`.

## Self-check (R part A)

1. Host setups: the test renders via `paintCityCharacter` directly, which is the same path the TV and phone maps use (`city_overlay_painter.dart:127`, `city_marks.dart:233`). Not a host-specific branch.
2. Kept state: none; the paint is stateless.
3. Combinations: nothing new is kept, so the pause menu, away states, "Get ready", dropped link, results and leaving are unaffected.
4. Stayed inside the allow list.
5. No overstep.
6. Looks: the badge is still sized from the head radius (no fixed pixel height), so it scales with both the menu and the TV look.

## Questions

1. **Readability at the smallest token.** The smallest head is `cityMinTokenDiameterDp / 2` = 12 dp, so the badge radius is 4.8 dp and the digit font (`fontSize: radius`) is 4.8 dp. That is likely unreadable on a phone. The brief said to keep the radius share and font as now, and to change no token sizes, so I did not change them. Should the badge get its own minimum size (for example a dp floor like the head's), or should it be dropped below some head size? That is a design call.
2. **No "seats 1-6 have none" tests.** The brief asked me to update tests that said seats 1-6 have no badge. I found none in `packages/party_host/test/city`. The only mention is a comment at `city_character_test.dart:24` about the arc from 90° to 180°. The badge sits at 24°-66° on that circle, so that arc is still clear and the comment is still true. I left it alone.
3. **G9 test-file rule.** The coding rules say new tests go in a new file. The brief's allow list only permits `city_character_test.dart` for this, so I added the test there. A new file would need the allow list extended.
4. **"Head without it differs".** The new test checks that the badge pixel is opaque. It does not render the head without the badge to compare, because `paintCityCharacter` has no switch for it. That is enough to show the badge is drawn, but it is weaker than a true before/after comparison.

## Commit message — a draft

```
city: number badge on every seat 1-8

The seat number was drawn only for seats 7 and 8, so players 1-6 had
no number on the token. Draw the badge (seat + 1) for every seat; the
ring and accessory logic are unchanged. A new test checks every seat
0-7 paints an opaque badge at its centre, which failed before this
change for seats 0-5.
```

## Status row

- map3fix f4: done — every seat 1-8 draws its number badge (test `every seat 0 to 7 paints a number badge…` passes; failed on base). Open: badge readability at the 12 dp minimum head (4.8 dp digit), decision needed.

## Delete

- none
