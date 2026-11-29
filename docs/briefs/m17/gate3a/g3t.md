job: gate3a g3t — with 7 rivals the gate pick shows the 6 furthest ahead, ties to the lower seat
stop: do NOT raise ChoicesMessage.maxCards (choices.dart:110 stays 6); no stop-controller change; no protocol change.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/gate_round.dart (all) · packages/party_host/test/city/gate_round_test.dart · packages/protocol/lib/src/choices.dart:105-112 (maxCards) · owner Q-G (Nov 28): "7 rivals show the 6 furthest ahead, ties by seat order (lower seat shown); maxCards = 6 (choices.dart:110) must NOT be raised."
changes: gateRivals ordering and cap (gate_round.dart) · gateCards uses the capped list
model: haiku
turns: 35
expected-min: 20
tests-first: exempt the new cases are written and run first
do:
1 Tests first in gate_round_test.dart (a night of 8 players): with 7 rivals gateRivals returns exactly 6, the ones with most tilesBuilt, a tie at the cut keeps the lower seat (slot order) and drops the higher; the result is listed furthest ahead first, ties in seat order; with 6 or fewer eligible rivals every one is listed (order furthest first, ties by seat); gateCards length is never above the protocol's maxCards; a rival whose next tile is the Plaza is not counted before the cut (a further-ahead Plaza-next rival never takes a card). Run them first.
2 gate_round.dart gateRivals: take gateTargets, stable sort by tilesBuilt descending (slot order breaks ties), take(ChoicesMessage.maxCards). Use the real constant, never a copy of 6; update the doc comments. Existing tests that expected slot order for fewer than 7 rivals change to furthest-first.
3 Run dart analyze on the changed files and fix every info, warning and error. Then write the report.
allow: packages/party_host/lib/src/city/gate_round.dart · packages/party_host/test/city/gate_round_test.dart · packages/party_host/test/city/stop_gate_test.dart · packages/party_host/test/city/city_stop_gate_pick_test.dart
check: format analyze
report: docs/briefs/m17/gate3a/g3t-report.md
