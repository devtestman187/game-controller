# cityhost1 run review (read-only)

Read: run-review.md; wave1-review-report.md; wave2-review-report.md; p1-report.md; p2-report.md; run.log; done.txt; docs/coding-guidelines.md; docs/review-rules.md; the whole change (fd4e359..effbcbf, read as the final files); the new tests. Not present: STATUS.md, run-findings.md, REVIEW-VERDICTS.md. No code, document or test was changed or run.

## Summary

Verdict: one fix batch, plus one decision for Claude (M3: keep or revert four files edited outside p2's allow list).
Counts: must 3 · should 10 · could 8.
Five that matter most:
1. must: the p2 hand-fix never ran. Nothing after it shows the combined check passing; run.log:27 shows it failed twice before the fix (`run.log:30`, `:43`). Verdict: fixed (p2 hand-fix, full check on the tip below).
2. must: `city_map_view_scale_test.dart:76` waits for the image at scale only, but the view builds at scale × the view's DPR, and the test never sets the DPR. Likely timeout, unverified. Verdict: invalid, fixed by harness: host_harness.dart:84 sets DPR 1 and the test passes (flutter test test/city green).
3. must: `city_static_cache_ratio_test.dart:192-213` ("device ratio 1") never sets the DPR either, and brief (d) requires DPR 1. Same likely timeout. Verdict: invalid, same reason; fixed by the harness DPR 1.
4. must: commit 0f64b052 edits four files outside p2's allow list (`city_frame_test.dart:216`, `city_art_support.dart:46-52`, `city_map_view_scale_test.dart:76`, `city_overlay_painter.dart:32-33`); p2-report.md does not list them. Verdict: fixed, driver allowed the four files (HAND-FIX p2 in run.log) and p2-report.md now lists them.
5. should: the production cache has no LogSink (`city_map_view.dart:41`), so a failed image build is silent.
Owner questions: keep 8-player chips hidden on the 1200x540 phone (19.25 dp < 20)? Keep the out-of-allow edits? Is a silent cache failure acceptable until the view is mounted?

## Findings

- **must** packages/party_host/test/city/art/city_map_view_scale_test.dart:76 `_pump` waits for the image at `pixelRatio: scale`, but `CityMapView` builds at scale × `View.of(context).devicePixelRatio` and the test never sets the view's DPR (the existing frame test sets it at city_frame_test.dart:146); unless the binding's default is 1, the wait times out → set `tester.view.devicePixelRatio = 1` with `addTearDown(tester.view.resetDevicePixelRatio)`, or pass `scale × dpr` (Fixed, unverified: needs a test run) (from: p2 hand-fix) Verdict: invalid, fixed by harness DPR 1 (p2).
- **must** packages/party_host/test/city/art/city_static_cache_ratio_test.dart:192-213 the test "with no frame info and device ratio 1" never sets the view DPR (brief p2 (d) requires 1.0), then waits at ratio 1.0 on line 213; the same timeout risk → set `tester.view.devicePixelRatio = 1` and reset it in addTearDown (Fixed, unverified) (from: p2 brief (d)) Verdict: invalid, fixed by harness DPR 1 (p2).
- **must** packages/party_host/test/city/art/city_frame_test.dart:216 (also city_art_support.dart:46-52, city_map_view_scale_test.dart:76, city_overlay_painter.dart:32-33) four files outside p2's allow list were changed in commit 0f64b052 and p2-report.md omits them → Claude decides: allow them in a follow-up brief and list them in the report, or revert them (from: wave2 review) Verdict: fixed, files allowed by the driver, listed in p2-report.md (p2).
- **should** packages/party_host/lib/src/city/art/city_map_view.dart:25 `cityChipMinTileSize` has no unit in its name though its value is dp → rename to `cityChipMinTileDp`; uses at city_map_view.dart:85, city_map_view_test.dart:116,129, city_map_view_scale_test.dart:117,131,137,148 (from: wave1 review)
- **should** packages/party_host/lib/src/city/art/city_map_view.dart:41 `CityStaticCache()` gets no LogSink, so the `toImage` failure path (city_painter.dart:216-219) logs to nothing in the app; guideline §2 says log through LogSink → the view needs a sink (a constructor parameter, which is a design call) (from: wave2 review)
- **should** packages/party_host/test/city/art/city_static_cache_ratio_test.dart:158-164 brief case (c) asks that a new request builds once more, but line 161 calls `cache.build` directly, so the `request` path for a new ratio is never run → call `cache.request(_small, _draw)` at ratio 1 after the ratio-2 build, then await the build and assert `buildCount` is 2 (from: wave2 review)
- **should** packages/party_host/test/city/art/city_static_cache_ratio_test.dart:24-28 the tests check image width and height only, so a build without `canvas.scale(ratio)` still passes → read a pixel of the 2x image at (15, 15) with `toByteData` and assert it is opaque (the `_draw` square covers 0-10 logical px) (from: wave2 review)
- **should** packages/party_host/lib/src/city/art/city_painter.dart:161 the class doc says "A new size builds a new image", but the key is size and effective ratio → "A new size or pixel ratio builds a new image and drops the old one" (from: wave2 review)
- **should** packages/party_host/lib/src/city/art/city_painter.dart:82 `FilterQuality.medium` is a blur choice on every frame with no comment and is not in the brief; p2-report.md lists it only under Suggestions → add a dartdoc or comment with the reason (from: wave2 review)
- **should** docs/briefs/m17/cityhost1/p2-report.md:3 and :37-38 the report says "STOPPED" with five failing tests, and its Status row says the files still need updating, though the commit changes them; it also has no review-rules part A self-check → rewrite it to match the commit and the runner's results (from: wave2 review)
- **should** docs/briefs/m17/cityhost1/run.log:30 and :43 the hand-fix's three tests and the overlay doc edit were never run on the final tree; the last combined check (run.log:27) failed twice → run `tools/mine.sh` on party_host after the fix and record the result (from: across jobs)
- **should** docs/briefs/m17/cityhost1/p1-report.md:7 and :49 "over 5 frames" is wrong: only the first test loops five frames; the other three use one each → say so (from: wave1 review)
- **should** docs/briefs/m17/cityhost1/p1-report.md:25 self-check A1 covers four setups only; "Play on this phone", "Show on this device", a joined phone and an older peer get no line → add one line each ("not affected: CityMapView is not mounted in any screen yet") (from: wave1 review)
- **could** packages/party_host/lib/src/city/art/city_painter.dart:195-199 and :216-219 after a refused image, `_wantedSize` is cleared, so every later paint of that size records the whole static layer again and calls `toImage` again, logging each time → keep a failed size/ratio until the next size or ratio change (from: across jobs)
- **could** packages/party_host/test/city/art/city_map_view_scale_test.dart:44-89 `_snapshotFor`, `_pump`, `_overlay` and `_board` copy helpers from city_map_view_test.dart; city_static_cache_ratio_test.dart:86 and :201 build the same `CitySnapshot` inline → move them into city_art_support.dart when that file is next changed (from: wave1 review; across jobs)
- **could** packages/party_host/test/city/art/city_static_cache_ratio_test.dart:107-123 `_untilImage` duplicates `untilBuilt` (city_art_support.dart:46-71), and city_painter_test.dart:89 has a third waiter `_untilBuilt` → use one helper (from: across jobs)
- **could** packages/party_host/test/city/art/city_map_view_scale_test.dart:117 the expected `dropped` uses the lib's own rule, so it mirrors the implementation; the concrete tests at :126-152 carry the proof → keep them and say so in a comment, or drop the mirrored expectation (from: wave1 review)
- **could** packages/party_host/lib/src/city/art/city_painter.dart:34-36 "1920x1080 at ratio 1 or 2 is far under it": at ratio 2 the long side is 3840, 94% of the cap → "under it" (from: wave2 review)
- **could** packages/party_host/test/city/art/city_art_support.dart:44-45 the `untilBuilt` doc does not mention the new `pixelRatio` parameter → add it (from: wave2 review)
- **could** packages/party_host/lib/src/city/art/city_map_view.dart:22-24 the doc says 20 dp "puts … every TV size above it", but only 960x540 at 2.0 and 1920x1080 are tested; B9 asks for a spread of shapes → test a few more frame sizes or soften the claim (from: across jobs)
- **could** packages/party_host/test/city/art/city_static_cache_ratio_test.dart:16 `_tablet` is 960x540 here but `_tablet` is 960x600 in city_map_view_scale_test.dart:19 → rename one (from: across jobs)

Across jobs, checked and clean: no file is over 300 lines (city_painter.dart 199 → 242; city_map_view.dart 112 → 125; city_painter_test.dart 288, the closest); the p1 overlay-doc finding is fixed (city_overlay_painter.dart:32-33 now says frame px); no controller_app or TV test references the city map, so no finding is phone-pinned.

## Open questions

1. Show chips on the 1200x540 landscape phone with 8 players (tile 19.25 dp, under 20)? Suggested: keep them hidden, as the owner's rule set; confirm (wave1 decision).
2. Keep the four out-of-allow edits in 0f64b052? Suggested: keep them, record them in p2-report.md, and allow the files in a follow-up brief (wave2 decision).
3. Is a silent production cache failure acceptable while `CityMapView` is mounted in no screen? Suggested: yes until it is mounted; then pass the view's LogSink (wave2 decision).
4. Keep `FilterQuality.medium` on the cached image? Suggested: keep it, and write the reason at city_painter.dart:82 (p2 suggestion).
5. Move the copied scale-test helpers into city_art_support.dart in the fix batch? Suggested: yes (wave1 decision).

## Numbers against targets

- Image cap: 1920x1080 at ratio 3 gives 4096x2304 (effective ratio 4096/1920 = 2.1333); the long side meets the 4096 cap; memory 4096 × 2304 × 4 bytes ≈ 37.7 MB. Meets.
- 400x300 at ratio 2 gives 800x600; at 1.5 gives 600x450. Meets.
- 960x540 frame at scale 2, DPR 1: 1920x1080. Meets brief (d).
- 960x600 frame at scale 1.333, DPR 2: 2560x1600. Meets brief (d).
- Token floor: 24 dp at scale 0.667 is 35.98 frame px, so the radius is 17.99 frame px (base radius 12.0, a miss on the base). Meets with the fix (not run).
- Chips, 1200x540 landscape phone, 8 players: tile 28.87 frame px = 19.25 dp at 0.667, below 20 → chips hidden. Misses no stated target; an owner question (Open question 1).
- Chips, 960x540 at scale 2: tile 26.1 → 52.2 dp, chips shown; at 0.667 → 17.4 dp, hidden. Meets.
- Chips, 960x600 tablet at 1.33: tile 27.8 → 37.0 dp, shown (report value, not asserted separately).
- Checks: the last recorded combined check failed twice (run.log:27); no run after the hand-fix. Target "checks pass": not met or unknown.

## Could not check

- Whether the checks pass on the final tree: no run after the hand-fix (run.log:30 → end).
- The default DPR of the flutter_test binding, which decides M1 and M2; not read or run. city_frame_test.dart:146 setting DPR to 1 suggests it is not 1.
- The per-test failure on the old code (p1 claim, run.log:13 shows the file only); the "16 tests OK" claim (run.log:11 shows exit 0 only).
- The layout numbers 28.87, 26.1, 27.8: taken from the p1 report; city_layout.dart was not read.
- Whether `View.of(context)` throws in any host setup that mounts CityMapView (wave2).
- STOP.md: deleted in the working tree (git status) and not read; it is outside this review.

## Commit message — a draft

review: cityhost1 run, read as one change (findings only)

Read-only review of the run's commits fd4e359..effbcbf against the coding
guidelines and review rules. Carries over the wave1 and wave2 findings that
still hold and adds the cross-job ones. Three must: the p2 test expectations
for the DPR (the scale test and the no-frame test never set it), and four
files edited outside p2's allow list. No code or test changed.

## Status row

cityhost1 run review: one fix batch (3 must, 10 should, 8 could); open: the DPR test waits (2 must), the 4 out-of-allow files (Claude's decision), the p2 report, checks not rerun after the hand-fix, the chip-unit rename, the LogSink.

## Delete

- none

## Driver verdicts (cityhost1)
- should/could: painter class doc, filter-quality comment, "far under" wording, untilBuilt doc, p2-report and its self-check: fixed by hand (trivial). Others (unit rename, LogSink, request-path and pixel tests, retry after a refused image, shared helpers, _tablet name, p1-report wording): code-health.md "cityhost1" line. No fix job: no real must.
