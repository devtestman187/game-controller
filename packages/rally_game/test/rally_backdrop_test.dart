import 'dart:ui' show Color, Offset, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';

import 'rally_paint_recorder.dart';

/// The TV backdrop is the City board's deep indigo, from the mockup (wind-up-rally-tv): 0xFF241C5E.
void main() {
  test('the rally backdrop color is the City night indigo', () {
    expect(rallyBackdropColor, const Color(0xFF241C5E));
  });

  test('the board painter fills the whole screen with the backdrop before anything else', () {
    const size = Size(1920, 1080);
    final canvas = RecordingCanvas();
    RallyBoardPainter(
      view: RallyView(track: RallyTrack.loopA, time: 1, cars: const []),
      looks: const {},
    ).paint(canvas, size);
    final first = canvas.draws.first;
    expect(first.kind, RecKind.other);
    expect(first.bounds, Offset.zero & size);
    expect(first.color, 0xFF241C5E);
  });
}
