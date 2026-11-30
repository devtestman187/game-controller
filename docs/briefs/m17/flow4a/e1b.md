job: flow4a e1b — a restart after game 5 still runs the last stop
stop: do not touch scoreboard screens, night_final or city_stop_provider (e1a); no new saved field
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/flow4a/MUSTHAVES.md (item 1, known issue) · packages/party_host/lib/src/night/night_save.dart:20-40 · packages/party_host/lib/src/city/city_night_save.dart:20-40 · packages/party_host/lib/src/night/party_night.dart:60-75 · packages/party_host/lib/src/night/night_flow_provider.dart (all) · packages/party_host/lib/src/night/night_flow_controller.dart:80-115 · night_save_test, city/city_night_save_test, night_flow_provider_test, night_flow_controller_test
changes: NightSave.load keepOver · CityNightSave.load keeps a finished night · NightFlowController.resumed playedRounds <= rounds · flow provider City Rush resume branch
model: sonnet
turns: 80
expected-min: 45
tests-first: exempt; write the restart tests first and run them (they fail on the base)
do:
1 Cause today: after game 5 NightState.isOver, so NightSave.load clears the party night (night_save.dart:32), CityNightSave.load clears a night with gamesPlayed >= nightGames (city_night_save.dart:30), and nightFlowControllerProvider returns null when played >= rounds, so the last stop never runs after a restart.
2 Fix, City Rush only: CityNightSave.load keeps a night whose games are all played; PartyNight.build passes `keepOver: true` to NightSave.load when cityNightProvider holds a night (it reads it); NightSave.load(keepOver) keeps an isOver night with round > 0 that did not end early. Quick nights load exactly as today.
3 nightFlowControllerProvider: with a City Rush night (cityNightProvider non-null) and played == rounds, build NightFlowController.resumed(playedRounds: rounds). Relax its assert to playedRounds <= rounds and replay each round with lastRound = (round == rounds) so NightFlow accepts it (NightFlow._matches). It ends at the last scoreboard and arms the stop; a committed stop (stopCommitted) then runs nothing and the night goes on to its ceremony and end.
4 Tests: save round-trip (Quick unchanged; City kept at game 5; cleared by end()); provider test: a City night loaded with 5 games gets a controller whose stopHook runs round 5 once, and not again when committed; a Quick night after round 5 still gets no controller; resumed(playedRounds == rounds) reaches the scoreboard of the last round.
5 Before finishing run `dart analyze` on your changed files and fix all infos.
allow: packages/party_host/lib/src/night/night_save.dart · packages/party_host/lib/src/city/city_night_save.dart · packages/party_host/lib/src/night/party_night.dart · packages/party_host/lib/src/night/night_flow_provider.dart · packages/party_host/lib/src/night/night_flow_controller.dart · packages/party_host/test/night_save_test.dart · packages/party_host/test/city/city_night_save_test.dart · packages/party_host/test/night_flow_provider_test.dart · packages/party_host/test/night_flow_controller_test.dart · packages/party_host/test/city/city_night_provider_test.dart · packages/party_host/test/systest/night_grace_save_test.dart · docs/briefs/m17/flow4a/e1b-report.md
check: format analyze
rules: docs/briefs/m17/flow4a/MUSTHAVES.md
report: docs/briefs/m17/flow4a/e1b-report.md
