# wave7 review: flow4b s7 (render tool)

## Summary
Verdict: **needs Claude**
Counts: 2 must, 6 should, 5 could
1. The shop frames are not the state the brief asked for: `saveBolts` adds 2 Bolts, not 1, and a tap on the greyed Build card is silent (test:132, :268).
2. The test passes while a layout error is on screen: `takeException` clears the 56 px ToyCard overflow (test:211, :273).
3. The "mid-way" reveal frame is drawn before the first tile, so it is not mid-way (test:257).

## Findings
- **must** packages/party_host/test/city/flow4b_render_test.dart:132 `saveBolts('p1')` adds `rules.saveBonus`, which is 2 in `CityRules.standard` (packages/party_host/lib/src/city/rules.dart:71), so the shop shows 2 Bolts, not the 1 the brief and s7-report Q3 assume → set the balance to 1 explicitly and assert the balance text before the frame is saved.
- **must** packages/party_host/test/city/flow4b_render_test.dart:211 and :273 `tester.takeException()` clears any raised layout error, so the test passes while the night scoreboard overflows by 56 px (s7-report Q1), which weakens the check → let a raised exception fail the test, or fail it on any exception not listed in an allow-list, and report the overflow to Claude as a lib defect.
- **should** packages/party_host/test/city/flow4b_render_test.dart:257 The reveal frame is pumped to `revealStartMs` (400 ms, packages/party_host/lib/src/city/stop_reveal_steps.dart:12), which is the wait before the first tile, not the mid-way frame in brief item 1(c) → pump to a time when the overtake tile is on the map and assert the callout there.
- **should** packages/party_host/test/city/flow4b_render_test.dart:86 Every frame, including the phone-host frame (:48), is mounted with `HostLook.tv`; phone and tablet hosts use the menu look (packages/party_host/test/support/all_looks.dart:14-15), so those PNGs show the wrong look (review rule A6) → mount the tablet and phone frames in `HostLook.menu` as well, or render both looks.
- **should** packages/party_host/test/city/flow4b_render_test.dart:268 `warnIfMissed: false` hides a missed tap on the greyed Build card, so "Build picked" (brief 1(d)) is never shown and nothing fails → assert the pick, or stop and ask Claude how a greyed card gets picked.
- **should** packages/party_host/test/city/flow4b_render_test.dart:275 `overlap.txt` is written only after the loop, so the first failing `expect` (:233-237) leaves no overlap file and no later PNGs (brief item 2 wants the lines written) → write each line as its frame is measured, before the `expect`.
- **should** docs/briefs/m17/flow4b/s7-report.md:20 Brief item 3 asks for the PNG paths and the overlap lines in the report; the report gives neither values, only "could not read" → Claude reads overlap.txt and records its six lines in the report.
- **should** docs/briefs/m17/flow4b/s7-report.md:1 The report has no review-rules part A self-check (A1 to A6), which docs/coding-guidelines.md §11 requires → add one line per item with the test that shows it.
- **could** packages/party_host/test/city/flow4b_render_test.dart:95 `_mountStop` is about 48 lines, over the ~40-line function guideline → split the stop setup from the shop setup.
- **could** packages/party_host/test/city/flow4b_render_test.dart:95 `int game` is a flag (0 gate, 1 shop) read at :132 and :135 → use a `bool isShop` parameter.
- **could** packages/party_host/test/city/flow4b_render_test.dart:227 and :240 `finish()` is skipped when an `expect` fails, so the stop is not torn down → wrap the body in `try`/`finally`.
- **could** packages/party_host/test/city/flow4b_render_test.dart:279 `expect(lines, hasLength(...))` only checks the loop's own count and cannot fail for a content reason → drop it, or assert each overlap line's `overlap=false`.
- **could** packages/party_host/test/city/flow4b_render_test.dart:32 The default output folder `E:/AI/m17-scoping/flow4b-renders` is a hard-coded absolute path in a test (worker extract: no hard-coded paths) → keep it only if the owner wants it, and say so in the report.

## Decisions to confirm
- Shop PNGs are named `shop-<frame>-host.png`, not `shop-<frame>.png` as briefed (s7-report Q2): confirm the new names, or the brief is updated.
- The shop runs on 2 seats (s7-report Q3, not in the brief): confirm this is fine for the look being shown.
- The reveal frames draw `StopRevealMap` alone with 3 seats (s7-report Q4); the brief asked for the reveal, not the 8-seat stop view: confirm.
- Layout errors are recorded, not failed (test:211): this hides defects from the test result; see the first must.
- Device size is taken as frame × scale (test:45-49, so TV is 1920x1080): the brief's "960x540@2.0" is read this way; the brief does not say it.
- The default render folder is a fixed `E:/` path (test:32): the brief asked for it; confirm.

## Could not check
- `E:/AI/m17-scoping/flow4b-renders/` (the PNGs and `overlap.txt`) could not be read: read permission was refused, so the six overlap values and the PNG content are unchecked.
- The test was not run: it writes PNGs outside the allowed folders. `dart analyze packages/party_host/test/city/flow4b_render_test.dart` reports no issues.
- Whether `bolts(p1)` starts at 0 is not read; the 2-Bolt finding assumes the standard rules only.
- The PNGs were not looked at, so layout quality in each frame is unjudged.

## Commit message
docs: wave 7 review report for flow4b s7

Review of the flow4b render tool (s7) against the coding guidelines, the
review rules and its brief. Writes findings only; no code changed.
Two must findings: the shop frame shows 2 Bolts (saveBonus) not 1, and
layout exceptions are cleared by takeException, so an overflow passes.
Six should and five could findings are listed in the report.

## Status row
flow4b s7 review: 13 findings (2 must, 6 should, 5 could); open: fix the shop balance and Build pick, the reveal frame, TV-look phone frames and the cleared layout errors; the overlap values are unread.

## Delete
- none
