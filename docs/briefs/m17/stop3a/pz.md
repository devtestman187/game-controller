job: stop3a pz — Never a gate on the Plaza tile: not offered, not placed, dropped on restore
stop: no rule NUMBER changes (owner Q2 A); do not touch gate opening, Roadworks or the simulator under tools/sim.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/board.dart:80-100 (placeGate; the Plaza is the last tile of each road) · packages/party_host/lib/src/city/rules.dart:218-235 (gateOffered, gateTargets, GateRoad) · packages/party_host/lib/src/city/city_night.dart:228-262 (tryFromJson gate part) · packages/party_host/lib/src/city/city_night_json.dart:58-90 · packages/party_host/test/city/board_test.dart:160-215 · packages/party_host/test/city/city_night_restore_test.dart:30-60 · packages/party_host/test/city/rules_test.dart:250-290 · owner Nov 28: Plaza gate "never; none is offered there and a saved one is dropped".
changes: Board.placeGate · gateTargets · CityNight.tryFromJson
turns: 60
expected-min: 25
do:
1 Tests first, run them: board_test.dart: flip "placeGate accepts the Plaza tile" (line ~174) to: placeGate on the Plaza tile throws ArgumentError and leaves no gate. rules_test.dart: gateTargets leaves out a rival whose next unbuilt tile is the Plaza (its road has roadLength - 1 tiles built), keeps one with roadLength - 2 built. city_night_restore_test.dart: flip "a gate on the last tile of its road restores" (line ~48-58): the night restores, and its board has NO gate (the rest of the save intact: tokens, Bolts). A gate index below zero or at the road length still makes tryFromJson return null (existing tests stay).
2 board.dart placeGate: throw ArgumentError when the chosen tile is a Plaza (doc comment says so).
3 rules.dart gateTargets: a road whose next unbuilt tile is the Plaza is not a target (guard only; no number changes; update the doc comment).
4 city_night.dart tryFromJson: when the saved gate stands on the Plaza tile (tileIndex == rules.roadLength - 1) drop just the gate: restore the night without placing it; do not reject the save.
5 Run dart analyze on the changed files and fix every info, warning and error.
allow: packages/party_host/lib/src/city/board.dart · packages/party_host/lib/src/city/rules.dart · packages/party_host/lib/src/city/city_night.dart · packages/party_host/lib/src/city/city_night_json.dart · packages/party_host/lib/src/city/city_night_save.dart · packages/party_host/test/city/board_test.dart · packages/party_host/test/city/rules_test.dart · packages/party_host/test/city/city_night_restore_test.dart · packages/party_host/test/city/city_night_test.dart
check: format analyze
report: docs/briefs/m17/stop3a/pz-report.md
