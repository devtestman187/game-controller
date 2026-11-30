# flow4afix g1 report

## Summary

- `city_stop_panel.dart`: the banner dot is now `_pickerColor`: the chosen character's `colourIn(colors)`, else
  `colors.player(number)`; a picker missing from the roster gets number 0 and the palette fallback, never `Color(0)`.
  `colors` is `ToyLookScope.of(context).colors`.
- `gate_banner.dart`: border width is `look.sizes.outlineWidth`; the dot is as wide as the headline's font size
  (`localShopStyle`, so it scales and floors with the text; the fixed 20 px constant is gone); "colour" became "color"
  in the comments (the 4 in the file).
- `gate_banner_dot_test.dart` (new): dot color with a chosen character (slot 4 crown, expected `colors.player(4)`, not
  `colors.player(1)`), with no character (`colors.player(1)`, not 0) and border width = outlineWidth, each in both looks.
- Tests-first: before the lib change the chosen-character and border tests failed. The no-character test passed on the
  old code too (old `Color(playerColor(1))` equals `colors.player(1)`); it guards the new expression.
- Checks: `tools/mine.sh` ok (format, analyze, 5 tests in party_host).

## Hand-over

- Dot size choice: the brief said "same scale rule" as the text; I made the dot equal the headline's (floored) font
  size rather than add a second floor constant that would never bite at 20 px. Say if you want the dp-floor form.
- No new test for the dot's size itself.

Self-check:
1. Hosts: the stop rig is a host phone with a local picker (tested); TV/PC, joined phone and older peer not separately
   covered, the banner only reads the roster.
2. No kept state added.
3. Pause menu, away, results: untouched; the banner's placement is unchanged.
4. Only allowed files changed.
5. No stop needed.
6. Both looks (menu, TV) via forEachLook in gate_banner_dot_test; the dot has no fixed pixel size.

## Commit message

flow4afix g1: gate banner dot uses the badge color

The banner dot took the raw player color, ignoring the chosen character.
Now it is the badge's expression, with the palette color for no character.
Banner border follows the look's outline width; the dot scales with the
headline text; comments say "color".

## Status row

flow4afix g1 done: banner dot = badge color, outline width, dot scales with text; open: nothing.

## Delete

- none
