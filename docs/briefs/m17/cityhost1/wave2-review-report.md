# cityhost1 wave2 review: p2 (commit 0f64b052)

## Summary
Verdict: needs Claude
Counts: must 2 · should 7 · could 2
1. The commit edits four files outside p2's `allow:` (three test helpers and the overlay painter), and p2-report.md does not list them.
2. p2-report.md is stale: it says the job stopped on five failing tests in files the commit has since edited, and it has no review-rules part A self-check.
3. The ratio tests check image sizes only, so a build without `canvas.scale(ratio)` would still pass.

## Findings
- **must** packages/party_host/test/city/art/city_frame_test.dart:216 The commit changes this file, and city_map_view_scale_test.dart:76 and city_art_support.dart:45-52 too; none of them is in p2's `allow:`, and p2-report.md (which says it "could not edit them") does not list them → Claude either allows these files in a new brief and the report lists them, or the commit reverts them.
- **must** packages/party_host/lib/src/city/art/city_overlay_painter.dart:32 A doc-only edit to a file outside `allow:`, not in the report's Files changed → revert it, or Claude allows it and the report lists it.
- **should** docs/briefs/m17/cityhost1/p2-report.md:3 STATUS says "stopped" with five failing tests, and the Status row (line 38) says those files still need updating, but the commit already changes them; no run evidence shows they pass → the report states what the commit now contains and the runner's result for each named test.
- **should** docs/briefs/m17/cityhost1/p2-report.md:9 There is no review-rules part A self-check (six lines, each with its test) → add the six lines, e.g. "A1 host setups: TV scale 2 DPR 1 (city_static_cache_ratio_test 'TV frame'); phone and joined-phone not tested".
- **should** packages/party_host/test/city/art/city_static_cache_ratio_test.dart:161 Brief case (c) asks that a new request builds once more, but this uses `cache.build` directly, so the `request` path for a new ratio is never run → call `cache.request(_small, _draw)` at ratio 1 after the ratio-2 build, wait for the notify, and assert `buildCount` is 2.
- **should** packages/party_host/test/city/art/city_static_cache_ratio_test.dart:28 The tests check only image width and height, so a build without `canvas.scale(ratio)` (content in the top-left quarter) passes → read a pixel of the 2x image at (15, 15) with `toByteData` and assert it is opaque (the `_draw` square covers 0-10 logical px).
- **should** packages/party_host/lib/src/city/art/city_painter.dart:161 The class doc says "A new size builds a new image", but the key is now size and effective ratio → "A new size or pixel ratio builds a new image and drops the old one".
- **should** packages/party_host/lib/src/city/art/city_map_view.dart:41 `CityStaticCache()` is built with no `LogSink`, so the new `toImage` failure path (city_painter.dart:218) logs to nothing; guideline §2 says log through `LogSink` → pass the view's sink. (Pre-existing in p1; the cap makes that failure reachable on the largest screens.)
- **should** docs/briefs/m17/cityhost1/p2-report.md:25 `filterQuality = medium` is a decision in the code (city_painter.dart:82), listed only under Suggestions → move it to a decision with its reason.
- **could** packages/party_host/lib/src/city/art/city_painter.dart:34 "1920x1080 at ratio 1 or 2 is far under it": at ratio 2 the long side is 3840, 94% of the cap → say "under it".
- **could** packages/party_host/test/city/art/city_art_support.dart:44 The `untilBuilt` doc does not mention the new `pixelRatio` parameter → add it.

## Decisions to confirm
- `filterQuality = medium` on the cached image (city_painter.dart:82): a blur choice on every frame; not in the brief, and not listed as a decision.
- The overlay painter doc edit and the three test-helper edits (see findings 1 and 2): made outside `allow:`; keep or revert is Claude's call.
- Production cache has no `LogSink` (city_map_view.dart:41): failures are silent; confirm this is acceptable.
- `_pixelRoundingSlackPx = 1e-6` (city_painter.dart:44): a tolerance that makes a size 2305.0000000001 round to 2305; listed in the report, correct.

## Could not check
- No tests or analyzer run: this is a read-only review, and there is no run-findings.md, so I have no runner evidence for the five tests or for "passes on the old code".
- I judged "fails on the old code" by reading: the new tests use the new `pixelRatio` parameters and would not compile on the old code.
- Whether the frame's MediaQuery DPR is 1.0 was checked by reading host_frame.dart (`_frameDevicePixelRatio = 1.0`), not by running it.
- Whether `View.of(context)` throws in any host setup that reaches CityMapView: not checked.

## Commit message — a draft
review: wave2 p2 city map image cache (cityhost1)

Review of commit 0f64b052 against the p2 brief and the guidelines. Findings
only; no code changed. Out-of-allow edits (three test helpers and an overlay
doc comment), a stale p2 report, a missing self-check, and test gaps (no
request-path case, no pixel content check) are listed in wave2-review-report.md.

Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>

## Status row
cityhost1 wave2 review of p2: needs Claude. Open: 2 must (out-of-allow edits), 7 should (stale report, self-check, two test gaps, doc, LogSink, hidden decision), 2 could.

## Delete
- none
