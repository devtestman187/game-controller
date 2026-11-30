# flow4afix f1: report

## Summary

- gate_banner.dart: `dotSize` is now `dotSizePx`; the `?? 0` fallback is replaced by one helper `_fontSizePx` that returns a double and throws a StateError if the style has no font size (`localShopStyle` always sets one). No other lib change.
- gate_banner_dot_test.dart:
  - New roster-missing test, in every look: the dot is `colors.player(0)` and not `Color(0)`. It fails on the old expression, which painted `Color(0)` for a picker missing from the roster (read, not run against the old code).
  - The no-character test keeps the independent `colors.player(<slot>)`; the recomputed `ToyCharacter` expression is gone. A comment says the no-character case is a regression pin.
  - `_idle` has no unused parameter.
  - Each mount returns a `finish` function: it ends the night, pumps and awaits the stop future. Every body calls it, so no `unawaited` is left. An `addTearDown` did not work: the harness has unmounted the tree before it runs, and the stop then never returned (the test hung for 4 minutes).
  - New size test: the dot width equals the headline's font size at 1280x800 and at the phone host 1200x540, in both looks. The font size is read from the headline `Text`. No value was computed by hand; both sides come from the widget tree.
- city_stop_no_stop_test.dart: `roundFor: (_, _, _)`; the doc comment says the throwing stub is the real proof that the stop returned early.
- The 0.667 ratio is not set by the test: `pumpHost` takes only the size, and the 1200x540 size is the same one `city_character_test.dart` pairs with 0.667. I did not check the frame scale in the test.

Checks: tools/mine.sh: ok, 10 tests, 3 files formatted, analyze clean.

## Hand-over

- Not run against the old lib code; the "fails on old code" claim for the roster-missing test rests on reading `Color(players[picker]?.color ?? 0)`.
- The size test does not assert that the phone size changes the font size (the floor is 12 / scale); it only asserts dot width == font size. If the phone scale does not apply in `pumpHost`, the second size adds little.
- `gate_banner_test.dart` was not changed.

## Commit message

flow4afix f1: dot test proofs, dotSizePx, test nits

GateBanner dotSize is now dotSizePx and reads the floored size from one
helper that returns a double. The dot test gains a roster-missing case,
a dot-size check at a TV and a phone host size, an awaited stop and no
recomputed expectation. The no-stop test uses wildcard parameters.

## Status row

flow4afix f1 done: dot test proofs, size test at two sizes, dotSizePx rename, test nits; open: phone frame scale (0.667) not asserted in the test.

## Delete

- none

## Self-check (driver, from the run review)
1-5: the dot color, outline and size are pinned by gate_banner_dot_test.dart (colors, outline, dot width at two sizes). 6: every look through forEachLook; the second size has no device scale applied (comment corrected).
Fixed, unverified: needs device check (dot as wide as the headline text).
