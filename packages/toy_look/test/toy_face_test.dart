import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';

/// The frame these tests draw in: a face of radius 40 at (100, 100), in a
/// 200 by 200 image.
const _size = 200;
const _radius = 40.0;
const _ink = 3.0;
final _colours = ToyLook.build(palette: ToyPalette.sunny, tv: false).colors;
final _paperArgb = _colours.paper.toARGB32();

/// The image's raw RGBA bytes after [draw] paints on a canvas of [_size].
Future<Uint8List> render(WidgetTester tester, void Function(ui.Canvas canvas) draw) async {
  final bytes = await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder, ui.Rect.fromLTWH(0, 0, _size.toDouble(), _size.toDouble()));
    canvas.drawRect(ui.Rect.fromLTWH(0, 0, _size.toDouble(), _size.toDouble()), ui.Paint()..color = _colours.paper);
    draw(canvas);
    final image = await recorder.endRecording().toImage(_size, _size);
    return image.toByteData();
  });
  return bytes!.buffer.asUint8List();
}

void main() {
  testWidgets('a face drawn at a centre is the same picture as the face drawn at the origin and moved there', (
    tester,
  ) async {
    const centre = Offset(100, 100);
    for (final face in ToyFace.values) {
      final moved = await render(tester, (canvas) => paintToyFace(canvas, face, centre, _radius, _ink, _colours));
      final origin = await render(tester, (canvas) {
        canvas.save();
        canvas.translate(centre.dx, centre.dy);
        paintToyFace(canvas, face, Offset.zero, _radius, _ink, _colours);
        canvas.restore();
      });
      expect(moved, origin, reason: '${face.name}: the centre moves the whole face');
    }
  });

  testWidgets('a face keeps its ink inside a circle a little wider than its radius', (tester) async {
    const centre = Offset(100, 100);
    for (final face in ToyFace.values) {
      final bytes = await render(
        tester,
        (canvas) => paintToyFace(canvas, face, centre, _radius, _ink, _colours, look: const Offset(1, 0)),
      );
      // Every pixel that is not the paper lies within the face's radius plus its ink.
      for (var y = 0; y < _size; y++) {
        for (var x = 0; x < _size; x++) {
          final i = (y * _size + x) * 4;
          final paper =
              bytes[i] == (_paperArgb >> 16) & 0xFF &&
              bytes[i + 1] == (_paperArgb >> 8) & 0xFF &&
              bytes[i + 2] == _paperArgb & 0xFF;
          if (paper) continue;
          final far = (Offset(x + 0.5, y + 0.5) - centre).distance > _radius * 1.5;
          expect(far, isFalse, reason: '${face.name}: ink at ($x, $y) is outside the face');
        }
      }
    }
  });
}
