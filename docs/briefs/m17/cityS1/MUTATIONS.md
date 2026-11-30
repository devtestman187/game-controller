# cityS1 mutation proofs (HEAD 957fd848, run Nov 30; logs mut-s*.log beside this file)
| row | test | mutation | result | failing line |
|---|---|---|---|---|
| s3 | remote_stop_pick_test | packages/connection/lib/src/choice_round.dart:246 drop `|| message.round != setup.round` | SURVIVED (all 3 passed) | none |
| s2 | tv_host_night_test | gate_round.dart:47 `maxCards + 1` | FAIL (8-phone test) | "the state was not reached in 0:00:10" at city_rig.dart:206 gatePick via tv_host_night_test.dart:58 |
| s1 | phone_host_night_test | city_night.dart:159 drop `+ rules.saveBonus` | FAIL (both looks) | Expected <7> Actual <5>, "the Bolts of local-1 after the night, by hand" |
| s4 | next_start_vote_test | night_pick_provider.dart:105 `takeResult(...)?.variant` replaced by `null` (vote result ignored) | FAIL (3 tests) | Expected 'bumperRound:spinning-tops' Actual 'bumperRound:pinball' |
| s5 | gate_test | stop_controller.dart:244 `nextTileGated: false` | FAIL (2 tests) | gate_test.dart:69 (_gateAndOpen), called from :99 |
| s6 | night_end_restart_test | night_final.dart:18 drop `|| city.stopCommitted(night.rounds)` | FAIL (2 tests) | night_end_restart_test.dart:81 and :123, Expected true Actual false |
| s7 | stop_drop_rejoin_test | packages/connection choice_round.dart:261 `_startAwayTimer(id)` -> `{}` | FAIL (2 tests) | stop_drop_rejoin_test.dart:127 Expected contains 'phone-1', Actual {'local-1','phone-2'} |

Note: choice_round.dart is in packages/connection/lib/src, not party_host. Row s3 mutation was applied exactly (diff confirmed) and the test file passed: the REPORT claim "FAIL (stale-round test)" is NOT reproduced.

## Skip findings
No `skip: true`, "SKIPPED" or "BUG" in any test name. Only matches: systest_support.dart:288-300 (the unused `systestWidgets(skip:)` parameter, defaults null) and two prose uses of "skipped" in reasons (next_start_vote_test.dart:124, night_end_restart_test.dart:138).

## Declaration counts (grep -c, lines incl. helpers/comments)
city_night_frame 3, city_rig 1, gate 2, next_start_vote 2, night_end_restart 3, night_grace_save 6, night_vote_phones 8, phone_host_night 1, remote_stop_pick 3, stop_drop_rejoin 4, systest_support 4, tv_host_night 1.
