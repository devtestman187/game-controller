# f10 report: all shop cards visible at once on a landscape phone

STATUS: stopped at brief step 3. The new fit test still fails after (a)-(c). Nothing goes beyond those three.

## Summary

Done, as the brief's decision 2 (all layout choices are provisional, owner rule 4A):
- (a) `LocalShopCard` compact: title in `ToyType.frame.body`, then ONE second line: the reason when greyed, else the cost.
  No detail. No cost line on the picked card, because its title already carries the cost. The 12 dp floor stays.
- (b) `LocalRoadStrip` drops its heading and both pills in compact mode and keeps the cells. It reads a new small
  `LocalShopCompactScope` InheritedWidget (in `local_shop_card.dart`, which the strip already imports), set by the panel.
- (c) In compact mode the panel puts the title and the balance in one row (`Row` of two `Flexible`, ellipsis).
- The panel now decides compact from its OWN height (an outer `LayoutBuilder`), not from the card area: the strip and header
  sit above the card area and must know before it is measured. `localShopCompactHeightPx` is now 400 frame px of panel
  height (was 260 of card area). 400 was chosen because the gate-pick tests mount panels 392 and 452 high; 392 was
  compact before (card area under 260) and 452 was not, so 400 keeps both as they were.
- `_shortPanelHeightPx` in local_shop_panel_test.dart went 460 -> 280, so that test still reaches compact mode.

## Measured failure (new test, 3 cards in a 200 x 260 panel, scale 1.0)

Test: "on a landscape phone all three cards end above the lock button with no scrolling, in every look".
First failure, `HostLook.menu`, frame 640x360: the `road` (greyed Roadworks) card is `Rect.fromLTRB(0, 206, 96, 420)`;
the card area ends at 212 (the lock button's top). The card is 96 px wide and 214 px high: the test font is as wide as
tall, so "Roadworks" and "Road is finished" wrap to a few letters a line in a 96 px column. The cards still need about
210 px more than the area has. The same cause holds at 800x360 (the panel is 200 wide in both).
Other tests all pass; gate-pick tests pass after the threshold change.

Test-first: I wrote the code before the test, so I did not run the new test against the old code. The old code laid
the same panel out in one column with the old full cards, and the evidence in the brief (card 68 px under the panel)
says it fails there too.

## Questions

1. The panel is 200 px wide, so a two-column card is 96 px wide. Should the cards go one per row in compact mode (title
   and one line, at least 48 dp high, 3 rows = about 150 px), or should the panel get more width? Either is a design call.
2. Is the test font's wrapping too pessimistic for this fit test? With the real font "Roadworks" at 22 px is about
   100 px wide and still would not fit one 96 px card, so I think not.

## Commit message

flow4b f10: compact shop panel layout (unfinished, fit test red)

Compact panel (under 400 frame px high): cards show title plus one line
in body size, road strip keeps only its cells, title and balance share a
row. The compact test is now decided by the panel height. The new
landscape-phone fit test still fails; see the report for the numbers.

## Status row

f10 stopped: compact card, strip and header done; 3 cards still do not fit a 200 x 260 panel (Roadworks card 214 px high); needs a width or one-column decision.

## Delete

- none
