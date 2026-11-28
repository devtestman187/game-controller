job: stop3a w2j — fix wave 3 review of the night flow: log a throwing stop hook, caption a scoreboard pause
stop: no change to flow rules or the stop; no screen; findings night_flow_controller.dart:339, night_captions.dart:20, night_flow_test.dart:96 of wave3-review-report.md.
read: docs/briefs/templates/COMMON.md · packages/party_host/lib/src/night/night_flow_controller.dart:75-135 (constructors) · :320-345 (_stop) · packages/party_host/lib/src/night/night_captions.dart:1-40 · packages/party_host/test/night_flow_test.dart:90-115 · packages/party_host/test/night_stop_pause_test.dart:1-60 · grep `typedef LogSink` and the advertiser.dart:66 default `(_) {}` pattern
changes: NightFlowController constructors (optional LogSink log) · NightCaptions paused wording · night_flow_test names
model: sonnet
turns: 50
expected-min: 30
do:
1 Tests first (night_stop_pause_test.dart): a stop hook that throws ends the stop, moves the flow on and sends one line with a short tag and the error to the log; the caption of a NightPaused in the scoreboard stage names the scoreboard (not "Round n paused"). Run them.
2 night_flow_controller.dart: an optional `log` parameter (LogSink, default a no-op, on both constructors); the hook's error is logged through it, then the stop ends. night_captions.dart: a pause at a scoreboard reads for the scoreboard; a pause in a round reads as before. Rename the night_flow_test.dart test at line 96 to name the scoreboard rule. The controller file stays under 380 lines (move _stop, _stopEnded, _afterStop into night_flow_stop.dart, a part file, if needed).
3 Run dart analyze on the changed files and fix every info, warning and error.
allow: packages/party_host/lib/src/night/night_flow_controller.dart · packages/party_host/lib/src/night/night_flow_stop.dart · packages/party_host/lib/src/night/night_captions.dart · packages/party_host/test/night_flow_test.dart · packages/party_host/test/night_stop_pause_test.dart · packages/party_host/test/night_captions_test.dart
check: format analyze
report: docs/briefs/m17/stop3a/w2j-report.md
