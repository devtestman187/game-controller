# flow4a e2 report: City Rush start card

## Summary

What changed: a City Rush night's start card now shows the fixed pill "City Rush: 5 games" in the header, in place of the 3/5 round chips. A Quick night keeps the RoundSegment as before.

- `NightText.cityRushGames = 'City Rush: 5 games'` added in the start-card section of `night_text.dart`.
- `NightStartScreen.build()` picks the header's trailing: when `cityNightProvider` holds a night, or `nightSettingsProvider.cityRush` is true, the trailing is `_CityRushLength` (a non-interactive `ToyPill`, Key `nightCityRushLength`, filled with the look's `focus` colour, the same fill as the scoreboard's round pill). Otherwise the RoundSegment is built as before. The 3/5 chips are not built for City Rush.
- `_CityRushLength` is a new private widget in `night_start_screen.dart`, so `build()` stays a build, not a widget-returning helper.
- Tests added to `night_start_frame_test.dart`, in both looks (`HostLook.menu`, `HostLook.tv`) and at all five frame sizes: a City Rush start shows the pill, the pill sits inside the header, no RoundSegment, no '3 rounds' or '5 rounds' text; a Quick start still shows both chips; and a City Rush night on the city stop (`cityNightProvider.start`) shows the pill with no chips.
- `_pumpNight` gained `look` and `settings` parameters (it now uses `pumpHostLook`, which is the same as `pumpHost` for the menu look).

Test counts: the new tests are 20 frame-size cases (5 sizes x 2 looks, Quick and City Rush each) plus 2 city-stop cases (one per look). Before the change the file failed to compile on the missing `NightText.cityRushGames` (the run's failure was that undefined getter), so the new tests failed on the code as it was. After the change `tools/mine.sh` reported `OK 240 tests packages/party_host` and `ok: 11 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`. I did not print the per-test pixel values for the pill, so no computed header numbers are reported here; the pill's fit is asserted by "the pill is inside the header" (top, bottom, right) and by no exception.

## Decisions

- Pill fill is `colors.focus` (the yellow the scoreboard's round pill and the chosen chip use), not `tray`. One line of why: it matches the other "which round/which length" pill the night already shows.
- The condition is `cityNightProvider != null || nightSettings.cityRush`, as the brief says. The `||` covers a city night under way even if the saved settings have since changed.
- No change to `_length` or `_startNight`: a City Rush saved setting already forces `NightLength.five` (its assert), so the night starts with five games.
- Setup screen and night settings untouched (brief stop). No map art on the card.
- Touch target exempt: the pill is not interactive (brief).

## Self-check (review-rules part A)

1. Host setups: the test runs on both looks at all five frame sizes (TV, tablet, laptop, phones). Not tested: a phone on "Play on this phone" and "Show on this device" as separate setups; the frame is the same screen in each.
2. Kept state: the pill reads `nightSettings.cityRush` and `cityNightProvider`; when nothing is running and the settings are Quick, the RoundSegment shows (test "a Quick start still shows both round chips"). A City Rush settings save is read from prefs by the notifier's build.
3. Combinations: the pause menu, host away, player away, "Get ready", dropped link, results and leaving are not tested by this job. The existing "a night already under way leaves the round chips unpickable" test still covers the Quick running night; City Rush running is covered by the city-stop test only.
4. Stayed inside allow: yes. Files changed: `night_text.dart`, `night_start_screen.dart`, `night_start_frame_test.dart`, and this report.
5. Stop: nothing stopped. The other `allow:` test files (`night_labels_fit_test.dart`, `night_start_back_out_test.dart`, `night_screens_test.dart`) were not changed; they passed in the run.
6. Every look: every new frame test runs under `HostLook.menu` and `HostLook.tv`; the pill has no fixed pixel height (the ToyPill sizes itself from the look's body type).

## Questions

1. The brief's `cityNightProvider` branch: a Quick saved setting with a city night under way is not reachable in the normal flow (a city night starts only from City Rush settings). The code shows the pill in that case anyway, as the brief said. Confirm that is what you want.
2. Pill fill: `focus` vs `tray`. I chose `focus`; say if the design wants it quieter.

## Suggestions

- The `_length` field is read once in `initState` and by `_openSetup`. A City Rush night set by a test or another route (not the setup screen) keeps the stale `_length`. Not a bug in the flow today; worth remembering if a second route to City Rush appears.

## Hand-over

Work done: e2 start card. Open: the pause menu, host-away, and other combinations in review-rules part A item 3 are not covered by this job's tests. No commit made (the runner stages and commits).

## Commit message — a draft

flow4a e2: City Rush start card shows a fixed 5-game pill

The start card of a City Rush night named its length with the 3/5 round
chips, although City Rush always plays five games. The header now shows
"City Rush: 5 games" as a non-interactive pill in that place, and builds
no round chips, when the saved setting is City Rush or a city night is
under way. A Quick night keeps the chips.

The pill reads the look's focus fill and the existing night text file.
Tests in night_start_frame_test.dart check both looks at every frame size:
the pill's presence and placement, no chips for City Rush, and both chips
still shown for a Quick night.

## Status row

flow4a e2 done: City Rush start card shows the fixed "City Rush: 5 games" pill in both looks (no 3/5 chips); open: the pause, host-away and results combinations are not covered by this job's tests.

## Delete

- none
