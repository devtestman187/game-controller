# remoteshop1a2 review verdicts (driver)
## k3 (wave1-review-report.md)
- must night_director_level_test.dart:127 over 120 columns - invalid: dart format --set-exit-if-changed reports 0 changed on the file; the combined check's format step passed.
- should Next: caption widget test missing - minor, docs/code-health.md (caption text is unit-tested via directorReasonPhrase; screen test deferred).
- should two test names say "steady" - trivial, renamed (night_director_test.dart).
- should tests-first evidence is a compile error - minor (runner's tests-first ok line stands); no action.
- could: 17 vs 14 count, doc wording, repeat scenarios, spec "Candy Harbour" text, code-health:366 - minor, not done; listed.
- Decisions: facts value steady -> levelChanged: nothing reads it (onEvent not wired); one new caption accepted by the owner (memory only).
## k7 (daf489b8, pre-batch, not a job)
- clean: test-only harness change plus a real-clock guard; proof 5/5 under load and a check pass, j1 mutation still caught.
## k4 (wave1-k4-review-report.md, 11 findings)
- must city_stop_panel.dart:83 lobby returns during the 300 ms city fade - reclassified decision: the old overlap was the whole stop; a 300 ms fade tail at the end is not the owner's finding. Not changed (delaying the release adds a timer in dispose). Owner ear check decides.
- must map_stop_music_test.dart:108 and :117 pass on the old code - fixed: both renamed "guard:" and the file header says they are regression guards. The six other tests fail on the old code (MUTATIONS.md).
- should city_stop_panel.dart:84 try/catch dead - kept: the spec asks for dispose that never throws after a SoLoud restart; defensive at the plugin boundary. code-health.
- should lobby_music.dart:320 round loop restarts from its top on release - open item, listed (needs owner ear call).
- should hold x pause / Get ready / results not tested - open item, code-health.
- should audio6a REPORT.md:25 / code-health:509 wording "fixed" - open: reads "fixed ... ear check pending"; the fade tail remains.
- should lobby cut immediate not listed as a decision - listed here.
- could magic 300 ms, file 371 lines, top-comment process noise (comment replaced) - code-health.
- city_audio_test "every City file is bundled and credited": PASSES on the batch tip (19 of 19, run Dec 1); the worker's claim is not real here.
