## Summary

The lobby loop is held silent while the map stop's panel is up (`HostMusic.holdSilent` / `release`), so it no longer overlaps the city music.

- `lobby_music.dart`: counter `_silent`; `holdSilent()` and `release()` (never below 0, ignored after dispose, both `settle()`); `_wanted` returns null while held, above the round, lobby and waiting branches. Every re-apply path goes through `_wanted`. The lobby restarts once, on release (existing stop fade, zero for the lobby). 371 lines.
- `lobby_music_loops.dart` (new, `part of`): `_isRoundLoop` and `_isShown` moved out as top-level functions.
- `city_stop_panel.dart`: `initState` takes the hold and logs 'Map stop opened'; `dispose` stops the city music inside a try/catch (logged), releases the hold, logs 'Map stop closed'. The music and the log sink are kept in fields.
- `test/support/fake_city_audio_backend.dart`: `stopThrows` flag.
- `test/map_stop_music_test.dart` (new): 9 tests.
- Docs: `audio6a/REPORT.md` line 25 and `code-health.md:509` now say the owner heard the overlap (Nov 30), fixed by this hold, ear check pending.

Checks: tools/mine.sh OK (10 tests, party_host).

Tests-first: on the unchanged lib the new file had 6 failures out of 8 widget tests at that point (the lobby-silent ones, the log test). The scope-leave and restart tests passed there, as CityAudio already swallows a backend stop error. Output: `Expected: null  Actual: 'lobby'` (stop up), `Expected: true Actual: false` (log). The unit test on the hold was added after that run, since it does not compile without `holdSilent`.

Computed values: lobby `loopStarts` is `['lobby','lobby']` after one stop and has length i+1 after stop i; two panels give `['lobby','lobby']`; the backend has 1 start for the city build loop.

## Decisions
- The test pumps `CityStopPanel` with no stop state (it draws nothing then) and starts the city music with `cityAudioProvider.startBuild()`. A real `CityStopState` needs a full StopController and night; the hold does not depend on it.
- The panel's try/catch around `audio.stop` is for the panel's own `dispose`. `CityAudio._stopVoices` already swallows backend errors, so `city_audio.dart` and `city_audio_soloud.dart` stay unchanged.

## Open item
- Restarting the city music after the app is shown again (after `soundPlayerProvider` restart): open item, not done. It needs a change in CityAudio, which this brief says not to touch.
- Ear check on the iPhone and TV hosts: the owner's.

## Self-check
1. Host setups: the TV and phone test with `toyTvProvider` true and false. Joined phones never mount the picker (lobby_music_test). Older peer: no wire change.
2. The hold runs from the panel's initState to its dispose; with no stop nothing changes (the picker test).
3. Hidden/shown while held: test 'hidden then shown'. Round and waiting: 'the hold is above a waiting card'. Two panels: 'two panels alive'. Scope leaving: 'the scope leaving'. Pause and "Get ready" are the round phase, which the hold sits above.
4. Only files in allow: changed.
5. No stop.
6. Looks: no layout change.

Pre-existing failure seen (not mine): `city_audio_test.dart` 'every City file is bundled and credited' fails; I did not touch assets or that test. lobby_music_test passes.

## Commit message
remoteshop1a2 k4: hold the lobby music silent under the map stop

HostMusic gets holdSilent/release (a counter, above every branch of
_wanted). CityStopPanel takes the hold in initState and lets go in
dispose, guards the city music stop, and logs open and close. The owner
heard the lobby loop overlap the city music. New map_stop_music_test.
Statics moved to lobby_music_loops.dart to keep the file under 380 lines.

## Status row
k4: lobby music held silent under the map stop, 9 tests; open: ear check, city music restart after an app show.

## Delete
- none
