job: stop3a w2h — fix wave 2 review of the stop view tests: the 12 dp floor is exercised, the scroll test scrolls
stop: no lib change; only stop_view_test.dart (wave2-review-report.md stop_view_test.dart:120 and :148).
read: docs/briefs/templates/COMMON.md · packages/party_host/test/city/stop_view_test.dart (whole file) · packages/party_host/lib/src/ui/city_stop_view.dart:90-166 (the 12 dp floor at about line 115, the seat list)
changes: stop_view_test cases only
turns: 40
expected-min: 20
tests-first: exempt test-only fix; the new cases are written and run first
do:
1 In stop_view_test.dart: add a frame whose scale puts the smallest text under 12 dp (for example 0.4: 22 px x 0.4 = 8.8 dp) and assert every text of the view is at least 12 real dp there; the case must fail if the floor in city_stop_view.dart is removed (check by reading the code, do not edit it).
2 The case named "a narrow body puts the seats under the map and a long list scrolls": add a 9+ seat case that scrolls (drag or scrollUntilVisible) and asserts the last row is reachable, and name each case for what it checks. Fix the `_buildCount` doc ("The number of tiles built").
3 Run dart analyze on the changed file and fix every info, warning and error.
allow: packages/party_host/test/city/stop_view_test.dart
check: format analyze
report: docs/briefs/m17/stop3a/w2h-report.md
