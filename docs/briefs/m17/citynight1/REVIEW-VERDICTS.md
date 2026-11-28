# Wave 1 verdicts (g3x, g3w): 0 must, 8 should, 1 could
- city_night.dart:88 game count rises before a throw - real, minor behaviour fault - fix job f1
- city_night.dart:181 lanes lack laneOf (painter reads it) - real - fix job f1
- city_night.dart:102 unknown team winner ignored - real - fix job f1
- city_night.dart:129 untested `|| token.absent` branch - invalid here: g3y adds setAbsent with its test (wave 2)
- city_night_test.dart:178 misnamed absent test - minor, code-health (g3y adds the real absent test)
- city_night_test.dart:187 distance tie-break not decisive - minor, code-health
- rules_test.dart:126 places 5-8 pins today's values - minor, accepted (it is the only pin of the provisional constant)
- night_setup_screen.dart:105 _rows 51 lines - minor, code-health
- city_night.dart:39 line over 120 - trivial: dart format in check
- city_night_test.dart:100 duplicated start order - minor, code-health
- Decisions: isKids formula and forNight receiver - accepted. cityRush noun name - accepted (brief named it). Kids chip turns City Rush off, Quick night after City Rush keeps five rounds - owner question.

# Wave 2 verdicts (k5b, g3y): 0 must, 7 should, 2 could
- city_night_save.dart:26 load without decider (stub champions after restore) - real - fix job f2
- city_night_save.dart:8 doc says saves after each change - trivial - fixed in f2
- city_night.dart:304/224/332 reject paths untested - real - fix job f2
- city_night_test.dart:227 new tests in an existing file - minor, code-health (brief named it)
- city_night.dart:274 codec in the model, 356 lines (under the 380 gate) - minor, code-health (split file in the stop3a batch)
- city_night_save.dart:47 no LogSink on corrupt save - minor, code-health (same as NightSave's boundary)
- city_night.dart:39 line over 120 - trivial: format in check
- g3y-report.md:33 and k5b-report.md:27 wording - invalid, workers' reports, no code
- Decisions: gate on the Plaza tile, setAbsent throw, Future<void> save/clear, StateError for Quick night - accepted, noted for stop3a.

# Run review verdicts (round 1): 0 must, 6 should, 6 could
- city_night.dart:125 spend ghost - real - f3
- city_night.dart:178 late-join price vs restore - real - f3 (restore keeps the start-count price; whether a late joiner should change the price band is an owner question)
- night_settings.dart:46 const ctor lets cityRush with three - real - f4
- city_night_save.dart:11 doc - trivial - f4
- restore test group name / doc (could) - f4
- city_night.dart:39 over 120 - f3
- tests-first checks one file per job - minor, tooling code-health
- night_setup_screen.dart:83 _nightTypeRow helper - minor, code-health
- codec move, distanceTiles naming, duplicated helpers, code-health line wording, f2 report Summary - minor, code-health
- Open questions 1-12: 2, 3, 4 owner questions (below); 5-8, 10-12 accepted as noted.

# Round 2 (wave 4 review of f3 f4): 2 must, 2 should, 3 could
- city_night.dart:40 over 120 columns (must) - invalid: line 40 is 119 columns after f3 (awk checked); the 127-column line is city_night_save.dart:11
- city_night.dart:239 forNight throws for startPlayers 0 or 9 (must) - real, fix job f5 (fixed in f5)
- city_night_save.dart:11 over 120 - real - f5
- city_night.dart:233 startPlayers vs owners (could) - f5
- f3 tests not run on the old code - minor (the runner's tests-first covers one new file per job; f3 added no new file); accepted
- test placement, duplicate assertion, code-health line 451 stale - minor, code-health

# Round 3 (wave 5 review of f5): 0 must, 2 should, 2 could
- test names and f5-report wording (reason of the guard), 9-player test name - minor, code-health
- f5-report has no part A self-check - minor, code-health (every fix report)
- city_night.dart:40 121 columns - invalid: awk finds no line over 120 in city/*.dart, night_settings.dart, night_setup_screen.dart
