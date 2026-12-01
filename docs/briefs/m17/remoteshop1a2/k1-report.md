# k1 report: start the night with no seat

## Summary

- `PartyNight.start` makes the city night first, then sets/saves the party night; a refused city start (0 or more than 8 seats) leaves state null and nothing saved.
- Start card with 0 seats: `NightFooterButtons(waiting)` and the new public `NightStartPickedButton(waiting)` (moved from the start screen) are off and say "Waiting for a player..." (`NightText.waitingForPlayer`); live by themselves when the roster gets a seat.
- `_startNight` has an in-flight guard (`_isStarting`, cleared in `finally`); `followRoute` is still called once.
- Host log lines: `Start card: roster N` (initState), `Start the night: roster N, city created yes|no`; no names, no codes.
- night_start_screen.dart is 351 lines.
- Tests: new `night_start_empty_test.dart` 19 tests, `night_start_render_test.dart` 1 test; mine.sh: OK 45 tests packages/party_host. Pinned set run once from packages/party_host (frame, vote, pause_*, phone_fit_matrix, replace, back_out, screens, round, ...): all pass after the vote test fix.
- Do not read this as a fix of the owner's first report.

## Tests first (unchanged lib)

`night_start_empty_test.dart` on the lib as it was (18 tests then): 13 failed, 5 passed (final tally "+5 -13"; the m17.4 save test was one of the passes, I did not list the other four). Failed on the old lib, among them:
- `PartyNight.start order a City night with no player is refused, and no party night is set or saved`: `Expected: null  Actual: <Instance of 'NightState'>` (the state stays null).
- `starting the night a double tap starts one night and one route`, `a City start that throws saves no night...`, `a Quick start logs that no city night was created`.
- `the host log says the card opened ... Expected: contains 'Start card: roster 0'  Actual: []`.
- the waiting-state tests (no label, buttons live).
(The 19th test, the framed-footer one, was added after the lib fix; see Decisions. It was not run on the old lib, but the same framed mount overflowed by 263 px in the render test before the Flexible change.) After the lib change: `All tests passed` (19).

## Computed values

- Roster sizes in log tests: card opened on 0 seats, started with 2 -> `Start card: roster 0`, `Start the night: roster 2, city created yes` (City Rush) / `... no` (Quick).
- Overflow the unfixed pair gave in the framed TV look: 263 px on the right (the same at 1920x1080 scale 2 and 960x540), measured in the render test before the Flexible fix.
- m17.4 save: dropped at round 0, because `NightSave.load` keeps a night only with `round > 0` (B-032), and clears the key; the same JSON with `round: 1` reads back. No lib change.

## Files changed

- packages/party_host/lib/src/night/party_night.dart: city night first, then `_set`.
- packages/party_host/lib/src/text/night_text.dart: `waitingForPlayer`.
- packages/party_host/lib/src/ui/night_footer_buttons.dart: `waiting` on `NightFooterButtons`; public `NightStartPickedButton`; the two buttons are `Flexible` (flex = their width) so a pair too wide for the footer shrinks instead of overflowing.
- packages/party_host/lib/src/ui/night_start_screen.dart: watches the roster, passes `waiting`; `_isStarting` guard; log lines; `_StartPickedButton` removed.
- packages/party_host/test/night_start_empty_test.dart (new): see brief item 6; waiting in both looks, live on a seat, drop and return, host-state staleness, phone host seat, Quick with 0, picked button, City Rush, double tap, throwing city start (`_ThrowsOnce`), logs, PartyNight order, m17.4 save, framed footer at 1920x1080 and 640x360 in both looks.
- packages/party_host/test/night_start_render_test.dart (new): writes `k1-{waiting,live}-{tv,phone}-after.png` into `K1_RENDER_DIR` (default E:/AI/m17-scoping/remoteshop1a2-renders); TV 1920x1080 device (the 960x540 frame at scale 2), phone host 640x360.
- packages/party_host/test/night_vote_screen_test.dart: see below.

## Pinned tests changed

- night_vote_screen_test.dart : the four start-card tests (the start card with the vote as picker opens the vote screen with the 5 s vote; the game the vote won opens...; Back on the vote screen cancels...; with no phone to vote a random game is settled...) : `_overrides` got a `players` parameter, `_openStartCard` seeds one player `nightPlayer('p1', 1)`. The scoreboard tests keep the empty roster. No assertion weakened.
- night_start_frame_test, pause_menu_test, pause_resume_label_test, phone_fit_matrix_test, night_start_replace_test and every other test that opens the start card (grep list: arena_*, city_stop_local_shop, controller_menus, end_night_*, night_*, puzzle_pick, solo_arena_card) passed unchanged: they pair phones from the sample host state, so the roster is not empty.

## Decisions

1. The waiting label with the Bumper button overflowed the framed TV look by 263 px (found by the render test; the unframed test did not show it). Fix: `Flexible` buttons sized by their own width; with room (live state) layout is identical. In the waiting state on a narrow footer the label may be ellipsised by the button. Added a framed regression test for it.
2. The log uses `ref.read(logProvider).sink('host')` as in the brief.
3. `night_start_replace_test`, `night_save_test` etc. needed no change.

## Self-check (review-rules part A)

1. Host setups: TV host, empty roster: "a TV host with an empty roster shows the waiting state"; phone host own seat: "a phone host whose own seat joins after the card opened goes live"; joined phone: "the first phone to pair ... live"; peer one build older: not touched (night_start_old_app_test passes).
2. State: `_isStarting` set at entry, cleared in `finally`; nothing happening: the card just waits, no timer ("the first phone to pair ... with no tap").
3. Pause menu, results, leaving: untouched; "a double tap starts one night" + Back drops it (B-032); drop and return: "a phone that drops and returns on the card".
4. Stayed inside the allow list.
5. No stop needed.
6. Every look: "the waiting footer fits the frame ... in every look at the TV and the phone host", "the picked footer button waits too, in both looks"; no fixed pixel height added.

## Questions / suggestions

- A stray file `k1run.tmp` was left in the repo root by my test run (redirected output); I could not delete it (not in allow, rm denied). Please delete it.
- Copy "Waiting for a player..." can be ellipsised on the TV look when the footer is crowded; a shorter copy would avoid it.

## Commit message

remoteshop1a2 k1: start card waits for a seat, city night first

PartyNight.start creates the city night before the party night, so a
refused start (not 1 to 8 players) saves nothing and the next tap is clean.
The start card's buttons wait ("Waiting for a player...") while no seat has
joined, and go live by themselves; the footer pair shrinks instead of
overflowing. _startNight has an in-flight guard. Host log lines for the
card and the start. New tests and a render test.

## Status row

k1 done: start card waiting state, city-first start, in-flight guard, host log lines, tests and renders written; open: driver runs the mutations and the renders, delete stray k1run.tmp.

## Delete

- none
