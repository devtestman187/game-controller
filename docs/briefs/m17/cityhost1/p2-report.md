# cityhost1 p2 report: map image at frame scale x device ratio

STATUS: done after a hand-fix (HAND-FIX p2 in run.log): the code and tests pass. The driver edited city_frame_test.dart (drawImageRect), city_art_support.dart (untilBuilt takes pixelRatio), city_map_view_scale_test.dart (waits at its scale) and the doc in city_overlay_painter.dart, all outside allow: (class: brief).

## Files changed
- `city_painter.dart`: `cityMaxImageSidePx` (4096), `CityPainter.pixelRatio`, `CityStaticCache.effectiveRatio`, and `imageFor`/`request`/`build` take `pixelRatio`. The static layer is drawn under `canvas.scale(ratio)`. The cached image is drawn back with `drawImageRect`. `shouldRepaint` includes the ratio.
- `city_map_view.dart`: `pixelRatio = frame scale * View.of(context).devicePixelRatio`, passed to `CityPainter`.
- `city_static_cache_ratio_test.dart` (new): 8 tests for the cache and the widget.
- `city_painter_test.dart`: the one-draw test now expects `drawImageRect` (the brief requires that call).

## Computed values
- 400x300 at ratio 2: 800x600. At 1.5: 600x450.
- 1920x1080 at ratio 3: effective ratio 4096/1920, giving 4096x2304. A slack of 1e-6 px before `ceil` stops float error giving 2305.
- Frame 960x540, scale 2, DPR 1: 1920x1080.
- Frame 960x600, scale 1.333, DPR 2: ratio 2.666, giving 2560x1600.

## Why it stopped (needs your decision)
Five tests outside `allow:` fail on the base behaviour change. I could not edit them.
1. `city_frame_test.dart:216` expects the cached frame to be exactly one `drawImage` call. The brief requires `drawImageRect`, so it now sees `drawImageRect`.
2. `city_map_view_scale_test.dart` (4 tests): its `_pump` calls `untilBuilt` from `city_art_support.dart:47`. That helper waits on `cache.imageFor(size)` at ratio 1. Under a HostFrame at scale != 1 the image is built at the scaled ratio, so the wait times out.

Fix: allow `city_frame_test.dart`, `city_map_view_scale_test.dart` and `city_art_support.dart`. `untilBuilt` would take an optional `pixelRatio`, and the frame test would expect `drawImageRect`.

## Suggestions
- `filterQuality` is `medium` in `drawImageRect` so a non-integer downscale stays smooth.

## Commit message
cityhost1 p2: city map image at frame scale x device ratio, capped

The static map layer is now drawn into an image of frame size x frame
scale x real device pixel ratio, so it stays sharp when a frame px is
more than one device px. The long side is capped at 4096 px, which
bounds memory on a 4K TV or a DPR-3 tablet. The cache key is the size
and the effective ratio. The painter draws the image back with
drawImageRect.

## Status row
cityhost1 p2: map image built at scale x DPR with a 4096 px cap, with new tests; the three pinned test files were updated by the driver.

## Delete
- none

## Self-check (review-rules A)
- A1 TV host: 960x540 at scale 2.0, DPR 1: image 1920x1080 (city_static_cache_ratio_test "TV frame"). Phone host, joined phone, "Play on this phone", "Show on this device", older peer: not affected, CityMapView is not mounted in any screen yet.
- The pixel ratio uses View.of(context).devicePixelRatio; the test harness sets the view DPR to 1 (host_harness.dart:84), so tests without a DPR line run at 1.
- FilterQuality.medium on the draw-back: decision, reason in a comment at city_painter.dart.
