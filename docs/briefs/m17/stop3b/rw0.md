job: stop3b rw0 — Roadworks contracts: StopReveal.roadCrew, the Roadworks card id, and StopRounds.listsChoices (who may see the card)
stop: no card, no effect, no banner, no UI yet (jobs rw1, w2g3, rw2); no protocol change.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/city/stop_cards.dart:1-91 (ids, StopReveal with ==/hashCode) · packages/party_host/lib/src/city/stop_controller.dart:18-35 (StopRounds) · packages/party_host/test/city/stop_cards_test.dart · packages/party_host/test/city/stop_controller_test.dart:55-80 (StopRounds in the test rig) · owner Nov 27/28: "Old-app phones: no Roadworks card (compat policy). The host phone's own player gets the card through w2g."
changes: stopRoadworksId (new const 'roadworks') · StopReveal.roadCrew (new named param, default false, in ==/hashCode) · StopRounds.listsChoices (new ctor param, bool Function(String playerId), default every id true)
turns: 35
expected-min: 20
tests-first: exempt contracts with no behaviour; the tests are written and run first
do:
1 Tests: stop_cards_test.dart: StopReveal roadCrew defaults false and takes part in == and hashCode; stopRoadworksId == 'roadworks'. stop_controller_test.dart: a StopRounds built without listsChoices answers true for any id; one built with `(id) => id == 'a'` answers as given. Run them first.
2 stop_cards.dart: `const stopRoadworksId = 'roadworks';` (documented) and `this.roadCrew = false` on StopReveal (documented: the road crew built the player's next tile) with == and hashCode.
3 stop_controller.dart: StopRounds gets `this.listsChoices = _allListChoices` (a private top-level `bool _allListChoices(String _) => true`), documented: "whether the player's phone lists the choices capability or is the host phone itself; an old app is false and is offered no Roadworks".
4 Run dart analyze on the changed files and fix every info, warning and error. Then write the report.
allow: packages/party_host/lib/src/city/stop_cards.dart · packages/party_host/lib/src/city/stop_controller.dart · packages/party_host/test/city/stop_cards_test.dart · packages/party_host/test/city/stop_controller_test.dart
check: format analyze
report: docs/briefs/m17/stop3b/rw0-report.md
