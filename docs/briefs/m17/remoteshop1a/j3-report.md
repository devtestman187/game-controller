# j3 report: everyone locked in -> reveal after 2 s

tests-first: the new files first failed to compile (no `lockInHold`); then the lib was changed.

## Files
- packages/party_host/lib/src/city/stop_controller.dart: `lockInHold` (2 s); `_holdTimer`, `_holdLeftMs`, `_holdCountedFromMs`; `_syncHold` after every change of a build round; pause/resume freeze and give back the time; stopped in cancel() and `_finish`.
- packages/party_host/test/city/stop_lock_hold_test.dart (new): 10 fake-clock cases.
- packages/party_host/test/systest/stop_lock_hold_wire_test.dart (new): 3 real-phone cases (wire).
- stop_controller_test.dart: unchanged.

## How the hold meets the deadline
Both close the same round. The round's `close()` is idempotent and `_finish` is guarded by `_done`, so the first one wins and `_finish` stops the hold timer. A lock at 29 s gives a hold due at 31 s, the 30 s deadline fires first: one close, one change announced (test "meets the stop deadline", counted 1 after the 4 lock changes). A lock at 28.5 s lets the hold close at 30.5 s... the deadline is still the earlier one only if it comes first; either way once.

## Design notes
- Every change while all seats are locked restarts the 2 s (a re-lock to another card counts as a change of the pick, spec "changes its pick cancels"). A change that leaves a seat unlocked drops the hold.
- The set is `round.players` all in `lockedIds` (a default counts). An away seat inside its grace is not locked, so the 30 s tell holds.
- Gate pick: `_isPicking` skips the hold (test: winner locks, still in the pick after 3 s).
- Paused: a hold that starts during a pause is kept frozen with the full 2 s and runs from resume.
- Test pitfall: the controller hears round changes in a microtask, so a fake-clock test must pump before it moves the clock (`_advance` does).

## Checks / computed values
- tools/mine.sh: OK, 113 tests, party_host analyzed, 3 files formatted.
- Values: hold 2000 ms; checks at hold-2 ms (running) and hold+2 ms (closed); pause at 1000 ms of the hold, paused 10000 ms, 1000 ms left after resume (checked at 998 running, 1002 closed); default test: grace 5000 ms, closed at 1000+5000+2000+2 = 8002 ms clock; deadline case: lock at 29000 ms into the stop, close announced once.
- Mutation (`false &&` in `_syncHold`, the hold never starts): the wire tests "every seat locked over the wire" and "a locked phone that drops" fail with "the state was not reached in 0:00:10.000000" (the reveal never comes); restored afterwards.

## Questions
1. The host-seat unlock is tested with `round.pick(id)` (undo); the real panel path is the same call.
2. "Reconnect unlocked in the hold" is tested over the wire as rejoin then tap unlock; a reconnect alone changes no lock.

## Commit message
remoteshop1a j3: build stop closes 2 s after every seat is locked

A build stop now holds `lockInHold` (2 s) once every seat of the round is
locked (a defaulted seat counts), then closes the round so the reveal follows.
Any change that unlocks a seat or alters a pick restarts or drops the hold;
pause freezes it, resume gives its time back, cancel and the finish stop it.
The gate pick, the dial, endsInMs and the wire are unchanged.

## Status row
j3 done: build stop closes 2 s after all seats lock (hold frozen by pause, dropped by an unlock); open: j4-j6.

## Delete
- none
