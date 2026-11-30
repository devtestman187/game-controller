# flow4b fix round: review of f8, f9 and f10

## Summary

needs Claude
- Counts: must 3, should 4, could 5.
- Top three:
  1. The compact shop header (f10's c) cuts the balance to "You have 7 …" and the gate-pick title to "Gate a ri…" in a 300 px panel; the new fit test cannot see it because it reads `Text.data`, not the painted text.
  2. f10-report.md:3 still says the fit test fails and its numbers are for a 200x260 panel with the test font; the committed test mounts 300x393 with the real fonts and passes (I ran it: 15 tests).
  3. No proof the f10 fit test fails on the pre-f10 code: the worker says it wrote the code first, and the test was changed after its measurement.
- Ran: `flutter test` on local_shop_panel_test, local_road_strip_test, city_stop_local_shop_test, night_scoreboard_card_test, night_scoreboard_frame_test, city/stop_reveal_map_test — all pass; `dart analyze lib test` (party_host) — no issues.

## Findings

- **must** packages/party_host/lib/src/ui/local_shop_panel.dart:140 The compact header gives the balance a `Flexible` with ellipsis beside the title in a 300 frame px panel, so at 640x360 and the 800x360 host the balance paints "You have 7 …" and a gate-pick title paints "Gate a ri…" (render notes, docs/code-health.md:498), against owner must-have 3's "Bolt balance … in landscape"; the fit test at :354 reads `Text.data` and cannot see it → let the balance wrap to a second line as the Wrap did, or shorten the compact string. *Needs a ShopText (shared text) or layout change outside f10's allow.*  — fixed bfe140b9 (f11: the header wraps, no ellipsis; the fit test now reads the painted paragraphs and failed first)
- **must** docs/briefs/m17/flow4b/f10-report.md:3 The report says "the new fit test still fails" and its measured numbers (:19-25, Roadworks card 214 px high) are for a 200x260 panel with the test font, but the committed test mounts 300x393 with the real fonts and passes; its commit draft (:41) also says "fit test red" → rewrite the status, the numbers and the commit draft to the committed test.  — fixed b9897033 (report rewritten to the committed test)
- **must** packages/party_host/test/local_shop_panel_test.dart:313 f10 says it wrote the code before the test and the runner's revert never ran on it, so it is unproven that this test fails on the pre-f10 code (the report's red run was a different, 200x260 test) → run the committed test against `cfc704a5`'s lib files (mine.sh churn) and record the failure, or state in the report that it is unproven.  — fixed b9897033 (committed fit test run on the old lib: fails, Roadworks bottom 442 vs area bottom 321; recorded in f10-report.md)
- **should** packages/party_host/test/local_shop_panel_test.dart:345 The fit test only mounts unpicked, unlocked cards and its one greyed card says the short "Road is finished"; the taller compact cases, a picked title ("Build 1 = 3 Bolts" from `ShopText.counted`) and the long reason "Need 3 Bolts, you have 1", are not checked for fit → add a picked and a short-of-Bolts pass to the same test.
- **should** packages/party_host/lib/src/ui/local_road_strip.dart:86 The compact strip (heading, Free and Up-to-here pills dropped, cells kept) has no test: local_road_strip_test.dart mounts it without a scope and the panel tests never assert the pills are gone → add a case under `LocalShopCompactScope(isCompact: true)`.
- **should** packages/party_host/lib/src/ui/local_shop_panel.dart:128 `_header` is a new 27-line function that returns a widget (a Row and a Wrap), which guideline §3 replaces with a named widget → extract `_PanelHeader` and pass `isCompact`, `title` and `bolts`.
- **should** packages/party_host/lib/src/ui/local_shop_card.dart:29 `LocalShopCompactScope` is a second public type in a file whose other public type is `LocalShopCard`, against guideline §3's one public type per file → move it to local_road_strip.dart (or its own file when the allow list permits).
- **could** packages/party_host/test/local_shop_panel_test.dart:30 This doc line is 174 columns and `_phonePanelSizes` (:31) holds the same `Size(300, 393)` twice, indexed in parallel with `_phoneFrames` → wrap the comment and use one const `Size`.
- **could** packages/party_host/test/night_scoreboard_card_test.dart:118 `_pumpScoreboard` now takes six parameters (device plus five named) over guideline §3's five → pass the look with the device as one record.
- **could** packages/party_host/test/night_scoreboard_card_test.dart:242 The two 8-player tests run at one size (640x360) in both looks; 852x393 and 1920x1080 have the same 392 body, so the size spread G9 asks for is not shown → add 1920x1080 to the between-rounds test.
- **could** packages/party_host/test/city/stop_reveal_map_test.dart:114 Both f8 (:242) and f9 added tests to existing files, against G9's "new tests in a NEW file"; both briefs name those files, so the conflict is the briefs' — f9 reported it, f8 did not → decide the rule before the next round.
- **could** docs/briefs/m17/flow4b/f8-report.md:22 "The winner's row … is taller, so the final-scores case needs the scroll too; that test covers it" is loose: the final-scores test asserts no exception only, and eight rows scroll whatever the winner's row does → say what the test checks.

## Decisions to confirm

- f10 changed `localShopCompactHeightPx` from 260 of card area to 400 of panel height (local_shop_panel.dart:12); a panel now scrolls in one column from 400 to 452 where the old rule chose two columns, e.g. the 420 default panel in local_shop_panel_test.dart:25, so most of that file no longer exercises compact.
- The compact card's second line is `ToyType.frameSmall` (20, 13.3 real dp here), not the `ToyType.frame.body` (22) the brief's decision 2(a) names (local_shop_card.dart:126, :132); this came with Claude's hand-fix, which the report does not state.
- The compact strip drops both pills, so the gold planned cells and the free drive-on tile lose their labels; brief 2(b) asked for it, but the road view then says less than before at exactly the sizes the owner must-have is about.
- `LocalShopCompactScope` sits in local_shop_card.dart because f10's allow list had no new file; confirm that is where it stays.
- The fit test loads the real fonts (`loadLookFonts`, test:317) while the rest of this file and the brief's evidence use the test font, so the measured case differs from what the brief described.
- f8's scroll threshold is a row count (6), so a 7- or 8-row card scrolls even on the 572 px tablet body where every row fits; harmless, but it is not "the body is too short".

## Could not check

- Whether the f8 and f9 tests fail on the old code: reasoned only (the 8-row card overflowed by 56 px; the old pill checked `step` and `passedId` alone), no revert run and no run-findings entry.
- Whether the f10 fit test fails on the old code: not run (see finding 3); reasoned estimate, old compact cards title+cost+detail ≈ 100 px each, two rows ≈ 208 px against a card area of about 170 px, so `maxScrollExtent` 0 would fail.
- The full party_host suite: only the six files above were run; the combined check's pass is taken from run.log (:01:57-02:04 after f7).
- The painted truncation itself: not re-rendered; it is taken from docs/code-health.md:498 and the 300 px panel width, and the fit test does not see painted ellipsis.
- 852x393 and 1920x1080 at 8 players, and any real device, were not run.
- Whether a panel gives the shop 392 or 393 frame px on a landscape phone: the test mounts 393, the frame test says the body is 392; either is under 400, so compact either way.
- Kid-safe text (B8) is checked only on the strings the diff touches.

## Commit message

docs: fix round review of flow4b f8 f9 f10

Review of the three hand-committed jobs against the coding guidelines,
the review rules and their briefs. Writes findings only.
Three must findings: the compact shop header truncates the balance and
the gate-pick title, f10's report still says the fit test fails where
it passes, and the fit test is unproven against the old code.
Four should and five could findings follow.

## Status row

flow4b f8-f10 review: 12 findings (3 must, 4 should, 5 could); open: the compact header truncation, f10's stale report and the unproven fit test.

## Delete

- none
