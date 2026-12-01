# audio6a report (inline batch, owner offline, rule 4A)

Range afb47367..ca47f308 (plus this docs commit). Commits: fb551fbc (u6a-u6d), ca47f308 (u6e), docs commit.

## Jobs
- u6a spike: done, see u6a-spike.md. Sync by construction (equal-length stems, one voice group release) plus a 40 ms drift guard every 5 s; fallback track swap not used. Real-device drift NOT measured (no device; SoLoud does not run under flutter test).
- u6b: tools/audio/city_music.dart + render-city-audio.sh: 3 stems (34.13 s, G major, 112.5 BPM) + 14.93 s build loop (7 bars; 15 s was not a whole number of bars).
- u6c: tools/audio/city_sounds.dart: stingers overtake, roadworks, gate, plaza; sounds bolt, tile; 6 new SoundKeys; CREDITS.md rows (all generated, CC0 1.0).
- u6d: city_audio.dart (+ _soloud backend, provider), wired in CityStopPanel (build loop while picks open, theme in the reveal, lead swells within 2 tiles of the Plaza, reveal stingers once, per-tile sounds via StopRevealMap.onStep); mute via setLevels (music 0 and sounds 0 when muted); Thumby ducking is a hook `CityAudio.setSpeaking` (no speech events exist yet). Tests first: test/city_audio_test.dart (19) on FakeCityAudioBackend; StopRevealMap onStep test.
- u6e: 2 must + 3 minor review findings fixed in ca47f308; 3 minor to code-health.
- Done by the driver inline, no runner and no worker coders. Reviews: one Sonnet worker review covered u6a-u6d together (after fb551fbc); u6e (ca47f308) was reviewed independently in the fix round (fixround/review.md, 0 open musts). Failure class: process (u6e had no review and the first report overstated review coverage; corrected in the fix round).

## Numbers
- MB added: 1.15 MB of .ogg (1,154,792 bytes in 10 files, = 1.10 MiB); decoded in memory about 20.6 MB once loaded (first City stop).
- sound.dart still 375 lines; no protocol/wire change; MatchSnapshot.version 2, maxCards 6 untouched.
- check.sh --no-cache: All checks passed (901s) on ca47f308.

## Provisional picks (owner listens; rule 4A)
Funk-pop G major 112.5 BPM; stem balance (lead 30% until near Plaza, duck to 30% under Thumby); stinger loudness; build loop mood; which events earn which sound (Save pick = Bolt sound, each tile = tile click); "near" = within 2 tiles. Listen folder: E:/AI/m17-scoping/audio6a-listen/ (LISTEN.md, plus a mix preview wav).

## Deferrals
- Real-device sync/drift and TV memory check (owner).
- Thumby speech ducking has no caller until Thumby speech exists.
- Minor findings in docs/code-health.md. No CityStopPanel widget test (no harness exists); wiring is covered by the mapper tests and the StopRevealMap test.
- Music not paused/ducked against HostMusic loops; the owner heard the overlap on device (Nov 30); fixed by a hold in remoteshop1a2 k4 (HostMusic.holdSilent while the map stop is up), ear check pending.
- The Escape line was dropped from the release notes to fit 500 chars.

## Fixed, unverified (device check)
City music and sounds play at the stop; lead swell near the Plaza.

## Counts
Driver tool calls about 60; waiters: thumb-haiku 1 context pack (7 calls) and 2 check waiters (8 and 4); reviewer 1. Lessons proposed: 0. Wall time about 2.5 h.

proc-sweep:
ORPHAN 59740 flutter_tester 198511s C:/src/flutter/bin/cache/artifacts/engine/windows-x64/flutter_tester.exe --disable-vm-service --enable-checked-mode --ve
proc-sweep: 1 process(es) listed (1 orphaned flutter_tester/dart)
no background command of mine is still running

## Fix round (owner 3A, overnight)
- Independent Sonnet review of ca47f308: both earlier musts really fixed, minors 3-5 correct, no new musts (fixround/review.md).
- No code fix was needed or made; no code change in this round.
- Auto-fixes (docs only): review and failure-class claims corrected; .ogg size unified to 1.15 MB (1,154,792 bytes, = 1.10 MiB) in REPORT, u6a-spike.md and STATUS; REVIEW.md gains the u6e review.
- Logged, not fixed (should/minor): no CityStopPanel widget test for the first-state and near-Plaza order fixes; `_setFade` const splits the class doc from SoLoudCityBackend; play-failure cleanup misses createVoiceGroup/addVoicesToGroup throws; a permanently failing load retries on every state change; panel callback captures the first-build audio instance.
- OWNER PROPOSAL, NOT fixed: SoLoudCityBackend keeps about 20.6 MB of decoded music cached for the whole session after the first City stop, because the provider is not autoDispose and the sources are never disposed. Proposal: free them when the night ends, then check memory on a TV box.
