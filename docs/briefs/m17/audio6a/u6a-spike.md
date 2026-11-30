# audio6a u6a: three synced stems on flutter_soloud (spike)

Result: the stems play in sync by construction, and the fallback (track swap, city-rush-plan.md:58) is NOT needed. Drift on a real device is not measured (no device here and the SoLoud native engine does not run under `flutter test`); the player carries a drift guard instead.

- The three stems are 1505280 samples each (34.133 s, ffprobe 34.133333 s for all three), 112.5 BPM = 5880 samples per sixteenth, so they stay the same length and loop on the same sample.
- Start: `SoLoudCityBackend.startSynced` plays each stem `paused: true`, adds the handles to one voice group (`createVoiceGroup` / `addVoicesToGroup`), and releases the group with one `setPause(group, false)`, so they begin on the same audio block. Fake-engine test: `test/city_audio_test.dart` ("three stems together, in one start").
- Guard: while the theme plays, `CityAudio.checkSync` runs every 5 s and seeks any stem more than 40 ms from the groove back to it (test "a stem that drifted ... is moved back").
- Memory: SoLoud decodes to float32 in memory: about 6 MB per stem and 2.6 MB for the build loop, 20.6 MB in all, loaded once on the first stop. The files are 1.15 MB of .ogg (1,154,792 bytes).
- Owner check on the TV: listen for a flam between bass and bells over a full minute of stop screen. If it flams, say so: the fix is a shorter drift check or the track swap.
