job: stop3a w2b — Phone shop cards and labels (Build count, Save +2, "Open gate" on Build when the next tile is gated)
stop: no CityNight change, no controller, no widget; pure functions and strings only. Never raise ChoicesMessage.maxCards.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/text/shop_text.dart (whole, 33 lines) · packages/protocol/lib/src/choices.dart:1-60 (ChoiceCard: title is cut at 24 code points, maxCount 1-9) · packages/party_host/lib/src/ui/shop_demo_screen.dart:25-45 (the demo cards: costs and ids) · packages/party_host/lib/src/city/rules.dart:183-202 (tile cost, affordable builds, buildCap) · plan: Build up to 3 per stop, Save +2, a gated next tile means the Build button opens the gate (one Build plus one tile's Bolts, no tile laid).
changes: ShopText.openGate · ShopText.openGateDetail · stopCards (new) · StopReveal (new) · stopBuildId (new) · stopSaveId (new)
turns: 60
expected-min: 25
do:
1 Tests first: NEW packages/party_host/test/city/stop_cards_test.dart, run it. Cases: 6 Bolts, cost 3, cap 3, 5 tiles left, not gated: Build cost 3, maxCount 2, enabled; Save present, enabled, id 'save'; 20 Bolts: maxCount 3 (cap); 2 tiles left: maxCount 2; 2 Bolts: Build enabled false (maxCount 1 on the wire) and Save still enabled; gated: Build title 'Open gate', maxCount 1, cost 3, enabled only with 3 or more Bolts; every title is 24 code points or fewer; ids unique; StopReveal equality.
2 NEW packages/party_host/lib/src/city/stop_cards.dart: consts stopBuildId = 'build', stopSaveId = 'save'; `List<ChoiceCard> stopCards({required int bolts, required int tileCost, required int buildCap, required int tilesLeft, required bool nextTileGated})` per the cases; `final class StopReveal` (const, ==, hashCode): playerId, builds (0 when saved or opened a gate), saved (bool), byDefault (bool), openedGate (bool, default false). Doc comments; imports only protocol and shop_text.
3 shop_text.dart: add openGate = 'Open gate' and openGateDetail = 'One Build, no tile'; keep every existing constant.
4 Run dart analyze on the changed files and fix every info, warning and error.
allow: packages/party_host/lib/src/city/stop_cards.dart · packages/party_host/lib/src/text/shop_text.dart · packages/party_host/test/city/stop_cards_test.dart
check: format analyze
report: docs/briefs/m17/stop3a/w2b-report.md
