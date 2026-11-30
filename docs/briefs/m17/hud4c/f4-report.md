# hud4c f4 report: STOPPED

The brief (step 3) says to stop when a test now says the pill meets a gate marker, and to write the pair and rects here. That happened, and a second clash showed up. Nothing was hidden or skipped.

## What was done

- `city_hud_real_font_test.dart`: both `skip:` arguments removed; check (a) is now "the phone Plaza pill does not meet the legend card rect". Run before the lib change, it failed (the proof): legend (81.0, 347.1, 251.6, 401.6) vs plaza (241.9 left).
- `city_hud.dart`: removed the `timeUp` rect, the `stopTimeUp` pill and their constants. `cityHudRects` lost its `pixelRatio` parameter, which only the caption used (an unused parameter is not allowed); all callers are in allowed test files and are updated.
- `city_marks.dart`: `_plazaPhoneCenter = Offset(296, 736)`, comment rewritten.
- Tests updated: `city_hud_test`, `city_hud_mount_test` (half width 144 → 196, `timeUp` room and special case removed), `stop_view_test`, `hud4c_render_test`, `city_marks_test` (pins 672,890 → 296,736; the "left edge clears 526" test became "centered at (296, 736), bottom above the legend top 780").

## Why stopped (tools/mine.sh, 5 failures in party_host)

1. **The pill still meets the legend card at (296, 736)** (`city_hud_real_font_test.dart`, phone frame 1200x540, menu look):
   - legend rect (81.0, 347.1, 251.6, 401.6)
   - plaza pill rect (105.4, 312.3, 236.6, 349.9)
   - They overlap by 2.8 px vertically (pill bottom 349.9, legend top 347.1) and 131 px of the pill lies over the card horizontally. The center y of 736 is about 7-8 stage units too low for the Fredoka pill height (37.6 px).
2. **Gate markers meet the Plaza pill at the new spot** (`city_gate_head_test.dart`, `gate_anchor_search_test.dart`), phone frames only:
   - Pill: name pill rect (147.4, 352.7, 388.6, 385.3) in the Ahem test font.
   - Gate markers covering it: pepper-park tile 0 (closed, open), pepper-park tile 2 (closed, open), pepper-park-lane tile 1 (closed, open). The committed anchor table gives these (-350, 10), (-320, 80) and (-190, 80); the search now wants (350, -40), (390, 0) and (-350, 0). That is, `gate_anchor_search_test` "every committed anchor is the search result" also fails.
   - Fixing it means changing the gate anchor table (not in the allowed files) or moving the pill again, which is a design decision.
3. The other two real-font checks ("no HUD rect meets a name pill or a gate marker" and "clears the legend card and the locked-in pill") fail for the same reason as item 1 (the pill at 105.4..236.6 vs the legend card).

## Questions

1. Where should the phone Plaza pill go? Center y of about 725 clears the legend card (needs the pill bottom at or above 347.1 px), but the gate marker clash for pepper-park remains unless the anchor table in the gate files changes.
2. Is `cityHudRects` losing its `pixelRatio` parameter acceptable? I did it to avoid an unused parameter.

State left as is: the lib and test edits above are in place (analyze/format were run by mine.sh; they pass, only the 5 test failures remain).

## Commit message

hud4c f4: drop Time is up caption, move phone Plaza pill (incomplete)

Removed the caption and the timeUp rect; moved the pill to (296, 736).
Real-font checks still fail: the pill meets the legend card by 2.8 px, and
pepper-park gate markers now meet the pill. Needs a decision.

## Status row

hud4c f4: caption removed, pill moved to (296, 736); open: the pill still meets the legend card (2.8 px) and three pepper-park gate anchors clash with it on the phone frame.

## Delete

- none
