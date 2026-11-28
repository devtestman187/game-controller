job: stop3a w2f — fix wave 2 review: a Quick night clears a stale City save, the mid-night-joiner team filter is tested, no `!` in citySnapshot
stop: no change to team-round inference, saves, or any screen; findings of wave2-review-report.md only (party_night.dart:96, city_night_provider.dart:40, city_snapshot.dart:12).
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/night/party_night.dart:56-135 · packages/party_host/lib/src/night/city_night_provider.dart:1-60 · packages/party_host/lib/src/city/city_snapshot.dart:1-40 · packages/party_host/test/city/city_night_provider_test.dart · packages/party_host/test/party_night_test.dart (how a night is started)
changes: PartyNight.start · the city snapshot player list is built without a bang (signature unchanged) · CityNightNotifier.recordRound (test only)
turns: 50
expected-min: 25
do:
1 Tests first (add to city_night_provider_test.dart and party_night_test.dart), run them: (a) a Quick night (settings.cityRush false) started while a City night is saved leaves cityNightProvider null and the save cleared, and a following recordRound changes nothing; (b) a team round (no place stats) won by a player who joined after the night started does not throw and pays only the night's players; (c) citySnapshot of a night builds one entry per player with their token.
2 party_night.dart start: when the settings are not City Rush, call the City notifier's clear() so an old City night cannot take this night's rounds. A City Rush start is unchanged.
3 city_snapshot.dart: build the player list from `for (final id in night.playerIds) if (night.tokenOf(id) case final token?) ...`; no `!`.
4 Run dart analyze on the changed files and fix every info, warning and error.
allow: packages/party_host/lib/src/night/party_night.dart · packages/party_host/lib/src/city/city_snapshot.dart · packages/party_host/test/city/city_night_provider_test.dart · packages/party_host/test/party_night_test.dart
check: format analyze
report: docs/briefs/m17/stop3a/w2f-report.md
