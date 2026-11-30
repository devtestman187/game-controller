# cityS1 SPEC: automated system play tests for City Rush (headless)

Sources: E:/AI/m17-scoping/RESUME.md "GOAL (owner, restated Nov 29 evening)" s1 lines (L439-444); docs/test/system-test-plan.md :58, :71, :79, :90, :97. Base c2db3f63. Owner offline (Nov 30).

## Rules (owner 4A, quoted)
- Tests that expose a real app bug are NOT fixed in app code tonight. Keep the test, mark it skipped with reason `BUG: <one line>`, list it in REPORT.md with file:line, repro steps and severity.
- Do not weaken a test to make it pass. No change to gameplay, scoring, wire or protocol; MatchSnapshot.version stays 2, maxCards stays 6. Test-only helpers in test/ are fine. A scenario that needs an app-code hook: stop on it and report (brief report says `BLOCKED: <hook>`).
- Run: `cd packages/party_host && flutter test test/systest`. Real HostServer on a localhost WebSocket (`openSystest(tester, webSocket: true)`), real ControllerClient phones. No devices. Phones on the in-process link are `ownPlayer` (host screen, they pick on the panel); only WebSocket phones are REMOTE and get ChoicesMessage and send ChoicePickMessage over the wire. That is the known gap this batch closes.

## Shared rig (wave 1, file packages/party_host/test/systest/city_rig.dart)
`CityRig` is the generalized `_Rig` of city_night_frame_test.dart:57-165 (copy, do not edit that file):
- `static Future<CityRig> open(WidgetTester tester, {int remotePhones = 2, bool localPlayer = true, HostLook look = HostLook.menu, DiskPrefs? prefs, bool isNewNight = true, NightPicker picker = NightPicker.host, NightLength length = NightLength.five, bool mount = false})`: webSocket true; cityRush true; fake scheduler; a local player `Keys` when localPlayer; phones `phone-1..phone-N` (ids in `phoneIds`); starts the night when isNewNight; `mount` draws NightScoreboardScreen in the 1200x540 landscape frame (as `_FramedApp`); TV look sets `toyTvProvider`.
- Fields/getters: `t` (Systest), `scheduler`, `localId` (String?), `phoneIds`, `seats` (local first, then phones), `night` (CityNight), `expected` (hand-kept Bolts), `pay(map)`, `placeBolts(place, game)`.
- `Future<void> play(RoundResult r)` (as `_Rig.play`); `Future<List<StopReveal>> finishStop(int round, {Map<String,String> picks = const {}})` (picks: seat id to card id; default Build when affordable with a tile left, else Save; for a phone the pick goes over the wire); `Future<void> pickCard(String id, int round, String cardId)` (local: panel; remote: waits for the offer, then `phone.vote(index)`); `Future<void> gatePick(String winner, String rival)` (local winner on the panel, remote winner by wire from the gate offer whose cards start with `gate:`); `RoundResult solo(Map<String,int> points)`.
- Wave 2 and 3 jobs may not edit city_rig.dart; a missing helper goes in their own test file.

## Scenarios (one test file each, all under packages/party_host/test/systest/)
1. phone_host_night_test.dart: phone host (local player + 2 remote phones over WebSocket), whole 5-game night to ending and crown, Bolts match the hand count, crown by City Rush champion.
2. tv_host_night_test.dart: TV host, no local player, 5 and 8 remote phones; a whole night; every seat has a token in the CitySnapshot before/after, every seat is in the reveal, no ChoicesMessage over 6 cards (gate offers cut to the 6 furthest rivals with 8 seats).
3. remote_stop_pick_test.dart (with the rig): a remote phone's stop pick over the wire is applied on the host: lockedIds holds it, the reveal shows it (build vs save), Bolts change by the rules. Also an unlocked then locked pick, and a pick naming a stale round is ignored.
4. next_start_vote_test.dart: Next and Start now (NightFlowController.startNow/next) at the start card, a how-to card and a scoreboard of a City night; with picker vote and 3 remote phones voting over the wire: startNow/takeResult closes the vote with the phones' picks counted, a phone that never votes does not block.
5. gate_test.dart: a player wins the gate game and gates a rival (local winner, then a remote winner by wire): gate on the rival's road, the host screen's `gateBanner` shows when mounted, only the rival's remote phone is offered the open-the-gate Build card (others the plain card), placed once.
6. night_end_restart_test.dart: after game 5's stop the night is over, crown keys on the host screen, champions by City Rush rules, last game pays double; then restart flow (DiskPrefs host restart after the last stop: no re-run, crown stays; a new night can start).
7. stop_drop_rejoin_test.dart: a remote phone disconnects in the middle of a stop (before and after its lock) and rejoins within 30 s: its locked pick stays, a not-yet-locked phone gets the offer again and can pick; past 30 s it is away and defaults to Save. (Include only what the existing away rules allow; read packages/connection/lib/src/away_slots.dart.)

## Per job
Each test file: `systestWidgets`, `expect(tester.takeException(), isNull)` at the end, no real-time waits beyond `t.until`. Each job's report names the one guard a mutation should break (for the driver's mutation proof). Tests pin behavior already correct: briefs carry `tests-first: exempt`. A failing assertion that is a real app bug: `skip: 'BUG: ...'` on that test and the report lists file:line, repro, severity.

## Manual party-feel checklist
Added by the driver to docs/test/system-test-plan.md: pacing, reveal drama, music and stingers, readability from the couch, phone shop speed, dead time between games.

## Release notes
Tests are invisible to testers: RELEASE-NOTES.md is the audio6a text unchanged.
