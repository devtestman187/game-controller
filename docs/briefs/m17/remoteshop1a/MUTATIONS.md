# Mutations (real outputs, recorded by the driver; nothing inferred)

## s3 on the base (cb62b5aa + briefs commit), before j4
Mutation: packages/connection/lib/src/choice_round.dart:246, `|| message.round != setup.round` removed (restored with git checkout afterwards).
- packages/party_host/test/systest/remote_stop_pick_test.dart: `+2 -1`, FAILED "a pick naming a stale round is ignored by the host" at line 67: `Expected: empty  Actual: Set:['phone-1']  a pick of another round locks no one`.
- packages/connection/test/choice_round_test.dart: `+38 -2`, FAILED "inProcess/webSocket a pick for a disabled or unknown card, another round, or from a phone without the cap is ignored".
Result: the existing tests already catch this mutation. The cityS1 note that s3 survived does not hold on this base. j4 adds only what is missing (the offered round's pick stays unchanged and unlocked).

## j1 (real output, tip bb33156b + hand-fix; run by the driver, files restored with git checkout)
1. night_start_screen.dart:137 `await followRoute(route)` -> `await route`: night_start_replace_test.dart `+13 -1`, only (d) "B-032: Escape in round 1 before a record drops the night" fails (`Expected: null  Actual: <Instance of 'NightState'>`). The (a) tests still pass: a RouteHandoff result is not null, so the start card keeps the night. This is not the mutation the spec names; it shows (d) is sensitive to the follow loop.
2. join_screen.dart:308 `RouteHandoff.replace(context, ...)` -> plain `Navigator.of(context).pushReplacement(...)` (the handoff reverted, the spec's mutation): `+9 -5`, FAILED: (a) join -> Start x4 (menu/tv, City Rush on/off) with `Expected: not null  Actual: <null>  the replaced route did not drop the night` (the message text is the test's wording; it means the night was dropped), and (f) "a pop at round > 0 keeps the night". CAUGHT.
