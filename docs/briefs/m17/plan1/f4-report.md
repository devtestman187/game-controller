# f4 report: three cites in section 2c (rows C1, C9, C18)

## Summary

Fixed three cites in `docs/test/system-test-plan.md` section 2c, as the wave 4 and 5 reviews asked. Docs only; no Dart changes.

- fixed: C1 cite `night_adapter.dart:114` -> `packages/party_host/lib/src/city/night_adapter.dart:89-93` (the file has 94 lines; `cityNightFor` is at 89-93). `night_start_screen.dart:41-44` kept.
- fixed: C9 added `packages/party_host/lib/src/night/night_director.dart:118-119` beside `night_captions.dart:43`. Read both: `night_captions.dart:43` is the phrase `'the same level again'`; `night_director.dart:118` is `levelChanged` when the tier differs from last round's, `:119` is `steady` when it equals.
- fixed: C18 added `landscape shop cards fit (widget test local_shop_panel_test.dart:351)` to Must see, and Automated? is now `not in systest (widget test local_shop_panel_test.dart:351 covers the landscape fit only)`. Read: line 351 is the `testWidgets` for "on a landscape phone all three cards end above the lock button...".

## Files changed

- `docs/test/system-test-plan.md`: rows C1, C9 and C18 of section 2c only (the three edits above). No other rows, intro line, section 0 or section 6 touched.
- `docs/briefs/m17/plan1/f4-report.md`: this report (new).

## Checks

- `tools/mine.sh`: RESULT ok: 0 file(s) formatted, 0 package(s) analyzed, 0 package(s) tested (docs only, so nothing to format, analyze or test). Run once; no fixes needed.
- Tests-first: exempt, docs only.

## Self-check

- Only the rows the brief names changed; the Must see of C18 keeps its existing wording and adds the test cite.
- C1 uses the full repo-relative path (as the other cites in the table do) rather than the bare `night_adapter.dart:89-93` in the brief.
- The shop_text.dart cites in C18 (`:52`, `:61`) and the other rows were not re-checked; out of scope.

## Questions

1. C18: the brief said "add it to the row" without naming a column. I put the test cite in Must see beside "landscape shop cards fit" and used the brief's exact text for Automated?. Say if you wanted it only in Automated?.
2. The brief's Automated? text names `local_shop_panel_test.dart:351` without the `packages/party_host/test/` prefix; I kept the brief's text as given. The other rows use the full path, so you may want the full path.

## Suggestions

- The C18 cites `shop_text.dart:52` and `:61` were not checked in this job; a later pass could confirm them.

## Commit message — a draft: a subject line under 72 characters, a blank line, then at most 8 lines on what changed and why.

```
docs: fix three cites in system test plan section 2c

Rows C1, C9 and C18 cited lines the reviews found wrong or incomplete.
C1 pointed at night_adapter.dart:114, which does not exist (the file has
94 lines); it now cites 89-93, where cityNightFor starts the City night.
C9 now also cites night_director.dart:118-119, the reason steady, next to
the phrase line. C18 cites local_shop_panel_test.dart:351, the widget test
for the landscape fit, and says it is not in systest.
```

## Status row

- docs: section 2c cites fixed for C1, C9 and C18 (wave 4 and 5 review findings); the other 16 rows were not re-checked in this job.

## Delete

- none
