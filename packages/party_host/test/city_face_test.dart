import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: const Key('boundary'),
          child: Padding(padding: const EdgeInsets.all(20), child: child),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a face is exactly the size asked for', (tester) async {
    await _pump(tester, const CityFace(key: Key('f'), seat: 2, name: 'Bo', size: 64));
    expect(tester.getSize(find.byKey(const Key('f'))), const Size(64, 64));
  });

  testWidgets('the player is found by name in the semantics tree', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, const CityFace(seat: 3, name: 'Casey', size: 64));
    expect(find.bySemanticsLabel('Casey'), findsOneWidget);
    handle.dispose();
  });

  for (final seat in [0, 6, 7]) {
    testWidgets('seat $seat paints inside its box, with no shadow outside it', (tester) async {
      await _pump(tester, CityFace(seat: seat, name: 'P', size: 80, absent: seat == 7));
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('boundary')));
      final image = (await tester.runAsync(() => boundary.toImage()))!;
      final data = (await tester.runAsync(image.toByteData))!;
      final width = image.width;
      var inside = 0;
      var outside = 0;
      for (var y = 0; y < image.height; y++) {
        for (var x = 0; x < width; x++) {
          final alpha = data.getUint8((y * width + x) * 4 + 3);
          if (alpha == 0) continue;
          final inBox = x >= 20 && x < 100 && y >= 20 && y < 100;
          if (inBox) {
            inside++;
          } else {
            outside++;
          }
        }
      }
      expect(inside, greaterThan(500), reason: 'the face is drawn');
      expect(outside, 0, reason: 'nothing leaves the box');
    });
  }

  testWidgets('a chosen color changes the face', (tester) async {
    Future<int> middlePixel(Color? color) async {
      await _pump(tester, CityFace(seat: 0, name: 'P', size: 80, color: color));
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('boundary')));
      final image = (await tester.runAsync(() => boundary.toImage()))!;
      final data = (await tester.runAsync(image.toByteData))!;
      // A point on the head's left side, clear of the face's eyes and mouth.
      final offset = (60 * image.width + 38) * 4;
      return (data.getUint8(offset) << 16) | (data.getUint8(offset + 1) << 8) | data.getUint8(offset + 2);
    }

    final own = await middlePixel(null);
    final chosen = await middlePixel(const Color(0xFF00FF00));
    expect(chosen, isNot(own));
  });
}
