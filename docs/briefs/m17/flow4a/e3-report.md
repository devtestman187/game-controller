# flow4a e3 report: last-round beat

## Files
- `night_flow_controller.dart`: `ValueNotifier<int?> lastRoundBeat`, set in `_apply` (also for replayed events) to the round while the stage is how-to of the last round, else null; disposed in `dispose()`. Pacing untouched.
- `ui/last_round_beat.dart` (new): `LastRoundBeat(rounds)`, key `lastRoundBeat`; banner text, red `x2` chip (`colors.bad`), `NightText.roundOf(rounds, rounds)`; `AbsorbPointer` over a full `ColoredBox`; FittedBox scaleDown, no fixed heights.
- `ui/night_scoreboard_screen.dart`: frame wrapped in a Stack with the beat while `cityNightProvider` holds a night, no stop shows and `lastRoundBeat` is non-null.
- `test/last_round_beat_test.dart` (new): controller tests, widget tests in menu and tv looks, and the Back-to-games footer test. All in one new file (new-tests-in-new-file rule); the card/frame/controller test files are unchanged.

## Checks
tools/mine.sh: format, analyze, 154 tests OK. No computed expectation values (only counts: 5 City rounds, 3 Quick rounds).

## Notes / questions
1. Keyboard: the beat absorbs pointer taps only; an autofocused footer button under it could still take Enter/Space. Not handled (needs a focus decision).
2. `x2` is a literal in last_round_beat.dart (night_text.dart is outside allow).
3. The footer test passes on the old code too (the driver's fix is already in); it is a regression guard.

## Commit message
flow4a e3: full-screen last-round beat before game 5

NightFlowController.lastRoundBeat holds the round while the flow waits at the
last how-to card. LastRoundBeat covers the scoreboard frame (banner, red x2
chip, game line) and absorbs taps; shown on City nights only, not during a
stop. Tests: controller, both looks, Quick night, tap absorption, footer.

## Status row
e3 done: full-screen last-round beat on the TV/host for City Rush; open: phone toast (needs a new message), keyboard focus under the beat.

## Delete
- none
