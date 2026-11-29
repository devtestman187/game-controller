# stop3b f2 report: wave 2 review findings fixed in tests

## Summary

Test-only job. No lib file changed. Four test changes, all from `wave2-review-report.md` findings 1-4 and the first could.

- **must, `night_adapter_test.dart:66-70`**: the points-0 test now lists `ben` first: `placeRound(['ben', 'ann'])` with points `{'ann': 5}`, expecting `{'ben': 2, 'ann': 1}`.
  - Current rule: ben = 1 + count(listed with more points) = 1 + 1 (ann, 5 > 0) = 2; ann = 1 + 0 = 1.
  - Old listed-order rule: ben would be 1, ann 2, so the test now fails on the old code.
- **should, `local_shop_panel_test.dart:28`**: `_toleranceDp` 0.05 → 1e-6. The 48 dp and 12 dp floors stay. Every look and frame passed at 1e-6, so no rounding failure needed a wider tolerance.
- **should, picked mark**: the picked test also checks `Semantics(selected: true)` through a new helper `_announcedSelected`. It is true for `build` (picked) and false for `save` and `road`. The existing `LocalShopCard.picked` checks stay.
- **should, grey**: new test "a disabled card is greyed to 0.45 opacity in every look and frame; an enabled card is not". The `road` card has exactly one `Opacity` with `opacity == 0.45` (lib constant `_disabledOpacity = 0.45`, `local_shop_card.dart:17`). The `save` card has no `Opacity`. Runs in all looks and the three frames via `_each`.
- **could, `rules_test.dart:148`**: test renamed to `teamDrawBolts is 2 Bolts`. Assertion unchanged.

## Files changed

- `packages/party_host/test/city/night_adapter_test.dart`: points-0 test uses listed order `['ben', 'ann']`, expects `{'ben': 2, 'ann': 1}`, with a comment.
- `packages/party_host/test/local_shop_panel_test.dart`: `_toleranceDp` 1e-6 with a new comment; new helper `_announcedSelected`; picked test asserts Semantics selected; new grey test.
- `packages/party_host/test/city/rules_test.dart`: test name changed to `teamDrawBolts is 2 Bolts`.
- `docs/briefs/m17/stop3b/f2-report.md`: this report.

## Checks

- `tools/mine.sh`: `OK 92 tests packages/party_host`; `RESULT: ok: 3 file(s) formatted, 1 package(s) analyzed, 1 package(s) tested`. Run once, after the last edit. mine.sh runs the format and analyze steps, so no separate `dart analyze` was run; it reported no findings on the package.
- Tests that fail on the old code: not measured for the new Semantics and grey assertions (see below). The points-0 test fails on the old listed-order rule by my computation above, not by a run.

## Not done: mutation check

The brief asks that each new assertion be checked against a temporarily broken lib line. That needs an edit to `local_shop_card.dart` or `night_adapter.dart`, which are outside the three allowed test files, and the job says any other file change fails it. So I did not do it. The assertions are therefore unproven against a broken lib. To finish it, run the check in a separate step that may touch lib:
- `night_adapter.dart:40`: change the rule to listed order; the points-0 test should fail.
- `local_shop_card.dart:98`: remove the `Opacity` wrapper; the grey test should fail.
- `local_shop_card.dart:68`: set `selected: false`; the picked-mark Semantics test should fail.

## Decisions

- Semantics check uses `Semantics.properties.selected == true` on the Semantics widgets under the card key, not `tester.getSemantics`. `getSemantics` returns a merged node whose flags depend on the GestureDetector, so the widget-level check is more direct. Not verified against a broken lib (see above).
- Grey test is a new `testWidgets`, not added to the tap test, so a failure names the grey rule.

## Questions

1. Should the mutation check (above) be run in a follow-up job that is allowed to touch the lib files?
2. `_pump` in `local_shop_panel_test.dart` still takes 7 parameters (review could-finding, not in this job's list). Leave as test-only, or split it?

## Suggestions

- The `_announcedSelected` helper could move to `test/support/` if another panel test needs it.

## Self-check (review-rules part A)

1. Host setups: this is a panel test; the look and frame loops cover the TV and menu looks through `forEachLook` and the three frames. Not a host-setup change.
2. Kept state: none added.
3. Combinations: the grey and picked checks run with `pickedId` and without; the locked case is unchanged.
4. Stayed inside the three allowed files and the report.
5. Nothing overstepped; the lib mutation check was skipped for this reason.
6. Every look: `_each` runs every look and frame for the new grey test and the picked-mark assertions.

## Hand-over

Test-only changes are in place and `tools/mine.sh` is green. Lib mutation check is still open (see "Not done").

## Commit message — a draft

Pin wave 2 review findings in shop and night tests

Points-0 night test now lists the 0-point player first, so listed order no longer passes it.
Panel tolerance drops to float rounding (1e-6) so 48 and 12 dp floors are exact.
Picked card checked through Semantics(selected); disabled card checked at 0.45 opacity.
Rename teamDrawBolts test to say what it asserts.

## Status row

stop3b f2: wave 2 review test fixes done (points-0, tolerance, picked Semantics, grey 0.45); open: mutation check against broken lib lines, not run (lib outside allow).

## Delete

- none
