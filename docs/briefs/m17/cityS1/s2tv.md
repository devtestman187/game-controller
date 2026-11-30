job: cityS1 s2tv — TV host with 5 and 8 remote phones, whole night
stop: no change to any file under lib/ or to city_rig.dart or other tests; no protocol, wire, scoring or gameplay change; do not weaken a test: a real app bug becomes skip: 'BUG: <one line>' plus a report entry
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/cityS1/SPEC.md · packages/party_host/test/systest/systest_support.dart:1-322 · packages/party_host/test/systest/city_night_frame_test.dart:57-190 · packages/party_host/test/systest/city_rig.dart · owner 4A: tests that expose a real app bug are NOT fixed in app code tonight, keep the test, skip it with reason BUG
changes: cityS1Probe_s2tv
model: sonnet
turns: 80
expected-min: 35
tests-first: exempt system tests pin behavior that is already correct on the base; no lib change
do:
1 Write packages/party_host/test/systest/tv_host_night_test.dart for scenario 2 of SPEC.md, using CityRig (SPEC "Shared rig"). Read the lib code the scenario touches before asserting (grep, do not guess names). Two tests (5 phones, 8 phones), localPlayer false, look HostLook.tv. Assert every seat has a token in cityStopProvider before/after snapshots, appears in the reveal, and every offer a phone received has 1-6 cards (ChoicesMessage.maxCards); with 8 seats the gate offer lists at most 6 rivals. Gate winner is a remote phone picking over the wire.
2 Run it with: flutter test packages/party_host/test/systest/tv_host_night_test.dart (from the worktree root). Run it twice to see it is stable. If an assertion fails because of a real app bug: keep the test, add skip: 'BUG: <one line>', and put file:line, repro steps and severity (low/medium/high) in the report. If you need an app-code hook: stop and write BLOCKED: <hook> in the report.
3 The report has: the tests and what each guards, the ONE mutation (file, line, what to break) that should make the main test fail, bugs found, run results. Run dart analyze on the new file before finishing and fix every info.
allow: packages/party_host/test/systest/tv_host_night_test.dart
check: format analyze
report: docs/briefs/m17/cityS1/s2tv-report.md
