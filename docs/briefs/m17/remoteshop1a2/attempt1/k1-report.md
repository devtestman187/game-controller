# remoteshop1a2 k1 report

## Files changed
- `packages/party_host/lib/src/night/party_night.dart`: `start` makes the City night (or clears it) first, then sets and saves the party night. A refused City start (1 to 8 players) leaves state null and saves nothing.
- `packages/party_host/lib/src/text/night_text.dart`: `NightText.waitingForPlayer = 'Waiting for a player...'`.
- `packages/party_host/lib/src/ui/night_footer_buttons.dart`: `NightFooterButtons.waiting` (both buttons off, Shape Race label is the waiting text, width measured from the shown label). `_StartPickedButton` moved here as public `NightStartPickedButton` with `waiting` (key `nightStartPick` unchanged).
- `packages/party_host/lib/src/ui/night_start_screen.dart` (351 lines, was 347): `waiting: players.isEmpty` for both footers (the card already watches `gamePlayersProvider`, so it goes live by itself); `_isStarting` guard cleared in a `finally`; host log lines `Start card: roster N` (initState) and `Start the night: roster N, city created yes|no`. `followRoute` is still called once per start.
- `packages/party_host/test/night_start_empty_test.dart` (new, 19 tests).

No change to `NightSave`: the m17.4 save test shows the existing gate already handles it.

## Tests first, on the unchanged lib (13 of 19 failed, as wanted)
Failures, real output summarised:
- TV/menu empty roster, picked footer, City Rush picked, phone-host seat, provider re-read, drop and return: `Expected: exactly one matching candidate / Actual: Found 0 widgets with text "Waiting for a player..."` (or `Expected: true Actual: false` for the off checks).
- Quick night with 0 players: `Expected: null Actual: <Instance of 'NightState'>` (the buttons were live and started a night).
- Throwing City start: `Expected: null Actual: <Instance of 'NightState'>` (night was set and saved before the city start threw).
- 0-player City unit test: same, `Expected: null Actual: <Instance of 'NightState'>`.
- Log tests: `Expected: contains 'Start card: roster 0' Actual: []`; `contains 'Start the night: roster 2, city created no' Actual: []`.
- Double tap: first written with two `tester.tap` calls, which passed on the old lib (the second tap did not hit the button after the first push). Rewritten to call the button's `onPressed` twice before a frame; then it fails on the old lib (`Expected: no matching candidates Actual: Found 1 widget with type "ShapeRaceScreen"`) only with the guard removed (flip 2 below).

## Flips (run, not assumed)
1. Save before city start (`_set` moved above the city start in `PartyNight.start`): 2 fail, "a City start that throws saves no night..." and "a City night with no player is refused...". Restored.
2. Guard removed (`if (_isStarting) return;` deleted): 1 fails, "a double tap starts one night and one route" (`Found 1 widget with type "ShapeRaceScreen"`: a second route opened). Restored.

## m17.4 save
Dropped at round 0, because `NightSave.load` keeps a night only when `night.round > 0` (night_save.dart:34) and a m17.4 night saved at the start card has round 0; the save is cleared. The same JSON with `round: 1` reads back, so the round gate is the only reason. No city night key is read by `load`, so its absence changes nothing. JSON used: length 3, round 0, awards bestHelper/comeback/sharpshooter, totals {p1: 0}, one seen player, no other keys (the shape `_nightJson` writes).

## Computed values
- TV look at device 1920x1080 (frame scale 2): waiting Shape Race button 735 px wide, Bumper 424 px, gap 16 px: 1175 device px = 587 frame px, inside the 912 px footer.
- Device sizes used: TV 1920x1080, laptop 1280x800 (as arena_results_frame_test.dart). At 960x540 in the TV look even a live start card overflowed by 263 px before this change, so that is not a size the card is drawn at.
- Host log lines: `Start card: roster 0` (card opened empty), `Start the night: roster 2, city created yes` (City Rush), `... city created no` (Quick).

## Self-check (R part A)
1. TV host: "a TV host with an empty roster..." (both looks). Phone host own seat: "a phone host whose own seat joins...". Phone pairs: "the first phone to pair...". Peer one build older: not touched (no wire change).
2. The waiting state lasts only while the roster is empty; it ends when the first seat joins ("first phone to pair", "drops and returns"). Nothing is kept.
3. Pause, host away, results, leaving: not touched; the card is only the start card. Dropped link = roster change: "drops and returns".
4. Only allowed files changed.
5. See Questions.
6. Both looks in the waiting and picked footer tests; the TV look also at a laptop size; no fixed pixel height added.

## Questions
1. `packages/party_host/test/night_vote_screen_test.dart` (not in allow:) now fails 4 tests: they tap start on a card with an empty roster, which is now off ("the start card with the vote as picker opens the vote screen with the 5 s vote", "the game the vote won opens after the winner has shown for 2 s", "Back on the vote screen cancels the vote and starts no night", "with no phone to vote a random game is settled and the night starts, no hang"). They need a player put in the roster (or a phone added) before the tap; I did not touch the file. Ran: night_*.dart, city/, systest/, arena_night, end_night_*, round_results, champion, last_round_beat; only that file failed. The rest of the suite was not run.
2. The brief says "real setup" for the tests; I used a hand-set roster (`TestRoster`) over `pumpHost` for speed, and the real `FakeHostService` provider path for the staleness case. No real sockets.
3. The picked-footer phone-size look was not drawn: at a 412 px wide device the start card already overflowed (title bar 80 px, award tiles 35 px) before this change.

## Commit message
remoteshop1a2 k1: start card waits for a player, city night first

PartyNight.start makes the City night before it sets and saves the
party night, so a refused City start leaves no night behind. The start
buttons wait ("Waiting for a player...") while no seat is joined and go
live with the first one. A start in flight blocks a second press and is
released in a finally. Host log gets the card's and the start's roster
size. New tests in night_start_empty_test.dart.

## Status row
k1: city night first, waiting start buttons, in-flight guard, host log lines done; open: night_vote_screen_test.dart (4 tests) needs a player in its roster.

## Delete
- none
