# audio6a fix round: independent review of ca47f308 (Sonnet general-purpose reviewer)

Scope: packages/party_host only (city_audio.dart, city_audio_soloud.dart, city_stop_panel.dart, city_audio_test.dart). No wire/protocol change. Tests not run by the reviewer.

Earlier musts: both really fixed.
- must 1 (stale first state, stingers twice): fixed. Callback reads ref.read(cityStopProvider) at fire time; _heardReveal guards onEvents once per reveal; cleared when reveal is null.
- must 2 (load never retried): fixed. _retryLoad guarded by _loading/_loaded/_disposed; new test fails without the fix.
- minors 3-5: correct.

New findings:
- should: city_stop_panel.dart:77-130 - must 1 and the near-Plaza order (item 5) have no test (no CityStopPanel widget harness exists).
- minor: city_audio_soloud.dart:12-15 - _setFade const sits between class doc and class; doc attaches to the const.
- minor: city_audio_soloud.dart:41-48 - cleanup covers only the play loop; if createVoiceGroup/addVoicesToGroup throws, paused handles leak (rare).
- minor: city_audio.dart:128-136 - a permanently failing load is retried on every stop state change, no backoff (small cost).
- minor: city_stop_panel.dart:82-86 - post-frame callback captures first-build audio instance (pre-existing, unlikely).

Open musts: 0.
