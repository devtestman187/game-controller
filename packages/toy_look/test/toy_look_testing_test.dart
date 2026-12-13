import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look_testing.dart';

void main() {
  test('records each draw call in order, with its name and its paint color', () {
    final canvas = ToyRecordingCanvas();
    canvas.drawRect(const Rect.fromLTWH(0, 0, 10, 20), Paint()..color = const Color(0xFFFF0000));
    canvas.drawCircle(const Offset(5, 5), 3, Paint()..color = const Color(0xFF0000FF));

    expect(canvas.calls.map((call) => call.name), ['drawRect', 'drawCircle']);
    expect(canvas.calls[0].paint!.argb, 0xFFFF0000);
    expect(canvas.calls[1].paint!.argb, 0xFF0000FF);
    expect(canvas.calls[1].args, [const Offset(5, 5), 3.0]);
  });

  test('records the paint style, stroke width and blend mode', () {
    final canvas = ToyRecordingCanvas();
    canvas.drawLine(
      const Offset(0, 0),
      const Offset(8, 0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..blendMode = BlendMode.multiply,
    );

    final paint = canvas.calls.single.paint!;
    expect(paint.style, PaintingStyle.stroke);
    expect(paint.strokeWidth, 2.0);
    expect(paint.blend, BlendMode.multiply);
    expect(paint.shaderType, isNull);
    expect(paint.maskFilterType, isNull);
  });

  test('does not record state changes, only draws', () {
    final canvas = ToyRecordingCanvas();
    canvas.save();
    canvas.translate(4, 4);
    canvas.drawPaint(Paint()..color = const Color(0xFF00FF00));
    canvas.restore();

    expect(canvas.calls.map((call) => call.name), ['drawPaint']);
    expect(canvas.calls.single.paint!.argb, 0xFF00FF00);
  });
}
