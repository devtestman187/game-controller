# Wave 2 review (flow4afix g4 and f1)

## Summary
- Verdict: small fixes
- Counts: must 1 · should 6 · could 5
- 1. An assertion the brief did not ask to remove is gone from the chosen-character dot test, and f1-report.md does not say so.
- 2. The render test leaves the pending stop future unawaited, the pattern f1 found hung for 4 minutes.
- 3. The render test measures device sizes at ratio 1, not the brief's logical frames at their ratios, and the overlap lines are not in g4-report.md.

## Findings
- **must** packages/party_host/test/gate_banner_dot_test.dart:97-102 The chosen-character test lost its `expect(_dotColor(tester), ToyCharacter.of(_chosen, _pickerNumber).colourIn(colors), …)` line; the brief only asked to drop the recomputed expression from the no-character test, and f1-report.md does not list this removal → restore that line in the chosen test and keep the new palette check beside it.
- **should** packages/party_host/test/gate_banner_dot_test.dart:29 The comment says the phone size is 1200x540 at 0.667, and the size test is named for a phone host, but `_mount` passes only `size` (line 35 onward), so no 0.667 scale is applied and the second size only repeats the TV scale → correct the comment and test name, or pass the frame scale into the mount.
- **should** packages/party_host/test/city/city_stop_banner_render_test.dart:114 `unawaited(...run(...))` leaves the stop future pending at teardown, against G9; f1-report.md:10 records the same pattern hanging for 4 minutes → keep the future and do what gate_banner_dot_test.dart:275-280 does: end the night, pump, await it.
- **should** packages/party_host/test/city/city_stop_banner_render_test.dart:35-38 The frames are device sizes at ratio 1 (1920x1080, 1280x800, 800x360), not the brief's logical frames at their ratios (960x540 at 2.0, 960x600 at 1.333, 1200x540 at 0.667), so overlap.txt measures a layout the brief did not ask for → get the owner to accept it, or give the mount a scale; say so in the report (g4-report.md:14-18 only hints at it).
- **should** docs/briefs/m17/flow4afix/g4-report.md:9-11 The brief's item 3 asks for the overlap lines to be pasted; the report says NOT PASTED → paste the three `<frame> banner=… timer=… overlap=…` lines into the report.
- **should** packages/party_host/test/city/city_stop_banner_render_test.dart:44 `_neverFires(Duration after, void Function() fire)` has two unused parameters, which the guidelines reject as leftovers → write it as `(_, _)`.
- **should** docs/briefs/m17/flow4afix/f1-report.md:1 and docs/briefs/m17/flow4afix/g4-report.md:1 Neither report answers the review-rules part A self-check (six lines with the test that shows each) → add the six answers to each report.
- **could** packages/party_host/test/city/city_stop_banner_render_test.dart:70-116 `_mountPick` is 47 lines, above the guidelines' about 40 → move the roster and stop setup into a named helper.
- **could** packages/party_host/test/city/city_stop_banner_render_test.dart:24 The default output folder is a literal `E:/` path, and every run writes outside the worktree → accepted by the brief; the owner may prefer an env-only default.
- **could** packages/party_host/test/gate_banner_dot_test.dart:35-41 `_mount` returns `Future<Future<void> Function()>`, which is hard to read → return a small named finish type.
- **could** packages/party_host/test/gate_banner_dot_test.dart:140 `headline.style!.fontSize!` uses two `!` without a line proving them → read the size with `isNotNull` in an `expect` first, then use it.
- **could** packages/party_host/test/city/city_stop_banner_render_test.dart:100-108 `_renderDir` swallows `FileSystemException` with no LogSink line → log it through LogSink, or leave it as a documented test convenience.

## Decisions to confirm
- packages/party_host/lib/src/ui/gate_banner.dart:9-11: `_fontSizePx` throws `StateError` in `build` instead of falling back. It is unreachable because `localShopStyle` always sets a size (local_shop_card.dart:23-26), so a throw is a choice, not a fallback. Confirm the throw is wanted.
- packages/party_host/test/city/city_stop_banner_render_test.dart: TV host and TV look only, no menu look (review-rules A6). The brief asked for the TV look, so this is allowed, but it is a gap.
- The roster-missing dot test (gate_banner_dot_test.dart:120-130) passes because `_pickerColor` falls back to `colors.player(0)` (city_stop_panel.dart:110-113). That is the current behaviour; the claim that the test fails on the old `Color(0)` path rests on reading and is not run.

## Could not check
- The render output `E:/AI/m17-scoping/flow4afix-renders/overlap.txt` is outside the allowed working directories, so I could not read the overlap values.
- The "fails on the old code" claim for the roster-missing test was not run against the old code. There is no run-findings.md.
- I did not run tools/mine.sh; the "10 tests, format ok" claim in f1-report.md is not reproduced.
- I ran `dart analyze` on the four changed Dart files: no issues found.
- The line-length check over 120 columns was blocked by the shell approval prompt; I did not confirm it. Line 132 of gate_banner_dot_test.dart is near 120 columns.
- The wave-1 findings (wave1-review-report.md) were not read; I checked only the two job briefs and their reports.
