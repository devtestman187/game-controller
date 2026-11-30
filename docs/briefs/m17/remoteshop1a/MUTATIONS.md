# Mutations (real outputs, recorded by the driver; nothing inferred)

## s3 on the base (cb62b5aa + briefs commit), before j4
Mutation: packages/connection/lib/src/choice_round.dart:246, `|| message.round != setup.round` removed (restored with git checkout afterwards).
- packages/party_host/test/systest/remote_stop_pick_test.dart: `+2 -1`, FAILED "a pick naming a stale round is ignored by the host" at line 67: `Expected: empty  Actual: Set:['phone-1']  a pick of another round locks no one`.
- packages/connection/test/choice_round_test.dart: `+38 -2`, FAILED "inProcess/webSocket a pick for a disabled or unknown card, another round, or from a phone without the cap is ignored".
Result: the existing tests already catch this mutation. The cityS1 note that s3 survived does not hold on this base. j4 adds only what is missing (the offered round's pick stays unchanged and unlocked).
