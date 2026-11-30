# hud4c wave 5 review: f4 (commit a77b4972)

## Summary

Verdict: **needs Claude**
Counts: 3 must, 4 should, 1 could.
1. The f4 report claims a move of the phone Plaza pill to (296, 736) and an updated city_marks_test.dart; neither is in a77b4972 or the working tree. The pill is still at (672, 890).
2. The commit narrows the phone legend card from 470 to 420 units (city_hud.dart:29). The f4 brief says no other HUD piece moves, and the report does not mention it.
3. The f4 report has no self-check (review rules part A) and no Summary block.

## Findings

- **must** packages/party_host/lib/src/city/art/city_marks.dart:60 The pill is still at `Offset(672, 890)`, but f4-report.md:9-10 says it moved to (296, 736) and that city_marks_test.dart was updated; the commit does not touch either file → correct the report to say brief item 3 is not done, or finish that move as its own step.
- **must** packages/party_host/lib/src/ui/city_hud.dart:29 `_legendWidthPhone` changed from 470 to 420, which the brief's "no other HUD piece moves" forbids and f4-report.md does not list; SPEC.md:33 records it as an owner call still open → revert to 470 unless the owner confirms, and list it in the report (city_hud_test.dart:248 changed with it).
- **must** docs/briefs/m17/hud4c/f4-report.md:1 No self-check lines answer review rules part A (host setups, kept state, combination with pause and others, folder, stop) → add the one-line answers, each with its test (guidelines §11, review checklist item 7).
- **should** packages/party_host/test/city/city_hud_real_font_test.dart:201 The commit un-skips three real-font checks that the report says fail (legend clash 2.8 px; gate markers), so HEAD is red → Claude to choose: finish the move or revert a77b4972; the status row says open.
- **should** packages/party_host/test/city/city_hud_mount_test.dart:34 `_fredokaPlazaHalfWidthUnits` changed 144 → 196 while the pill is still at 672; the comment says it matches city_marks_test.dart, which is unchanged → revert to 144 until the pill moves, or move both together.
- **should** packages/party_host/test/city/city_hud_test.dart:149 `find.text(ShopText.timeUp), findsNothing` in the choosing test passes on the old code too (the caption shows only in the reveal), so it asserts nothing new → delete the line; the reveal test at :288 already covers the caption.
- **should** docs/briefs/m17/hud4c/f4-report.md:1 No Summary block in the first 40 lines; run-findings.md already lists this for f4 → add a Summary block at the top.
- **could** docs/briefs/m17/hud4c/SPEC.md:30 SPEC still describes the 470 legend, the pill at (672, 890) and the reveal caption; this job did not update it → update when the owner confirms the layout.

## Decisions to confirm

- Phone legend card 420 wide (city_hud.dart:29): an owner call in SPEC.md:33, applied in code without the brief asking for it.
- `cityHudRects` lost its `pixelRatio` parameter (city_hud.dart:72): fine, as the caption was its only user; confirm the signature change.
- Caption removed from the reveal (city_hud.dart:152): asked for by the brief; `ShopText.timeUp` stays for shop_demo_screen.dart:178.
- The commit is labelled "(incomplete)" with failing checks; Claude decides whether to keep or revert it.

## Could not check

- No tests or analyzer run: this review is read-only, and the render test rewrites PNGs. The 5 failures in the report, and the "fails before the lib change" proof for check (a), are unverified.
- Gate tests (city_gate_head_test.dart, gate_anchor_search_test.dart) and city_marks_test.dart were not read beyond the grep lines above.

## Commit message

review: hud4c wave 5 review of f4 (no code change)

Review of a77b4972 against f4.md, f4-report.md and the guidelines.
Findings: the report claims the Plaza pill move that is not in the tree;
the phone legend card was narrowed to 420 without a brief; the report has
no self-check or Summary; the commit leaves checks red. See the report.

## Status row

hud4c wave 5 review of f4: needs Claude (3 must, 4 should, 1 could); open: the Plaza pill move is not in the tree, the legend 420 change is unapproved, the report lacks its self-check, HEAD is red.

## Delete

- none
