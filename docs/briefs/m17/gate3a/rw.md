job: gate3a rw — the Roadworks lastPlaces survive a save: CityNight toJson/tryFromJson
stop: city_night.dart is 375 lines and the lib gate is 380: put the decode helper in city_night_json.dart; no stop-saving; no protocol or snapshot change.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/city_night.dart:55-70,284-340 (lastPlaces, toJson, tryFromJson) · packages/party_host/lib/src/city/city_night_json.dart (boltsFromJson as the pattern) · packages/party_host/test/city/city_night_restore_test.dart · packages/party_host/test/city/city_night_save_test.dart · owner (Nov 28): "save Roadworks lastPlaces in CityNight toJson/tryFromJson, with a restore test. An old save that lacks the field must still load, defaulting to empty."
changes: CityNight.toJson key 'lastPlaces' · lastPlacesFromJson (new, city_night_json.dart)
model: haiku
turns: 40
expected-min: 25
tests-first: exempt new key; the new tests are written and run first
do:
1 Tests first in city_night_restore_test.dart: after applyRound, toJson()['lastPlaces'] equals the places; tryFromJson(night.toJson()) has the same lastPlaces and the same roadworksFor for every player; a json copy with the 'lastPlaces' key removed still loads and has empty lastPlaces; a copy with a wrong kind (a list, a non-int value, an id that is not a player) loads with empty lastPlaces for the bad part and does NOT reject the save. Run them first.
2 city_night_json.dart: `Map<String, int> lastPlacesFromJson(Object? json, List<String> owners)` returning only entries whose key is an owner and whose value is an int of 1 or more, and an empty map for anything else. city_night.dart: toJson adds `'lastPlaces': Map<String, int>.of(_lastPlaces)`; tryFromJson sets `night._lastPlaces` from it (the field is not final); update the toJson and lastPlaces doc comments (no longer "not saved"). Keep city_night.dart at 380 lines or fewer.
3 Run dart analyze on the changed files and fix every info, warning and error. Then write the report.
allow: packages/party_host/lib/src/city/city_night.dart · packages/party_host/lib/src/city/city_night_json.dart · packages/party_host/test/city/city_night_restore_test.dart · packages/party_host/test/city/city_night_save_test.dart · packages/party_host/test/city/city_night_test.dart · packages/party_host/test/city/city_night_provider_test.dart
check: format analyze
report: docs/briefs/m17/gate3a/rw-report.md
