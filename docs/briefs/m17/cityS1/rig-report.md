# cityS1 rig report

tests-first: exempt (system tests pin behavior that is already correct; no lib change).

## Files
- packages/party_host/test/systest/city_rig.dart (248 lines): CityRig, CityScheduler and the framed app, generalized from city_night_frame_test.dart (not edited). Phones are WebSocket, so remote.
- packages/party_host/test/systest/remote_stop_pick_test.dart (99 lines): scenario 3, three tests.

## Tests and what each guards
1. remote phone locks its stop pick over the wire; reveal shows build and save: lockedIds is empty at open, then {phone-1} after its vote, then {phone-1, phone-2} after phone-2's vote (the panel was never used for them); reveal phone-1 builds 1 / not saved, phone-2 builds 0 / saved, local saved, nobody by default; Bolts equal the hand count (expected: phone-1 5-3=2, phone-2 3+2=5, local 2+2=4, tileCost 3, saveBonus 2); tilesBuilt(phone-1) is 1.
2. a pick naming round offer.round + 99 locks no one; a right-round pick afterwards still locks.
3. an unlocked vote locks no one; the locked vote then locks once; one reveal, one Build, Bolts match.

Computed values: game 1 solo points phone-1 3, phone-2 2, local 1 pay 5, 3, 2 (placementBolts).

## The one mutation
packages/connection/lib/src/choice_round.dart:246: drop `|| message.round != setup.round` from the guard. Test 2 then locks phone-1 on the stale pick and fails. (For the main test: in `_storePick` ignore `locked`; test 1 fails on the lockedIds expectations.)

## Bugs found
None. BLOCKED: none.

## Runs
flutter test remote_stop_pick_test.dart: 3 passed (first run), tools/mine.sh: ok, 3 tests (second run). dart analyze on both files: no issues.

## CityRig public API
- `static Future<CityRig> open(WidgetTester tester, {int remotePhones = 2, bool localPlayer = true, HostLook look = HostLook.menu, DiskPrefs? prefs, bool isNewNight = true, NightPicker picker = NightPicker.host, NightLength length = NightLength.five, bool mount = false})`
- fields: `Systest t`, `CityScheduler scheduler`, `String? localId`, `List<String> phoneIds`, `Map<String,int> expected`
- getters: `ProviderContainer container`, `CityNight night`, `List<String> seats`
- `void pay(Map<String,int> bolts)`, `int placeBolts(int place, int game)`, `RoundResult solo(Map<String,int> points)`
- `Future<void> play(RoundResult result)`, `Future<List<StopReveal>> finishStop(int round, {Map<String,String> picks = const {}})`, `Future<void> pickCard(String id, int round, String cardId)`, `Future<void> gatePick(String winner, String rival)`
- `CityScheduler`: `asked`, `fires`, `schedule(Duration, void Function())`.

Not exercised by a test yet: gatePick (remote winner path), look: tv, mount: true, and finishStop re-sending a pick that is already locked (worked in tests 1 and 3).

## Commit message
cityS1: CityRig and remote stop pick system test

Add test/systest/city_rig.dart, a shared rig of a City Rush night with
WebSocket phones, and remote_stop_pick_test.dart: a remote phone's stop pick
over the wire locks, reveals as build or save and pays by the rules; a
stale-round pick is ignored; an unlocked then locked pick counts once.

## Status row
cityS1 rig: CityRig + scenario 3 (remote stop pick) done, 3 tests pass; gatePick, TV look and mount paths of the rig are untested until scenarios 2, 5.

## Delete
- none
