job: citynight1 g3y — City night saved and restored; late join at the slowest position; absent token holds
stop: no hook into PartyNight, NightSave or the night flow (stop3a w2d does that); no change to NightSave, night_state.dart or MatchSnapshot. If a version bump looks needed, stop and say so in the report.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/city_night.dart (new in g3w) · packages/party_host/lib/src/city/board.dart:50-178 (Gate, Token, Bolts) · packages/party_host/lib/src/city/rules.dart:205-225 (lateJoinTilePosition) · packages/party_host/lib/src/night/night_save.dart:1-45 and 85-130 (prefs and defensive-read style to copy) · packages/party_host/test/night_save_test.dart:1-40 (SharedPreferences.setMockInitialValues) · Owner: "A late player's token starts at the slowest district's position. An absent token holds still, and an absent player's build stop auto-saves Bolts."
changes: CityNight.toJson · CityNight.tryFromJson · CityNight.lateJoin · CityNight.setAbsent · CityNight.isAbsent · CityNightSave · party_city_night_v1
model: haiku
turns: 60
expected-min: 30
do:
1 city_night.dart: `String lateJoin(String playerId)`: the player takes the first unowned district (assignStarts order), a Token at `lateJoinTilePosition` of the present tokens' positions (all tokens if none is present), 0 Bolts; returns its road id; throws StateError when all 8 roads are owned or the id is already in. `void setAbsent(String id, bool absent)` replaces the Token with the absent flag set; `bool isAbsent(String id)`. `Map<String,Object?> toJson()` (gamesPlayed, kids flag, owners, tokens, bolts, gate roadId/tileIndex/kind/open) and `static CityNight? tryFromJson(Object? json, {ChampionDecider decider = const StubChampionDecider()})` returning null for anything missing or of the wrong kind; restoring also re-places and re-opens a saved gate.
2 NEW packages/party_host/lib/src/city/city_night_save.dart: `CityNightSave(SharedPreferences)` with key `party_city_night_v1`, `CityNight? load()` (corrupt or finished: clear and return null), `save(CityNight)`, `clear()`; no riverpod, no night/ import.
3 Tests: NEW packages/party_host/test/city/city_night_save_test.dart plus extend city_night_test.dart: toJson/tryFromJson round trip (Bolts, tokens, absent, open gate); corrupt json gives null; late join lands on the slowest present position with 0 Bolts and a free road; a ninth player throws; an absent token holds through moveToken; save, load, clear through mock prefs.
4 Before finishing run `dart analyze` on the files you changed and fix every info, warning and error on them.
allow: packages/party_host/lib/src/city/city_night.dart · packages/party_host/lib/src/city/city_night_save.dart · packages/party_host/test/city/city_night_test.dart · packages/party_host/test/city/city_night_save_test.dart
check: format analyze
report: docs/briefs/m17/citynight1/g3y-report.md
