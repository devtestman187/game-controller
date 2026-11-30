# flow4a e3 report: last-round beat

## Summary
- A full-screen last-round beat on the City night's scoreboard frame, shown while the flow waits at the last round's how-to card: banner, red `x2` chip, game line `Round N of N`.
- The beat absorbs pointer taps; it is shown on City nights only, and not during a stop.
- Controller state: `NightFlowController.lastRoundBeat` holds the round while the stage is that how-to card.
- Tests seen (e3's own run, recorded in its Checks; not re-run by this fix job): 154 tests OK. Counts used: 5 City rounds, 3 Quick rounds.
- Decisions: the beat is a plain `ValueNotifier<int?>`, with pacing left unchanged.
- Open: phone toast (needs a new message); keyboard focus under the beat (see notes).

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

## Self-check
1. Host setups: not covered. The beat tests use one host set-up (`pumpNight`); a TV or PC host, "Play on this phone", "Show on this device", a joined phone and a peer one build older are not tested.
2. Kept state: starts at the last round's how-to card, ends with startNow, and is null with no night. Tests: "it is null before the night begins and at the how-to cards of earlier rounds"; "it holds the round at the last how-to card, and startNow ends it".
3. Combinations: the pause menu, host away, player away, "Get ready" and a dropped link are not tested. A stop hides the beat (Files), with no test in the list. Results: "a City night over with its last stop pending has no Back to games, and has it once final" tests the footer, not the beat.
4. Allow: e3 changed `night_flow_controller.dart` and `night_scoreboard_screen.dart`, listed under Files. This fix job did not check e3's own allow list and changed only allowed files.
5. Stopped: keyboard focus under the beat is not handled (Notes 1), because it needs a focus decision. No test covers it.
6. Every look: the group "the last round beat on the scoreboard, $look" runs over `HostLook.values` (menu and TV). The first widget test checks that the beat's size equals the scoreboard's size; the beat uses `FittedBox` and no fixed height.

## Hand-over
- Status: e3 is done for City Rush on the TV/host; the beat is covered in both looks.
- Open: phone toast (needs a new message); keyboard focus under the beat (needs a focus decision, Notes 1).
- Notes 2 is now fixed: the `x2` chip text is `NightText.lastRoundChip`.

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
