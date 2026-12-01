# k3 report: "the same level again" only for the same tier; Candy Harbor label

## Summary

STOPPED at step 1 of k3.md, as the brief requires. No lib or test file was changed, and no test was written.

Step 1 grep result: `DirectorReason` is read in `night_flow.dart`, `night_flow_controller.dart`, `night_flow_provider.dart`,
`night_pick.dart`, `night_pick_provider.dart`, `night_captions.dart` and the scoreboard screen. One of those values is recorded
as an event value:

- `packages/party_host/lib/src/night/night_flow.dart:91`:
  `Map<String, Object?> get facts => {'round': round, if (reason case final why?) 'reason': why.name};`
  `NightHowTo.facts` records the director's reason by its enum name (`'steady'`, `'opening'`, ...).
- `NightEvent` equality also uses `facts` (`night_flow.dart:59-62`).

If `steady` is no longer returned for a tier change, a `NightHowTo` event for every tier-change round carries
`'reason': 'levelChanged'` instead of `'steady'`. The brief's stop line says no event value may change, and step 1 says
to stop in that case.

Mitigating facts, which do not change the stop:

- In production, `NightFlowController.onEvent` is not wired: `night_flow_provider.dart:37-38` passes no `onEvent`.
  The only event list is the in-memory `_events` and its `events` getter (`night_flow_controller.dart:128-159`), and no
  code outside `night_flow_controller.dart` reads it.
- No stats or export code in `packages/party_host/lib` reads `NightEvent.facts` or `DirectorReason.name`.
- The caption phrase (`_howToPhrase`) is the only user-visible effect of the change.
- `night_how_to_reason_test.dart:43` and `:48-51` build `NightHowTo` directly with `DirectorReason.steady`, so they do not
  depend on the director.

The director's PICK is not affected by the change: the new rule only changes the `reason` of the returned `DirectorPick`.

Other findings, for the next job or the decision:

- `packages/party_host/lib/src/city/art/city_marks.dart:66` is the only occurrence of `Candy Harbour` in `packages/`.
  No test or render string names the label. The label change is ready if the job is re-scoped.

## Blocked

- Step 1 stop condition: a recorded event value (`NightHowTo.facts['reason']`, `night_flow.dart:91`) would change. Steps 2 to 5
  were not started.

## Questions

1. Is the `NightHowTo` facts value (`'reason': why.name`) a "recorded event value" under the brief? My reading: it is an
   event fact, but events are not persisted or exported in production (see Summary). If it is not recorded, reply "proceed",
   and I will do steps 2 to 5 as written.
2. If the facts must not change, which option do you want?
   a. Map `levelChanged` to `'steady'` in `NightHowTo.facts` only. This keeps the event value but makes the name lie.
   b. Accept the shift and update the event fact tests.
   c. Add a `facts` name for the new reason that is also `'steady'` for old events (needs a version field; a design choice).
   My recommendation is (b), once you confirm events are not recorded.

## Suggestions

- If option (b) is chosen, add a `NightHowTo` facts test for a tier-change round to the new test file, so the value is pinned.

## Hand-over

- Files changed: none. No `git` command was run. `tools/mine.sh` was not run, because nothing changed.
- Self-check (review-rules part A), not applicable because no code changed: 1 host setups, 2 kept state, 3 combinations,
  4 folder and allow-list (no file outside `allow:` touched), 5 stop named here, 6 looks (none).

## Commit message — a draft

No commit: the job stopped at step 1 with no change. Draft for when the question is answered:

```
Say "a different level this time" when the tier changes

The director's steady reason now covers only a repeat of the same tier.
A tier change with a steady table gets DirectorReason.levelChanged and
the caption "a different level this time". The pick itself is unchanged.
Candy Harbour is labelled Candy Harbor on the stage.
```

## Status row

k3 STOPPED at step 1: `NightHowTo` records the director reason's name (`night_flow.dart:91`), so the steady-to-levelChanged change would shift a recorded event value. Open: decide whether that event value may change (Question 1); the job is not started, no file changed.

## Delete

- none
