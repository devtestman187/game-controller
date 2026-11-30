# flow4b f1 report: no overtake at a tie of zero; Road is finished reason first

## Summary

STATUS: stopped in part. Part 1 (reveal passedId rule, tests, mine.sh) is done. Part 2 (LocalShopPanel reason order) is not
done: the panel cannot know whether tiles are left, and the one place that could tell it (`city_stop_panel.dart`) is not in
`allow:`. No change was made to `local_shop_panel.dart` or `local_shop_panel_test.dart`.

Changed:
- `packages/party_host/lib/src/city/stop_reveal_steps.dart`: `_passedId` now requires the rival's lead to be above 0.
  A seat's first tile over a level-at-0 rival passes nobody. Doc comment updated to say so.
- `packages/party_host/test/city/stop_reveal_steps_test.dart`:
  - new: `a tie at 0 gives no pass` (before all 0, p1 builds 1: passedId null).
  - new: `a rival at 1 is passed by a builder going from 1 to 2` (r1 1→2, r2 at 1: passedId 'p2').
  - changed: the hold test's passing case now starts at r1=1, r2=1 (rival level at 1), so it still passes the rule.
    Its numbers are unchanged: 3900 ms passing, 3000 ms quiet.
  - changed: the long-reveal test. Its first tile used to pass p2 at 0; under the new rule it passes nobody.
    Expected value is now 400 + 40·600 + 2000 = 26400 ms, cut to 20000 ms. The cap assertion is unchanged.

Tests run in this job (tools/mine.sh, run once, then no fixes needed):
- `OK 95 tests packages/party_host`
- `RESULT: ok: 5 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`

Which new tests fail on the old code: the tie-at-0 test (old code gave 'p2'). The rival-at-1 test passes on old and new code;
it is a guard against over-tightening. The hold test (3900) and the long test (cap 20000) also give the same values on old code,
so they are not regressions proofs.

Self-check (review-rules part A):
1. Host setups: the reveal is pure logic with no host-setup branch; covered by the unit tests above only. Not checked on device.
2. Kept state: none added. Empty reveal ("no builds gives no steps") still gives no steps and the start+settle hold.
3. Combinations: not affected; the change is confined to the pass flag.
4. Folder and allow: only the four allowed files plus this report were touched.
5. Stops: the panel part, see Questions.
6. Looks: no UI changed in this part; the panel's 640x360 card-fit cases were not touched.

## Blocked: part 2 (LocalShopPanel reason order)

`LocalShopPanel` receives `bolts`, `road`, `cards`, and nothing about tiles left. `ChoiceCard` carries only `enabled`, `cost`,
`maxCount`. A disabled Build is either "bolts short" or "no tile left"; `_reasonFor` cannot tell which when bolts < cost.
The brief's required case ("no tiles left and Bolts short reads Road is finished") cannot be expressed without that input.
A partial inference (bolts >= cost and disabled → no tile left) would not satisfy the brief, so I did not make it.

## Decisions

- Part 1 done as specified; the rival-lead-above-0 condition is applied to the rival's lead, as the brief's wording says.
- Existing tests that assumed a tie at 0 passes were updated rather than kept, because they encode the rule being removed.

## Hand-over

Not done: part 2. Nothing staged or committed.

## Questions

1. Which input should the panel take for tiles left? Suggested: add `int? tilesLeft` to `LocalShopPanel`, and pass
   `night.tilesLeft(id)` from `packages/party_host/lib/src/ui/city_stop_panel.dart` (outside this job's `allow:`). Then
   `_reasonFor` checks `tilesLeft == 0` first, then `bolts < cost`. Shall I do that as a follow-up job with that file allowed?
2. Should the long-reveal test keep an overtake too (so it covers the cap with a pass in the sum)? I left it without one.

## Commit message — a draft

Reveal: a tile over a rival level at 0 is no overtake

A seat's first tile over a rival still at 0 passed nobody in the
TV reveal, but the reveal counted it as an overtake and held the
callout. Now a rival counts as passed only when its lead is above 0,
so the callout shows only real overtakes. Tests cover a tie at 0,
a rival at 1, and the hold and cap values under the new rule.
LocalShopPanel reason order is not done: it needs a tiles-left input.

## Status row

m17 flow4b f1: reveal overtake at a tie of 0 fixed and tested; Road-is-finished reason order open (panel needs tiles-left input from city_stop_panel.dart, outside allow).

## Delete

- none
