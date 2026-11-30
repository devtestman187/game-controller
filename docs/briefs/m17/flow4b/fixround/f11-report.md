# flow4b fix round f11: the compact shop header keeps the balance and the title whole

## Summary

- What changed: `LocalShopPanel._header` has one path now, the Wrap the tall panel already used; the compact `Row`
  with two `Flexible`s and the title's ellipsis are gone, and `_BalanceLine` no longer sets
  `TextOverflow.ellipsis`. In a 300 px panel the balance drops under the title instead of both being cut.
- Tests: the landscape-phone fit test now reads each header paragraph's layout (not `Text.data`) and asserts the
  whole title and balance are painted, in every look, at both phone frames, for `Your shop` and the gate pick's
  `Gate a rival`; it also asserts neither header `Text` asks for an ellipsis. Bolts go from 1 to 7 so the balance is
  the length the review measured.
- Red first, measured on today's code (`flutter test test/local_shop_panel_test.dart`, 13 passed, 1 failed):
  menu look, frame 960x540 at scale 0.667, `You have 7 Bolts`: the paragraph painted **146.0 px of the 170.08 px**
  the words need on one line and the last character had no box — an ellipsis took it.
- Green after the fix: 15 tests in local_shop_panel_test.dart; `tools/mine.sh` `OK 36 tests packages/party_host`
  (its churn revert reran the test against the old lib and saw it fail); road strip + city local shop 10 tests, the
  two stop view tests that mount the panel 21 tests, all pass.
- The existing fit assertions still hold with the two-line header: all three cards end above the lock button and
  `maxScrollExtent` is 0 in both looks at both phone frames, for both titles, so brief item 3 (winning height back)
  was not needed and no spacing changed.
- Decisions: used `ShopText.gatePickTitle` (`Gate a rival`) rather than the brief's literal "Gate a road" — it is
  the real title `city_stop_panel.dart:159` passes, and it is longer, so a harder case. Bolts 7, not 1, so the
  balance is the length the review's render notes measured.

## What I measured and how

`_expectWholeText` (test:122) takes the `RenderParagraph` of the header `Text`: if its box is as wide as
`getMaxIntrinsicWidth(double.infinity)` the words fit on one line and it returns; else it lays out the same span,
scaler and align at the box's width and checks the last character still has a box (an ellipsis drops it) and the box
is not shorter than the words need (a dropped line). A wrap onto a second line passes; `Text.data` cannot see either
cut, which is why the review's finding 1 said the old test could not.

## Checks

- `flutter test test/local_shop_panel_test.dart` — 15 passed (after the fix); 13 passed, 1 failed before it.
- `flutter test test/local_road_strip_test.dart test/city/city_stop_local_shop_test.dart` — 10 passed.
- `flutter test test/city/stop_view_test.dart test/city/stop_view_thumby_test.dart` — 21 passed (the two other
  places a `LocalShopPanel` is mounted, to be sure the taller header fits them too).
- `tools/mine.sh` — RESULT: ok, 2 files formatted, 1 package analyzed, 1 package tested, `OK 36 tests`.
- `dart analyze` on the two changed files — no issues.

## Self-check (review-rules part A)

1. Host setups: no host state is touched; the panel is stateless and its callers (TV, PC, "Play on this phone") are
   unchanged. The fit test mounts it in both looks at both landscape-phone frames, the 640x360 and 800x360 hosts.
2. Kept state: none added. The header reads `title` and `bolts` only; nothing starts or ends.
3. New state crosses: none — the header only wraps. Cards, reason, lock and change are untouched, so pause menu, host
   away, player away, Get ready, dropped link, results and leaving behave as before.
4. Inside allow: only `local_shop_panel.dart`, `local_shop_panel_test.dart` and this report were changed
   (`run.log` is written by `tools/mine.sh`).
5. Nothing to stop for: no file outside `allow:` was needed.
6. Every look: the fit test runs both looks (menu and TV) at both phone frames and the short-panel test covers the
   compact layout in both; the header is intrinsic, no fixed pixel height.

## Suggestions

- The review's "should" to extract `_PanelHeader` is not done: the brief allows only the compact header fix. Now that
  `_header` is one Wrap and reads the scope itself it is 15 lines, but it still returns a widget.
- The review's other shoulds (a compact road strip test for the dropped pills, the `LocalShopCompactScope` file)
  stay open; this job does not touch them.
- A two-digit balance (`You have 12 Bolts`, about 185 px) is untested; the Wrap gives it the full panel width, so it
  fits, but only 7 is measured.
- The gate title cut is not measured on the old code (the run failed first on the balance); it is the review's
  "Gate a ri…" render note. The fix path is the same one the balance measurement proves.

## Hand-over

Fixed and verified in tests only; no device or emulator was run. `dart analyze` clean on the changed files,
`tools/mine.sh` ok.

## Commit message

fix(host): the phone shop header wraps instead of cutting the balance

The compact shop header put the title and the balance in a row of two
Flexible children with an ellipsis, so a 300 px panel painted "You have
7 …" and a gate title "Gate a ri…". It now uses the one Wrap the tall
panel already had: both keep their whole words and the balance moves to
a second line. _BalanceLine no longer asks for an ellipsis.
The landscape-phone fit test reads each header paragraph's layout, so a
cut fails it, once per title in every look and both phone frames.

## Status row

flow4b f11: the phone shop header keeps the whole balance and gate title by wrapping; open: f10's stale report, the review's other shoulds and a device check.

## Delete

- none
