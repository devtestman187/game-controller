# map3 m1 report

## Files changed
- art/city_paint_spec.dart (new): `CityPaintSpec` (minTokenDiameter 0, phone false, pixelRatio 1.0, `==`, `hashCode`).
- art/city_overlay_painter.dart: constructor takes `paint = const CityPaintSpec()`; stored in field `spec`; shouldRepaint compares `spec`.
- art/city_map_view.dart: computes `phone = 120 * CityStage.fit(size).unit * pixelRatio < 60` (named consts `cityTileDesignUnits`, `cityPhoneTileMaxPx`), passes the spec; doc comment rewrapped.
- art/city_painter.dart: removed unused `cityTileDepthShare`, `cityTileRadiusShare`; library doc and `board` field doc fixed.
- art/city_scene.dart: doc rewrapped.
- test/city/art/city_overlay_painter_test.dart: uses `CityPaintSpec`; the 8-player test is renamed to say it probes the Cog Hill and Lantern Ridge lanes only; shouldRepaint test covers all three spec fields and equal specs.
- test/city/art/city_map_view_scale_test.dart: new widget test, 1200x540 at scale 0.667 shows 1 name (phone true), 960x540 at scale 2.0 shows 1 + 4 names (phone false), both looks.
- Other listed tests needed no change (they never set the old fields).

## Computed values
- Expected names: 1 (Plaza) on the phone, 1 + 4 districts on the TV; scene without Bolts so no strip text. Test passes; tools/mine.sh: 144 tests OK.

## Questions
1. The constructor parameter is `paint` as briefed, but the field is `spec`: a field `paint` would clash with `CustomPainter.paint()`.
2. The harness sets devicePixelRatio 1, so the "ratio" in the test is the HostFrameInfo scale (0.667, 2.0); the view multiplies it by the view's ratio.
3. The new test sits in the existing scale test file, since only listed files may change.
4. `board` in CityPainter is not used for drawing (districts come from the fixed block table); only for repaint. Documented as such.

## Commit message
map3 m1: CityPaintSpec and phone-host flag from the map view

CityMapView now decides phone host from the physical tile width (120 *
unit * pixelRatio < 60) and tells the overlay through a new CityPaintSpec
value object, which replaces three painter fields. Removed unused
consts from city_painter.dart and fixed its docs; tests updated, plus a
widget test for the phone and TV frames.

## Status row
m1 done: map view sets the overlay's phone flag from tile width via CityPaintSpec; painter docs and unused consts cleaned; nothing open.

## Delete
- none
