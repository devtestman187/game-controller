# stop3b f5 report: mutation check of the wave 2 test fixes

## Summary

Mutation job. Each lib line was changed temporarily, the test file was run, and the line was restored with Edit. All three mutations were caught by the test the brief named. No test was weak, so no test file changed.

- **Mutation 1, points ignored** (`night_adapter.dart:40`, `placeRound` ranks by listed order). `night_adapter_test.dart` FAILS: 4 tests failed, including the points-0 test "a player with no points entry counts as 0 points when the round has no places". Its values: expected `{'ben': 2, 'ann': 1}`, actual `{'ben': 1, 'ann': 2}` (`test/city/night_adapter_test.dart:70`).
- **Mutation 2, no Opacity** (`local_shop_card.dart:98`, `return card.enabled ? tile : Opacity(...)` becomes `return tile;`). `local_shop_panel_test.dart` FAILS on "a disabled card is greyed to 0.45 opacity in every look and frame; an enabled card is not": `Found 0 widgets with type "Opacity" descending from ... localShopCard-road`, expected exactly one (`test/local_shop_panel_test.dart:156`). First failing case: `HostLook.menu`, frame 1200x540, scale 0.667.
- **Mutation 3, picked card not selected** (`local_shop_card.dart:68`, `selected: picked` becomes `selected: false`). `local_shop_panel_test.dart` FAILS on "the picked card is marked and shows its count and total": expected true, actual false, at "announces the pick" (`test/local_shop_panel_test.dart:143`), `HostLook.menu`. The `LocalShopCard.picked` assertions on line 141 still passed; only the Semantics check failed, which is the check the mutation targets.
- All three lib files were restored. `git diff --stat -- packages/party_host/lib` is empty. Both `night_adapter_test.dart` (21 tests) and `local_shop_panel_test.dart` (8 tests) are green on the restored code.
- No test file was changed, so `dart analyze` had no changed files to run on.

## Files changed

- `docs/briefs/m17/stop3b/f5-report.md`: this report.

No lib file and no test file changed. The lib edits were temporary and reverted.

## Decisions

- No backup copy was made. `/tmp` is outside the working directories and the sandbox asked for approval. The reverts used Edit with the exact original line as `new_string`, and the empty `git diff` on lib is the proof of a byte-exact restore.
- The mutation for point 1 keeps the function valid Dart: `{for (var i = 0; i < playerIds.length; i++) playerIds[i]: i + 1}`, which is listed order with no points.
- `tools/mine.sh` was run once at the end. It reported `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested`, because no tracked file is touched. The tests were run directly with `flutter test <file>`, which is on the allowed list.

## Checks

- Mutation 1, `flutter test test/city/night_adapter_test.dart` under the mutation: FAIL, 4 of 21 failing, including the points-0 test. Restored.
- Mutation 2, `flutter test test/local_shop_panel_test.dart` under the mutation: FAIL, grey test (`Found 0 widgets with type "Opacity"`). Restored.
- Mutation 3, `flutter test test/local_shop_panel_test.dart` under the mutation: FAIL, picked-mark test (`announces the pick`, expected true, actual false). Restored.
- `flutter test test/city/night_adapter_test.dart` on restored code: All tests passed, 21 tests.
- `flutter test test/local_shop_panel_test.dart` on restored code: All tests passed, 8 tests.
- `git diff --stat -- packages/party_host/lib`: empty after the restores.
- `tools/mine.sh`: `RESULT: ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested` (no touched files).
- `dart analyze`: not run, because no source file changed.

## Self-check (review-rules part A)

1. Host setups: test-only job; no host code changed. The tests that ran cover the TV and menu looks through `_each` (`forEachLook`).
2. Kept state: none added.
3. Combinations: the grey and picked checks run with and without `pickedId`, through the existing `_each` helper.
4. Stayed inside `allow:`. Lib edits were temporary and are reverted.
5. Nothing overstepped. The lib edits were in the allowed lib files and were reverted.
6. Every look: the failing runs reported `HostLook.menu`; the TV look runs in the same `_each` loop.

## Hand-over

The three mutations are proven: each one fails the test it targets, and the lib files match HEAD. No test needed a fix. The only file written is this report.

## Questions

1. The brief says "run the three test files green". I read it as the two test files the brief names, `night_adapter_test.dart` and `local_shop_panel_test.dart`. The third file, `rules_test.dart`, is not in this job's allow list, so I did not run it. Confirm if you meant it.
2. `flutter test` printed "Resolving dependencies / Downloading packages" on each run. `git diff --stat` shows no change to `pubspec.lock` or any other file, so this looks like a no-op, but check whether it wrote anything outside git's view.

## Suggestions

- `tools/mine.sh` runs nothing when no file is touched, so a mutation job that changes no file gets no test run from it. Either make it run the named test files, or have the brief name `flutter test <file>` as the check.

## Commit message — a draft

No commit: this job changed no tracked file. If the report is committed on its own, use:

stop3b f5: prove the wave 2 test fixes by mutation

The points-0 night test, the disabled-grey test and the picked-mark test each fail when their lib line is broken. Lib was restored byte-exact and no test was changed. The report records the three failures and the green runs.

## Status row

stop3b f5: done, the three wave 2 mutations are caught (points-0 night test, grey Opacity, picked Semantics); open: question 1 (rules_test not run) and question 2 (pub resolve on test run).

## Delete

- none
