job: cityS1 rig — shared CityRig and scenario 3: a remote phone's stop pick over the wire
stop: no change to any file under lib/ or to the existing systest files; no protocol, wire, scoring or gameplay change; do not weaken a test: a real app bug becomes skip: 'BUG: <one line>' plus a report entry
read: docs/briefs/templates/COMMON.md · docs/briefs/m17/cityS1/SPEC.md · packages/party_host/test/systest/systest_support.dart:1-322 · packages/party_host/test/systest/city_night_frame_test.dart:1-190 · packages/party_host/lib/src/night/city_stop_provider.dart:55-110 · packages/connection/lib/src/choice_round.dart:240-300 · owner 4A: tests that expose a real app bug are NOT fixed in app code tonight, keep the test, skip it with reason BUG
changes: CityRigHelper
model: sonnet
turns: 80
expected-min: 40
tests-first: exempt system tests pin behavior that is already correct on the base; no lib change
do:
1 Write packages/party_host/test/systest/city_rig.dart: class CityRig exactly as SPEC.md "Shared rig" says (copy and generalize _Rig, _Scheduler, _FramedApp of city_night_frame_test.dart; do not edit that file). Phones are WebSocket (openSystest webSocket: true) so they are remote: pickCard for a remote seat waits for the offer of that round and sends phone.vote(index of the card id). Keep it under 300 lines; document every public member.
2 Write packages/party_host/test/systest/remote_stop_pick_test.dart for scenario 3: a night with a local player and 2 remote phones; after game 1 the stop opens; phone-1 picks Build and phone-2 picks Save over the wire (assert lockedIds holds each only after its lock, the host panel was not used for them); after closing, the reveal shows builds/saved for each, Bolts equal the hand count. Also: a pick naming the wrong round is ignored (send a ChoicePickMessage by phone.client.sendChoicePick with round + 99; assert lockedIds unchanged); an unlocked pick then a locked one counts once.
3 Run: flutter test packages/party_host/test/systest/remote_stop_pick_test.dart (from the worktree root), twice. A failing assertion from a real app bug: keep the test, skip: 'BUG: <one line>', report file:line, repro, severity. App-code hook needed: stop, write BLOCKED: <hook> in the report.
4 The report has the tests and what each guards, the ONE mutation (file, line, what to break) that should fail the main test, bugs found, run results, and the final CityRig public API (signatures). Run dart analyze on both new files and fix every info.
allow: packages/party_host/test/systest/city_rig.dart · packages/party_host/test/systest/remote_stop_pick_test.dart
check: format analyze
report: docs/briefs/m17/cityS1/rig-report.md
