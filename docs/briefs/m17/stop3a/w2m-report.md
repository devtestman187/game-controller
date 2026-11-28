# w2m report: mount the stop

## Files
- `night/city_stop_provider.dart` (new): `CityStopState`, `cityStopRoundsProvider`, `cityStopProvider`, `CityStopNotifier.run`, a private pausable adapter.
- `night/city_night_provider.dart`: `commit()` saves the night and calls `ref.notifyListeners()`.
- `night/night_flow_provider.dart`: sets `stopHook` (see question 1).
- `ui/city_stop_panel.dart` (new): `CityStopPanel`, 1 s `Timer.periodic`.
- `ui/night_scoreboard_screen.dart`: shows the panel while `cityStopProvider` is non-null.
- `test/city/city_stop_mount_test.dart` (new): 4 provider tests and 2 screen tests (1920x1080 = 960x540@2.0, 1280x800 = 960x600@1.33).

## Computed test values
- Pause test: the clock starts at 1000 ms, so the stop ends at 31000 ms and secondsLeft is 30. Pause at 6000 ms gives 25. After 10000 ms paused it still reads 25. After resume the end moves to 41000 ms. At 18000 ms it reads 23, which is 30 - (5000 + 2000) / 1000.
- Reveal hold: the scheduler is asked for 3 s.
- Build: p1 is funded to `rules.tileCost` Bolts and builds one tile, so `tilesBuilt` rises by 1. The reloaded saved night shows the same count.

## Questions
1. The brief sets the hook unconditionally. That broke the existing Quick-night tests, because a hook makes the move from the scoreboard to the next card asynchronous. `night_how_to_reason_test` is outside allow:, so I couldn't edit it. I set the hook only while `cityNightProvider` is non-null (`ref.listen`, fireImmediately). A Quick night behaves exactly as before.
2. The brief names `night_scoreboard_screen_test.dart`, which does not exist. The screen cases are in the new mount test.
3. "Fake StopRounds (no server)": a `ChoiceRound` needs a `HostServer`, so the tests use an in-process server with no phones.
4. `OldPhoneChoices` is started in `onRound` (before `round.start()`, unlike night_vote.dart) and disposed when the round closes.
5. The footer buttons still show during the stop. No change was asked.

## Commit message
Mount the City Rush build stop after each scoreboard

cityStopProvider runs a StopController from the night flow's stopHook, with
the night's pause, a saved night and a 3 s reveal. CityStopPanel shows
CityStopView on the scoreboard screen while a stop runs. The hook is set only
for a City Rush night, so a Quick night is unchanged.

## Status row
Stop mounted in the night flow and on the TV scoreboard (provider, panel, tests); open: host-phone own player (stop3b), gate pick.

## Delete
- none
