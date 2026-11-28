# cityhost1 p2 report: map image at frame scale x device ratio

STATUS: stopped. The code and the new tests are done, but 5 tests in files outside `allow:` fail on it.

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
cityhost1 p2: map image built at scale x DPR with a 4096 px cap, with new tests. Open: city_frame_test, city_map_view_scale_test and city_art_support need updating (drawImageRect, ratio-aware untilBuilt).

## Delete
- none
