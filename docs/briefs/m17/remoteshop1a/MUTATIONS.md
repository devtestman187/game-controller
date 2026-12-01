# Mutations (real outputs, recorded by the driver; nothing inferred)

## s3 on the base (cb62b5aa + briefs commit), before j4
Mutation: packages/connection/lib/src/choice_round.dart:246, `|| message.round != setup.round` removed (restored with git checkout afterwards).
- packages/party_host/test/systest/remote_stop_pick_test.dart: `+2 -1`, FAILED "a pick naming a stale round is ignored by the host" at line 67: `Expected: empty  Actual: Set:['phone-1']  a pick of another round locks no one`.
- packages/connection/test/choice_round_test.dart: `+38 -2`, FAILED "inProcess/webSocket a pick for a disabled or unknown card, another round, or from a phone without the cap is ignored".
Result: the existing tests already catch this mutation. The cityS1 note that s3 survived does not hold on this base. j4 adds only what is missing (the offered round's pick stays unchanged and unlocked).

## j1 (real output, tip bb33156b + hand-fix; run by the driver, files restored with git checkout)
1. night_start_screen.dart:137 `await followRoute(route)` -> `await route`: night_start_replace_test.dart `+13 -1`, only (d) "B-032: Escape in round 1 before a record drops the night" fails (`Expected: null  Actual: <Instance of 'NightState'>`). The (a) tests still pass: a RouteHandoff result is not null, so the start card keeps the night. This is not the mutation the spec names; it shows (d) is sensitive to the follow loop.
2. join_screen.dart:308 `RouteHandoff.replace(context, ...)` -> plain `Navigator.of(context).pushReplacement(...)` (the handoff reverted, the spec's mutation): `+9 -5`, FAILED: (a) join -> Start x4 (menu/tv, City Rush on/off) with `Expected: not null  Actual: <null>  the replaced route did not drop the night` (the message text is the test's wording; it means the night was dropped), and (f) "a pop at round > 0 keeps the night". CAUGHT.

## j2 (tip 4b5742b2, real output)
choice_round.dart `_storePick`: the 4-line block `if (_picks[playerId]?.byDefault == true) { resend; return false; }` removed (a default pick can be replaced). packages/connection/test/choice_round_test.dart: `+36 -6`, FAILED (CAUGHT):
- inProcess a player away for the grace time gets the default, which no later pick can change
- inProcess a returning phone whose default is locked is sent that default again for each ignored pick
- inProcess a shop round: a player away past the grace is locked on Save +2, and a pick cannot change it
- webSocket a player away for the grace time gets the default, which no later pick can change (and the matching webSocket cases, 6 failures in all)
party_host stop_drop_rejoin_test + stop_controller_test passed unchanged under this mutation (the connection tests are the guard). File restored with git checkout.

## j3 (tip 6ad0c718, real output)
stop_controller.dart `_syncHold`: `_startHold(round, lockInHold.inMilliseconds)` replaced by `{}` (the 2 s hold removed). stop_lock_hold_test.dart + systest/stop_lock_hold_wire_test.dart: `+1 -2: Some tests failed`, CAUGHT, 13 tests failed (first four listed by the runner, then "... and 9 more"):
- a hold that meets the stop deadline closes the stop once (did not complete)
- a late change with one seat unlocked holds to the deadline (did not complete)
- a lock made during a pause starts its full hold at the resume (did not complete)
- a pause inside the hold freezes it and resume gives its time back (did not complete)
"did not complete" is the test harness wording when the round never closes in the test's time. File restored with git checkout (git status clean).
