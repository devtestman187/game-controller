# plan1 f3 report: re-check of cites C10-C19 in section 2c

## Files changed

- `docs/test/system-test-plan.md`: rows C10-C19 of section 2c only. The 2c intro line is kept unchanged. Rows C1-C9, section 0 and section 6 are untouched.

## Row verdicts

- C10: fixed: `party_night.dart:66` (a comment) -> `:69` (`_set(night.remember(players))`, the roster rows the night keeps). Test `systest/night_grace_save_test.dart:48` title matches ("a phone still away after 30 s is gone, and the night goes on with a greyed row").
- C11: fixed: `keep_awake.dart:31` (class declaration) -> `:34-35` (the screen stays on while a controller is connected). Test `keep_awake_test.dart:7` title matches ("a TV host keeps the screen on only while a controller is connected").
- C12: fixed: no line cite -> `city_audio.dart:149` (the theme plays) and `:185` (the stingers play).
- C13: fixed: `city_stop_view.dart:79` (constructor parameter) -> `:138-145` (the HUD built from title, dial, legend, locked-in count); class doc at `:51`.
- C14: fixed: `stop_reveal_map.dart:29` (constructor parameter) -> `:92` (step hold with `revealOvertakeExtraMs`); pop-up at `:108`.
- C15: fixed: `local_shop_panel.dart:75` (the `_reasonFor` doc line) -> `:80` (the Need Bolts reason); balance line at `:190`. The `local_shop_panel_test.dart:293` cite is kept: its title ("a greyed Build says why: Need 3 Bolts at 1 Bolt held, Road is finished at 3") matches.
- C16: fixed: `city_stop_view.dart:10` (an import) -> `:138-145`, with `locked:` at `:143`.
- C17: fixed: `stop_seat_column.dart:40` (a doc line) -> `:140` (the rows planned from the height given, in `_seatList`).
- C18: fixed: `shop_text.dart:63` (a helper) -> `:52` (the road line, "Your road to the Plaza") and `:61` (the Bolts line, `needBolts`).
- C19: fixed: `last_round_beat.dart:6` (a doc line) -> `:9` (the class). Escape handling was located: `night_scoreboard_screen.dart:181-183`, where the CallbackShortcuts map is empty while the last-round beat is up. The "Escape handling not located yet" note is removed from the Automated cell.

## Step 3 verdicts

- (a) Intro line "not in systest" wording: keep. Rows C11 and C15 both say "not in systest" with the unit or widget test named, which matches the intro.
- (b) C11 Must see: rewrite. `keep_awake.dart:35` and `:44` show "controllers are connected" and "controller is connected" (doc at `:29`); nothing in the code says "host screen" or "phone is joined". New wording: "The screen stays on while a controller is connected".

## Checks

- `tools/mine.sh`: RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested (docs only, no Dart changed).

## Questions and suggestions

1. C10 Automated? says "partly" while the test title covers the whole Must see; the owner may want "yes" there.
2. C11: the code also keeps the screen on for a host that asks for it (`keepAwakeWhileHostingProvider`, `keep_awake.dart:35`). The Must see covers only the controller case; say if the row should mention it.
3. C18 "landscape shop cards fit" has no cite. I left it alone because it is outside the cite fix; a cite for the landscape layout test (`local_shop_panel_test.dart:351`) would fit if the owner wants one.
4. The Escape binding for the Last round screen is on the scoreboard screen, not on the beat widget. Tests for C19 should target `night_scoreboard_screen.dart`.

## Commit message — a draft

plan1 f3: re-check cites C10-C19 of system test plan 2c

Re-checked each cite in rows C10-C19 of section 2c against the code and the named tests.
Replaced cites that were comments, imports, constructor parameters, class declarations or
doc lines with the lines that show the behavior (keep_awake, city audio, stop HUD, reveal,
shop, seat column, Escape binding). Rewrote the C11 Must see to the code's wording
("while a controller is connected"). Docs only; no Dart changed.

## Status row

plan1 f3 done: 2c rows C10-C19 cites re-checked and fixed (Escape binding found for C19); open: C18 landscape fit has no cite, C10 "partly" wording to confirm.

## Delete

- none
