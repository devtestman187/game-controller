job: citynight1 k5b — Kids preset reaches the City Rush rules (no Roadworks, no gate)
stop: no new rule values; do not change rules.dart, board.dart, city_night.dart or night_settings.dart (done in g3w and g3x).
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/night_adapter.dart:1-80 · packages/party_host/lib/src/city/city_night.dart (new in g3w: CityNight.start(kids:)) · packages/party_host/lib/src/night/night_settings.dart:34-90 (cityRush, isKids) · packages/party_host/lib/src/city/rules.dart:170-200 (roadworksOffered, gateOffered) · packages/party_host/test/city/night_adapter_test.dart · packages/party_host/test/city/roadworks_offer_test.dart · Owner: "Kids nights: no gate, no Roadworks."
changes: cityNightFor
model: haiku
turns: 35
expected-min: 20
do:
1 night_adapter.dart (the only city file allowed to import night/): add `CityNight cityNightFor(NightSettings settings, List<String> playerIds)`: throws StateError when `!settings.cityRush`; otherwise `CityNight.start(playerIds: playerIds, kids: settings.isKids, decider: NightChampionDecider())`.
2 Tests (extend night_adapter_test.dart, written and run first): kids settings with cityRush give `rules.kidsPreset` true, `roadworksOffered(place: 4, lowestPlace: 4, rules:)` false and `gateOffered(game: 3, gatesPlaced: 0, rules:)` false; normal City Rush settings give both true; Quick night settings throws StateError; the champion decider is the real chain (Plaza distance, then bolts, then shared).
3 Before finishing run `dart analyze` on the files you changed and fix every info, warning and error on them.
allow: packages/party_host/lib/src/city/night_adapter.dart · packages/party_host/test/city/night_adapter_test.dart
check: format analyze
report: docs/briefs/m17/citynight1/k5b-report.md
