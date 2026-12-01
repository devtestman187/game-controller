## Summary

Verdict: needs Claude.
Counts: must 3 · should 4 · could 3.
1. The stop's dispose fades the city music over 300 ms (city_stop_panel.dart:83), then releases the hold at once (:88), so the lobby loop starts while the city music is still fading: the overlap the owner heard, not removed.
2. Two of the new tests pass on the old code (map_stop_music_test.dart:108 scope leave, :117 restart), which the rules count as must.
3. The try/catch in dispose (city_stop_panel.dart:84) is dead: CityAudio already swallows backend stop errors (city_audio.dart:262-266).

## Findings

- **must** packages/party_host/lib/src/ui/city_stop_panel.dart:83 The city music is faded out over 300 ms and the lobby is released on the next frame (:88), so both play for the fade's tail. → Release the hold after the city fade ends, or stop the city music at zero fade; add a test that the lobby starts only after the city stop.
- **must** packages/party_host/test/map_stop_music_test.dart:108 The scope-leave test passes on the old code: HostMusic.dispose already stops the loop (packages/party_host/lib/src/ui/lobby_music.dart:228-234), so `sounds.loop` is null without the change. → Make it fail on the old code (for example, assert the hold is released when the scope goes), or record it as a regression guard and say so.
- **must** packages/party_host/test/map_stop_music_test.dart:117 The restart test passes on the old code: CityAudio already catches the backend error (city_audio.dart:262-266), and the test asserts only "no throw" and "lobby back". → Same as above; the test must fail without the change, or be labelled as a guard.
- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:84 The try/catch around `_audio?.stop` can never fire, since CityAudio._stopVoices (city_audio.dart:262-266) catches every backend error; this is a dead branch and a catch outside a documented boundary. → Remove the try/catch and its log line; keep the restart test (it checks no throw).
- **should** packages/party_host/lib/src/ui/lobby_music.dart:320 Releasing a hold during a playing round restarts the round loop from its top (`_stop` clears `_current`, so `_start` finds `switching` false and `at` 0); the test at map_stop_music_test.dart:161-166 checks only the loop name. → Decide and document whether the round resumes, and assert its position in the test.
- **should** packages/party_host/lib/src/ui/lobby_music.dart:269 `_held` runs before `_wanted`, so a paused round ignores the hold's branch; the self-check line 3 says the hold "sits above" pause and Get ready, but no test covers hold × pause, hold × Get ready, or hold × results. → Add those tests, or correct self-check line 3 to say what is tested.
- **should** docs/briefs/m17/audio6a/REPORT.md:25 The text says the owner heard the overlap on "Nov 30", a date the brief does not give (k4.md:3 quotes the owner with no date), and says it is "fixed" though finding 1 leaves the tail. → Drop the date unless the owner gave it; say "partly fixed, ear check pending". Same for docs/code-health.md:509.
- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:83 The stop's lobby cut is immediate (`_stopFade` is zero for the lobby, lobby_music.dart:308), which the report does not list as a decision. → List it under decisions and let the owner's ear check confirm it.
- **could** packages/party_host/lib/src/ui/city_stop_panel.dart:83 `Duration(milliseconds: 300)` is a bare magic number, pre-existing but now in the block the job touched. → Name it (for example `mapStopFadeMs`) with its reason in the doc comment.
- **could** packages/party_host/lib/src/ui/lobby_music.dart:1 The file is 371 lines, above the ~300 target though under the 380 gate the brief set. → Note it in code-health.md for when the file is next touched.
- **could** packages/party_host/test/map_stop_music_test.dart:1 The top comment names a job ("tests-first: remoteshop1a2 k4"), which is process noise rather than a reason. → Delete it, or say why the test exists.

## Decisions to confirm

- The hold is taken in initState (city_stop_panel.dart:71), so the lobby is silent from the stop's first frame, before the city music starts. Confirm this is the intended order.
- The hold is not released after the city fade; see the first must. The owner decides whether a 300 ms overlap is acceptable.
- Releasing mid-round restarts the round loop from its top; this is not in the report.
- The try/catch in dispose (city_stop_panel.dart:84) was the report's decision to guard the panel; it is dead code (see the should above).
- The city music restart after an app show stays an open item (report, Open item); it needs a change to CityAudio.

## Could not check

- Whether "tools/mine.sh OK (10 tests, party_host)" (k4-report.md) is right: the new file has 9 testWidgets (map_stop_music_test.dart:50-177); I did not run the tests, and run.log has no per-test result.
- The audible result: the ear check is the owner's.
- The "joined phones never mount the picker" self-check line rests on a comment in lobby_music_test.dart:11, which I did not test.
- The `city_audio_test.dart` failure the report calls pre-existing: not run.
- run-findings.md does not exist, so there was no "passes on the old code" list to read.
- Analyzer result on the changed files: not run.