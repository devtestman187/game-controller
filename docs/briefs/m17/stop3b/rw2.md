job: stop3b rw2 — TV banner "Road crew! X built a tile" and the Roadworks row at the reveal
stop: no change to the stop logic, the card or the provider; no protocol change; no banner for a Kids night (it never happens: the card is never offered).
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/ui/city_stop_view.dart (whole file, after job w2g3) · packages/party_host/lib/src/ui/city_stop_panel.dart · packages/party_host/lib/src/city/stop_cards.dart (StopReveal.roadCrew, rw0) · packages/party_host/lib/src/text/shop_text.dart (roadCrewBanner, roadworks; rw1) · packages/party_host/test/city/stop_view_test.dart (frames, looks, reveal cases) · packages/party_host/test/support/all_looks.dart · plan: "TV banner 'Road crew! X built a tile'." owner Nov 28: test at 1200x540 @0.667, 960x600 @1.333, 960x540 @2.0.
changes: Key stopRoadCrewBanner (new) · CityStopView shows the banner when any reveal has roadCrew · reveal row reads "Roadworks" for a roadCrew reveal
model: sonnet
turns: 80
expected-min: 40
tests-first: exempt new behaviour with no earlier version; the tests are written and run first
touch-target: exempt a TV screen with no tap targets
do:
1 Tests first (extend stop_view_test.dart): in every look and each of the three frames: a reveal with one roadCrew entry shows the banner (key stopRoadCrewBanner, text ShopText.roadCrewBanner(name)) and that seat's row reads ShopText.roadworks (with the by-default suffix rules unchanged); two roadCrew entries show one banner line per name or one joined line, no overflow; no roadCrew entry, or no reveal yet, shows no banner; the banner and the seat list both stay inside the body width (no paint in the Thumby side column) and every text is at least 12 real dp. Run them first.
2 city_stop_view.dart (split into city_stop_seats.dart if it would pass 380 lines): add the banner under the timer once the reveal is shown, and the `_status` case for StopReveal(roadCrew: true) before the builds case. Take the names from the seats list.
3 Run dart analyze on the changed files and fix every info, warning and error. Then write the report.
allow: packages/party_host/lib/src/ui/city_stop_view.dart · packages/party_host/lib/src/ui/city_stop_seats.dart · packages/party_host/lib/src/ui/city_stop_panel.dart · packages/party_host/test/city/stop_view_test.dart · packages/party_host/test/city/city_stop_local_shop_test.dart · packages/party_host/test/city/city_stop_mount_test.dart
check: format analyze
report: docs/briefs/m17/stop3b/rw2-report.md
