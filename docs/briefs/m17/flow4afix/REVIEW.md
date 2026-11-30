# flow4afix run review (read-only)

## Summary

Verdict: one fix batch (plus three decisions for the owner, see Open questions).
Counts: must 1 · should 9 · could 7 (17 in all).
Hand-fixes: run.log has no `HAND-FIX` line. Tests-first proofs exist for g1 and g2 (run.log 20:01:05, file-level) and f1/g4 are exempt in their briefs; g1-g4, f1 and both wave reviews have their reports.
Carried over: the 10 wave1 findings are all in REVIEW-VERDICTS.md and f1 fixed them; they are not repeated here. Wave2 findings were checked against the final code; all still hold except where noted.

The five that matter most:
1. The chosen-character dot test lost its badge assertion, which f1 did not disclose (gate_banner_dot_test.dart:97-104).
2. The render test leaves the stop future unawaited, the hang f1 fixed elsewhere (city_stop_banner_render_test.dart:114).
3. The render frames are laid out at ratio 1, so the TV frame runs at 1920 logical px, not 960 at 2.0 (render:35-39).
4. The overlap lines are not in g4-report and the test asserts none of them; the owner has to read overlap.txt.
5. The banner's badge color rule is copied from toy_badge.dart:61, not shared (city_stop_panel.dart:107-114).

Questions only the owner can answer: restore the chosen-test line (Y/N); the render frames at ratio 1 or with a scale; whether a TV-only render is enough (A6); whether the dot as big as the headline text looks right on the TV and the phone; whether `_fontSizePx` may throw in build.

## Findings

- **must** packages/party_host/test/gate_banner_dot_test.dart:97-104 The chosen-character test no longer asserts `ToyCharacter.of(_chosen, _pickerNumber).colourIn(colors)`; f1 was asked to drop that expression only from the no-character test, and f1-report.md does not say it removed it from this test → restore that `expect` in the chosen test, beside the palette check (from: f1; wave2). — fixed b29208fe
- **should** packages/party_host/test/city/city_stop_banner_render_test.dart:114 `unawaited(...run(...))` leaves the stop pending at teardown, the pattern f1-report.md:10 says hung for 4 minutes → keep the future, end the night, pump and await it, as gate_banner_dot_test.dart:83-88 does (from: g4; wave2).
- **should** packages/party_host/test/city/city_stop_banner_render_test.dart:35-39 The frames are device sizes (1920x1080, 1280x800, 800x360) laid out at ratio 1, so the TV layout runs at 1920 logical px where the brief asked for 960 at ratio 2.0 (960 × 2.0 = 1920; the same for the other two) → give the mount the frame's scale, or get the owner to accept the ratio-1 layout and say so in g4-report.md (from: g4; wave2).
- **should** docs/briefs/m17/flow4afix/g4-report.md:9-11 (the "Overlap lines" section) The three `<frame> banner=… timer=… overlap=…` lines the brief asked to be pasted are not in the report, and the test asserts none of them (render:141 records them, render:157 checks only the count) → paste the three lines once the owner has read overlap.txt, and say the test asserts only existence and decodability (from: g4).
- **should** packages/party_host/lib/src/ui/city_stop_panel.dart:107-114 `_pickerColor` repeats `character?.colourIn(colors) ?? colors.player(…)` from packages/toy_look/lib/src/toy_badge.dart:61, so a change to the badge does not reach the banner → one helper that both call, in toy_look (needs Claude's design; toy_look is outside party_host) (from: across jobs).
- **should** packages/party_host/test/gate_banner_dot_test.dart:29-31 and 35-41 The comment says the phone host is 1200x540 at 0.667 and the size test is named for a phone host, but `_mount` passes only `size`, so no 0.667 scale is applied and the second size repeats the TV scale → correct the comment and the test name, or pass the frame scale into the mount (from: wave2; f1 report item 13).
- **should** packages/party_host/test/city/city_stop_banner_render_test.dart:44 `_neverFires(Duration after, void Function() fire)` uses neither parameter → write it as `(_, _)` (from: wave2).
- **should** docs/briefs/m17/flow4afix/f1-report.md and g4-report.md (no self-check section) Neither has the review-rules part A self-check (six lines with the test that shows each); g2 and g1 have one → add the six answers to each report, the g4 answer to say the frames run at ratio 1 (from: f1; g4; wave2). g2's report has a self-check; g1's has none in its Summary, so check it too.
- **should** packages/party_host/test/gate_banner_dot_test.dart:120-130 Fixed, unverified: the roster-missing test was read against the old `Color(0)` expression, not run (f1-report.md:7) → run it once against city_stop_panel.dart at ca8b6af09a09 and record the result in f1-report.md, or mark it "Fixed, unverified: needs a run on the old code" (from: f1).
- **should** packages/party_host/lib/src/ui/gate_banner.dart:36 and gate_banner_dot_test.dart:132-145 Fixed, unverified: needs device check. The dot is now as wide as the headline text, not the dp-floor rule the brief named, and nobody has seen it on a TV or a phone → look at both looks on the TV and the phone host before the flow4a banner is called done (from: f1; g1 decision).
- **could** packages/party_host/test/gate_banner_dot_test.dart:93, 140 and 153 `(box.decoration as BoxDecoration).color!`, `headline.style!.fontSize!` and `border! as Border` are `!` and `as` without a line that proves the value → read each with an `expect(..., isNotNull)` first, then use it (from: wave2; guidelines §2 type escapes).
- **could** packages/party_host/test/gate_banner_dot_test.dart:35-41 `_mount` returns `Future<Future<void> Function()>`, which is hard to read → return a small named finish type (from: wave2).
- **could** packages/party_host/test/city/city_stop_banner_render_test.dart:70-116 `_mountPick` is 47 lines, over the guidelines' 40 → move the roster and stop setup into a named helper (from: wave2).
- **could** packages/party_host/test/city/city_stop_banner_render_test.dart:63-65 `_renderDir` swallows `FileSystemException` with no LogSink line → log it through LogSink, or keep the comment as the documented convenience and say so in the report (from: wave2).
- **could** across jobs: packages/party_host/test/gate_banner_dot_test.dart:27 (`_idle`), city_stop_banner_render_test.dart:44-55 (`_neverFires`, `_NoTimer`), and the gate-pick rig in both files (`_mount` at :35-89, `_mountPick` at :70-116, plus city_stop_gate_pick_test.dart) → move the rig and one never-firing timer into test/support/ (from: across jobs).
- **could** packages/party_host/lib/src/ui/gate_banner.dart:13 The doc comment says "(M17 flow4a e4)"; a job id goes stale, and a comment should say why the banner exists → drop the job id (from: across jobs).
- **could** city_stop_banner_render_test.dart:24 `_defaultRenderDir = 'E:/AI/m17-scoping/flow4afix-renders'` is a literal path (guidelines §2 hard-coded paths), and an unset variable writes outside the worktree; the brief accepted it → owner decides: env-only, skipping the PNGs when it is unset (from: wave2; Open question 6).

## Open questions

1. Dot size = the headline's floored font size, not "the same dp-floor rule" the brief named (gate_banner.dart:36) → suggest keep it if the device check looks right; otherwise size from the look.
2. A picker missing from the roster paints `colors.player(0)`, the sixth player's color (city_stop_panel.dart:113) → suggest keep: a palette color, never `Color(0)`.
3. e4's out-of-allow `local_shop_panel.dart` change (from flow4a, not in this run's range) → suggest accept as recorded.
4. `roundFor` throws rather than returns a fake round (city_stop_no_stop_test.dart:41) → suggest keep: the stop returns first, and the throw fails the test loudly.
5. `_fontSizePx` throws StateError in build when the style has no size (gate_banner.dart:9-11) → suggest keep: it is unreachable, and a crash names the bug.
6. The render default folder is `E:/AI/m17-scoping/…` (render:24) → suggest env-only, so an unset variable writes nothing.
7. The render frames run at ratio 1 (render:35-39) → suggest add the scale, so the TV frame is 960 logical px as briefed.
8. The render test covers the TV look only (review-rules A6) → suggest add the menu look, or accept the gap in the report.
9. Should the first and third no-stop tests also pass a rounds stub (g2-report.md Questions 1)? → suggest leave null, as the brief says.
10. Beat host setups and the pause/away/link pairs are untested (g3-report.md Questions 1) → suggest a later job for the flow4a e3 tests, outside this run.
11. Restore the chosen-character badge assertion (finding 1) → suggest yes.

## Numbers against targets

- Dot width equals the headline's font size: asserted in the widget tree at 1280x800 and 1200x540 in both looks (gate_banner_dot_test.dart:132-145); no value was computed by hand, so no number to check against a target.
- Render sizes: 1920x1080, 1280x800, 800x360 device px at ratio 1 (render:35-39); the briefed frames times their ratios give the same device px (960×2.0, 960×1.333 ≈ 1280, 1200×0.667 ≈ 800), but the layout runs at ratio 1, so the logical sizes differ (finding 3).
- Overlap lines: NOT PASTED; the TV, tablet and phone rects and `overlap=` values are unknown to this review. The brief set no numeric target, but the job's purpose was to measure them.
- Test counts reported: g1 5, g2 3, g3 18 (party_host, from mine.sh), f1 10, g4 1. The brief sets no target; none reproduced here.

## Could not check

- overlap.txt and the three PNGs are in E:/AI/m17-scoping/flow4afix-renders, outside the worktree; not read.
- Not run: tools/mine.sh, dart analyze, the tests. The roster-missing "fails on old code" claim and the per-test claims in g1 rest on reading.
- Checked: `dart format --output=none --set-exit-if-changed` on the six changed Dart files: 0 changed. No line over 120 columns in the six changed Dart files (grep).
- Visual: the dot size, the `x2` chip, and the banner over the timer on the TV and the phone; no screenshot was readable here.
- The night_text.dart blank line that g3 did not write: the diff shows it harmless; the cause is unknown (wave1 review).
- Whether a phone-pinned controller_app test reaches gate_banner.dart, city_stop_panel.dart or the test files: not checked; none is named in the reports, so no finding here is `phone`.
- flow4a REPORT.md and e4-report.md describe the gate banner without the dot size; checked by grep, not read whole.

## Commit message

review: flow4afix run review findings

Read-only review of the whole flow4afix run (ca8b6af..4bd16d28) against the
guidelines and review rules, with the wave1 and wave2 findings checked against
the final code. One must (the chosen-character test lost its badge assertion),
nine shoulds and seven coulds. Writes the report only; no code changed.

## Status row

flow4afix run review done: 17 findings (1 must, 9 should, 7 could) written; open: owner answers to 11 questions, the overlap lines to read from the render folder, and device checks of the dot size.

## Delete

- none
