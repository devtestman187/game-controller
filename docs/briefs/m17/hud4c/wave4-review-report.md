# hud4c wave 4 review (r, f3)

## Summary
- Verdict: needs Claude
- Counts: must 2 · should 9 · could 6
- 1. The three real-font clearance tests are all skipped (city_hud_real_font_test.dart:154, 174, 187), so the open clashes (phone Plaza pill vs legend, 9.7 px; two gate markers vs the timeUp caption) are guarded by nothing; run.log:137 records the file as passing on the old code.
- 2. Neither report answers the review-rules part A self-check (r-report.md:10, f3-report.md:16).
- 3. The render rig writes to a hard-coded E: folder outside the repo, and a missing folder fails silently (hud4c_render_test.dart:25, 62-71).

## Findings
- **must** packages/party_host/test/city/city_hud_real_font_test.dart:154 All three clearance tests are skipped (lines 154, 174, 187), so the open clashes are not enforced; run.log:137 says the file passes on the old code → Claude decides the HUD fix in a fix brief, then the skips come off.
- **must** docs/briefs/m17/hud4c/r-report.md:10 Neither r-report.md nor f3-report.md answers review-rules part A (the six self-check lines, each with its test) → add the six one-line answers, each naming its test, to both reports.
- **should** packages/party_host/test/city/hud4c_render_test.dart:62 The `catch` in `_renderDir` (lines 67-69) returns null silently, so a missing folder gives no PNGs and no message, and r-report.md:14 cannot confirm the 15 files → log through LogSink, or fail the test when the folder cannot be made.
- **should** packages/party_host/test/city/hud4c_render_test.dart:25 `_defaultRenderDir` is an `E:/AI/...` path literal that writes outside the repo (review-rules A4, guidelines §2) → take the folder from the environment variable only, or get Claude's decision (see Decisions).
- **should** packages/party_host/test/city/hud4c_render_test.dart:180 `_frame` has six parameters (tester, directory, f, seats, kind, raised; guidelines §3 allows five) → pass a small value object, or fold `directory` and `raised` into one.
- **should** packages/party_host/test/city/hud4c_render_test.dart:219 `_frames.length * 5` uses a bare 5 (guidelines §2) and the count is not explained → name a `_picturesPerFrame` constant with a doc comment (open, reveal, and banner at 8 seats).
- **should** packages/party_host/test/city/hud4c_render_test.dart:142 `!` after `toByteData` with no line proving the value is set (guidelines §2) → `if (data == null) fail('...')` before use.
- **should** packages/party_host/test/city/hud4c_render_test.dart:133 Only the TV look is rendered (`HostLook.tv`); review-rules A6 says UI sizes are tested under every look → the brief chose TV only; either add `forEachLook` or confirm the choice (see Decisions).
- **should** packages/party_host/test/city/hud4c_render_test.dart:199 The rig has no case that shows it fails (no injected overflow or strip overlap); run.log:138 records it as passing on the old code, exempt by its brief → add one negative case, or state in the report that the checks were never seen failing.
- **should** packages/party_host/test/city/city_hud_real_font_test.dart:46 The skip reason sits in a doc comment on two bool constants (lines 46-50), not on the tests; the brief asked for the reason on the test → pass a String reason to `skip:` at lines 154, 174 and 187.
- **should** packages/party_host/lib/src/city/art/city_marks.dart:57 The comment says the real-font test "measures the pill's clearance", but that test is skipped while the clash is open, so a reader takes the clearance as held → say the test is skipped while the clash is open.
- **could** packages/party_host/test/city/hud4c_render_test.dart:48 `_secondsLeft` has no unit suffix (guidelines §4 wants `S`) → rename to `_secondsLeftS`; same for `_totalSeconds` at city_hud_real_font_test.dart:38.
- **could** packages/party_host/test/city/hud4c_render_test.dart:171 `slot.contains(bottomRight)` is false on the slot's right and bottom edges, so a room that sits flush with the slot's corner is reported as leaving → test `left >= slot.left` and `right <= slot.right` (and the same for top and bottom).
- **could** packages/party_host/test/city/hud4c_render_test.dart:156 The phone-frame formula (`cityTileDesignUnits * stage.unit * pixelRatio < cityPhoneTileMaxPx`) is copied into three test files; city_hud_real_font_test.dart:104 is one copy → move it to one helper next to `cityNamePillRects`.
- **could** packages/party_host/test/city/city_hud_real_font_test.dart:47 The doc refers to "hud4c f3-report.md", a job report that is not part of the code → state the clash itself in the doc.
- **could** packages/party_host/test/city/hud4c_render_test.dart:175 Map lookups with `!` (`rooms['title']!` and so on) rely on the map literal above (lines 158-163) → keep the rects in locals, no `!`; the same pattern at city_hud_real_font_test.dart:184.
- **could** docs/briefs/m17/hud4c/run-findings.md:3 The entry says f3's report has no Summary block in its first 40 lines; the f3 brief does not ask for one, so the entry is not a rule → drop it or make it a rule with Claude.

## Decisions to confirm
- The three clearance tests stay skipped until the HUD moves (the Plaza pill or the timeUp caption); f3 stopped at do 2 as its brief asks. Claude to pick the fix.
- The rig's default folder `E:/AI/m17-scoping/hud4c-renders` is outside the repo and a literal (r brief mandates it); confirm it, or make the env variable required.
- Only the TV look is rendered (r brief: "forEachLook is not needed"); review-rules A6 asks for every look. Confirm the choice.
- The rig renders the banner only with the open pick (never with reveal, never at 4 seats); A3 asks for the pairs that can happen together. Confirm.
- The rig's rooms leave out the timeUp caption (r-report.md:15); the real-font test includes it. Confirm the four rects are enough.
- The city_marks.dart:57 comment (f3 brief's wording) is accurate about what the test measures but not about the test's state. Confirm the wording.

## Could not check
- The 15 PNGs and hud4c-overlap.txt in `E:/AI/m17-scoping/hud4c-renders`: r-report.md:14 says the path was not readable; I did not run the rig.
- The clash values (pill 131.1 px wide, 9.7 px overlap, required left 254.47 px): the arithmetic fits the rects in f3-report.md:11-13, but I did not re-measure them (read-only job, no test run).
- f3's claim of no clash at the TV and tablet frames: not verified.
- Whether `skip:` accepts a String in this SDK version: the SDK source was not read.
- The mine.sh output for both jobs: only run.log lines 137-138 and 143-145 were read.
- The brief says "in this order and nothing else", while the task asks for three closing sections; I added them at the end.

## Commit message
hud4c wave 4 review: needs Claude (real-font clashes skipped)

Review of hud4c r (render rig) and f3 (real-font clearance test) against
the guidelines, review rules and their briefs. The clearance tests are
skipped while the Plaza pill and two gate markers clash with HUD rects;
neither report answers part A of the review rules. Fixes listed in the
report; no code changed in this review.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row
hud4c wave 4 review: done (2 must, 9 should, 6 could); open: HUD clash fix (Plaza pill vs legend, gate markers vs timeUp caption) and part A answers in r and f3 reports.

## Delete
- none
