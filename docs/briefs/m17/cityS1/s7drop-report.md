# cityS1 s7drop report

Files: `packages/party_host/test/systest/stop_drop_rejoin_test.dart` (new), this report. No lib change, no BLOCKED hook.

## What the code does (read first, asserted as is)
- A stop's own round (`ChoiceRound`, `connection/lib/src/choice_round.dart`) watches the connected phones. A phone that drops gets an away timer of `stopGrace` = 8 s (`stop_controller.dart:22`); at the end it is locked on Save with `byDefault` true. The host's 30 s away grace (`AwaySlots`) is not what decides the stop.
- On a rejoin inside the round the host sends the offer again (`_sendState`, `choice_round.dart:283`) with `picked` and `locked` of the held pick.
- The stop itself ends by its timer at `stopDuration` = 30 s. A phone away past 30 s therefore misses the whole stop.

## Tests
1. locked Build, drop 3 s, rejoin: lockedIds keeps the phone, the new offer has round 1, picked Build, locked true; reveal builds 1, byDefault false; Bolts equal the hand count.
2. drop before lock, 3 s, rejoin: not locked while away, new offer has picked null, locked false; its pick after the rejoin counts (builds 1, byDefault false).
3. drop before lock, away 10 s (past the 8 s grace): lockedIds has it (default), the rejoin offer shows picked Save, locked true; reveal saved, byDefault true; the others (local Save, phone-2 Build) are untouched; Bolts match.
4. away 32 s (past the stop and the 30 s grace): the stop closed meanwhile, reveal saved byDefault; after the rejoin no new offer (offers count unchanged), phone is a player again; Bolts match.

Computed values: reveal builds 1 for the Build pickers (tile cost from rules, `-cost` Bolts), Save bonus from `night.rules.saveBonus`; the hand count `rig.expected` is kept with `rig.pay`. The local player came 3rd and cannot afford a Build (a first draft expecting a Build there failed, so the test picks Save for it).

## Mutation (one)
`packages/connection/lib/src/choice_round.dart:260`: in `_onServerChange` the `!isLive && _connected.remove(id)` branch, delete the `_startAwayTimer(id)` call. Test 3 then fails (no default lock at 10 s). Alternatively in `_sendState` (line 295-296) send `picked: null, locked: false`: tests 1 and 3 fail.

## Bugs found
None. Note (not tested, design question): after a default Save, a phone that is back can still send a Build pick and `_storePick` (`choice_round.dart:157`) replaces the default. The phone's offer shows it locked, so its UI probably blocks it; the host does not.

## Runs
`flutter test packages/party_host/test/systest/stop_drop_rejoin_test.dart`: 4 tests pass, twice (about 30 s each). `tools/mine.sh`: ok (format, analyze, tests).

## Commit message
cityS1: system test for a phone dropping and rejoining mid-stop

Four systest cases for scenario 7: a locked pick survives a 3 s drop and
is offered again; an unlocked phone gets the offer and can still pick;
past the stop's 8 s grace the phone defaults to Save; away past 30 s it
misses the stop and is offered nothing on return. Test only, no lib change.

## Status row
s7drop: done (4 tests, stop drop/rejoin: kept lock, re-offer, 8 s default, missed stop); open: whether a returning phone may override its default Save.

## Delete
- none
