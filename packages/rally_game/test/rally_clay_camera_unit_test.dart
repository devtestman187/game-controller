import 'dart:ui' show Canvas, PictureRecorder, Rect, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

// G4b: the clay ground tiles key on the board unit with `==` (rally_clay_ground.dart `_sync`), and the unit is the free
// area's height share (rally_camera.dart `rallyCameraStage`). On the phone host the status pill's rect joins the HUD rects
// while it shows, and its width follows the status text. Here the camera's real functions run on literal rects (as the
// app passes them) and the ground cache's own rebuild counter says how often the tiles would be rebuilt.

const _pillTop = 4.0; // cornerTopPx
const _pillHeight = 42.0; // pillHeightPx
const _pillBadgeOnly = 42.0; // pillBadgeOnlyPx

Rect _pill(Size box, double width) => Rect.fromLTWH((box.width - width) / 2, _pillTop, width, _pillHeight);

/// Feeds the ground the frames of a round: each entry is the pill's width then (null: no pill), the car moves every frame.
int _rebuilds(Size box, List<Rect> pads, List<Rect> hud, List<double?> pillWidths) {
  final kit = RallyClayKit();
  addTearDown(kit.dispose);
  final track = RallyTrack.loopA;
  for (var i = 0; i < pillWidths.length; i++) {
    final w = pillWidths[i];
    final free = rallyFreeArea(box, pads, [...hud, if (w != null) _pill(box, w)]);
    final focus = rallyCameraTarget(5 + i * 0.1, 6, 0.3 * i);
    final stage = rallyCameraStage(box, free, focus);
    kit.ground.paint(Canvas(PictureRecorder()), stage, track, daylight: true);
  }
  return kit.groundRebuilds;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('portrait phone host (390x844, pads along the bottom)', () {
    const box = Size(390, 844);
    final pads = [
      Rect.fromLTWH(0, box.height * 0.57, box.width / 2, box.height * 0.43),
      Rect.fromLTWH(box.width / 2, box.height * 0.57, box.width / 2, box.height * 0.43),
    ];
    // The floating corner group over the top right (bottom edge 54) is the usual readout; a pill's bottom edge is 46.
    const corner = Rect.fromLTRB(284, 4, 386, 54);

    test('a pill whose width changes five times (same height) adds no ground rebuild after the first build', () {
      for (final hud in [
        const <Rect>[],
        const [corner],
      ]) {
        final n = _rebuilds(box, pads, hud, [120, 200, 150, 260, 180, 240]);
        expect(n, 1, reason: 'hud rects ${hud.length}: ground rebuilds');
      }
    });

    test('the pill appearing and going away once each is at most 2 rebuilds after the first build', () {
      // No other readout: the pill lowers the top, so it costs 2 (it appears, it goes). Under the corner group (which
      // reaches lower than the pill) it costs none.
      for (final (hud, expected) in [
        (const <Rect>[], 2),
        (const [corner], 0),
      ]) {
        final n = _rebuilds(box, pads, hud, [null, null, 200, 200, null, null]);
        expect(n - 1, expected, reason: 'hud rects ${hud.length}: rebuilds after the first');
      }
    });
  });

  group('landscape phone host (844x390, halves pads at both edges)', () {
    const box = Size(844, 390);
    const pads = [Rect.fromLTRB(24, 56, 181.5, 374), Rect.fromLTRB(662.5, 56, 820, 374)];
    const corner = Rect.fromLTRB(730, 4, 836, 54);

    test('a pill whose width changes five times adds no rebuild: it stays over the column, so the top holds', () {
      final n = _rebuilds(box, pads, const [corner], [_pillBadgeOnly, 200, 150, 260, 180, 240]);
      expect(n, 1, reason: 'landscape ground rebuilds');
    });

    test('the pill appearing and going away once each, widths changing meanwhile, is 2 rebuilds after the first', () {
      final n = _rebuilds(box, pads, const [corner], [null, 150, 260, 180, null, null]);
      expect(n - 1, 2, reason: 'landscape rebuilds after the first');
    });
  });
}
