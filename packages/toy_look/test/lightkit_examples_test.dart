// Lighting kit examples (lighting standard, adoption L1). Five small examples for people adopting the kit. Each one
// uses only the public API (toy_look.dart) and records its draws with ToyRecordingCanvas, so the expected values here
// are literals from the standard, not values read back from the code.
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:toy_look/toy_look.dart';
import 'package:toy_look/toy_look_testing.dart';

/// A look scope and a MediaQuery around [child]. [calm] sets disableAnimations; [effects] sets the Effects switch.
Widget _scoped({required Widget child, bool calm = false, bool effects = true}) => ToyLookScope(
  look: ToyLook.build(palette: ToyPalette.sunny, tv: false, effects: effects),
  child: MediaQuery(
    data: MediaQueryData(disableAnimations: calm),
    child: Directionality(textDirection: TextDirection.ltr, child: child),
  ),
);

/// Each recorded call as a string, so two recordings can be compared with ==.
List<String> _shape(ToyRecordingCanvas canvas) => [
  for (final c in canvas.calls) '${c.name} ${c.args} ${c.paint?.argb}',
];

// Example 1: a lamp. The head's alpha follows the shared flicker sine; the pool is a buildToyGlowField of ToyGlowLamp.
class _LampPainter extends CustomPainter {
  _LampPainter(this.time);

  /// The lamp time, already resolved by toyLightTime (see example 4).
  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    // The flicker is a sine from -1 to 1: the head swings between 50% and 100% of its gold, around 75%.
    final flicker = toyLampFlicker(time, 0);
    final alpha = (255 * (0.75 + 0.25 * flicker)).round();
    canvas.drawCircle(const Offset(10, 10), 4, Paint()..color = ToyLight.lampGold.withAlpha(alpha));
  }

  @override
  bool shouldRepaint(_LampPainter old) => old.time != time;
}

// Example 2: a tree, a bush and a big tree. Each sways by its own shared function; all are 0 at t = 0.
class _GrovePainter extends CustomPainter {
  _GrovePainter(this.time);

  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final tree = toyTreeSway(time, 0);
    final bush = toyBushSway(time, 0);
    canvas.drawRect(Rect.fromLTWH(8 + tree.dx, 0, 4, 10), Paint()..color = const Color(0xFF3E9B4F));
    canvas.drawCircle(Offset(16 + bush.dx, 14), 2, Paint()..color = const Color(0xFF5BB86A));
    // The big tree leans by an angle; a board turns its canvas by this (not drawn here).
    toyBigTreeSwayAngle(time, 0);
  }

  @override
  bool shouldRepaint(_GrovePainter old) => old.time != time;
}

// Example 3: a board. It reads ToyBoardTime and paints a violet shade by day and a gold pool by night.
class _BoardPainter extends CustomPainter {
  _BoardPainter(this.time);

  final ToyTime time;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF7CC46B));
    if (time == ToyTime.day) {
      // By day a light casts a shadow-violet sun shade, never a pool.
      canvas.drawCircle(const Offset(10, 10), 3, Paint()..color = ToyLight.shadowViolet);
    } else {
      // By night the light is a lamp-gold pool.
      canvas.drawCircle(const Offset(10, 10), 6, Paint()..color = ToyLight.lampGold);
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) => old.time != time;
}

class _Board extends StatelessWidget {
  const _Board();

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _BoardPainter(ToyBoardTime.of(context)));
}

// Example 4: calm and Effects off. The lamp's radius comes from toyLightTime, so a pinned time freezes it.
class _CalmLampPainter extends CustomPainter {
  _CalmLampPainter(this.time);

  final double time;

  @override
  void paint(Canvas canvas, Size size) {
    final flicker = toyLampFlicker(time, 0);
    canvas.drawCircle(const Offset(10, 10), 4 + 0.5 * flicker, Paint()..color = ToyLight.lampGold);
  }

  @override
  bool shouldRepaint(_CalmLampPainter old) => old.time != time;
}

/// Resolves time t and t+1 s through toyLightTime under the given setting, and records the lamp at each.
Future<(ToyRecordingCanvas, ToyRecordingCanvas)> _lampAtTwoTimes(
  WidgetTester tester, {
  required bool calm,
  required bool effects,
}) async {
  double? first;
  double? second;
  await tester.pumpWidget(
    _scoped(
      calm: calm,
      effects: effects,
      child: Builder(
        builder: (context) {
          first = toyLightTime(context, 1.0);
          second = toyLightTime(context, 2.0);
          return const SizedBox();
        },
      ),
    ),
  );
  final a = ToyRecordingCanvas();
  final b = ToyRecordingCanvas();
  _CalmLampPainter(first!).paint(a, const Size(20, 20));
  _CalmLampPainter(second!).paint(b, const Size(20, 20));
  return (a, b);
}

// Example 5: a glow field with the caps on. The lamp pool is capped at 25% of full scale (alpha 64 of 255).
ToyGlowLamp get _lamp => const ToyGlowLamp(gx: 2.125, gy: 2.125, hue: ToyLight.lampGold, rankMajor: 0, rankMinor: 0);

void main() {
  test('1 lamp: the head is 75% gold at t = 0, and the pool is one texel-grid field from ToyGlowLamp', () {
    final canvas = ToyRecordingCanvas();
    _LampPainter(0).paint(canvas, const Size(20, 20));
    expect(canvas.calls.single.name, 'drawCircle');
    // Alpha 191 of 255 is 75%: the flicker sine is 0 at t = 0.
    expect((canvas.calls.single.paint!.argb >> 24) & 0xFF, 191);

    final pool = buildToyGlowField(lit: [_lamp], isPale: (tx, ty) => false, gridSize: 4);
    expect(pool.length, 16 * 16 * 4);
    // Texel (8, 8) sits on the lamp foot, so it carries the strongest pool; texel (0, 0) is beyond its radius.
    expect(pool[(8 * 16 + 8) * 4 + 3] > 220, isTrue);
    expect(pool[3], 0);
  });

  test('2 trees and bushes: both sway 0 at t = 0, stay inside their reach, and do not move in step', () {
    expect(toyTreeSway(0, 0), Offset.zero);
    expect(toyBushSway(0, 0), Offset.zero);
    expect(toyBigTreeSwayAngle(0, 0), 0);

    final tree = toyTreeSway(1, 0);
    expect(tree.dy, 0);
    expect(tree.dx.abs(), lessThanOrEqualTo(toyTreeSwayUnits));
    expect(toyBushSway(1, 0).dx.abs(), lessThanOrEqualTo(toyBushSwayUnits));
    expect(toyTreeSway(1, 1), isNot(toyTreeSway(1, 0)));

    final canvas = ToyRecordingCanvas();
    _GrovePainter(1).paint(canvas, const Size(20, 20));
    expect(canvas.calls.map((c) => c.name), ['drawRect', 'drawCircle']);
  });

  testWidgets('3 board: day paints a violet shade, night paints lamp gold, both read from ToyBoardTime', (
    tester,
  ) async {
    for (final time in [ToyTime.day, ToyTime.night]) {
      await tester.pumpWidget(ToyBoardTime(time: time, child: const _Board()));
      final painter = tester.widget<CustomPaint>(find.byType(CustomPaint)).painter! as _BoardPainter;
      expect(painter.time, time);

      final canvas = ToyRecordingCanvas();
      painter.paint(canvas, const Size(20, 20));
      final shade = canvas.calls[1].paint!.argb;
      if (time == ToyTime.day) {
        expect(shade, 0x593B3A8C);
      } else {
        expect(shade, 0xFFFFD23F);
      }
    }
  });

  testWidgets('4 calm and Effects off: the lamp record at t and t + 1 s is the same, pinned at radius 4', (
    tester,
  ) async {
    for (final setup in [(calm: true, effects: true), (calm: false, effects: false)]) {
      final (a, b) = await _lampAtTwoTimes(tester, calm: setup.calm, effects: setup.effects);
      expect(_shape(b), _shape(a));
      expect(a.calls.single.args[1], 4.0);
    }
  });

  testWidgets('4 motion on: the same lamp moves between t and t + 1 s', (tester) async {
    final (a, b) = await _lampAtTwoTimes(tester, calm: false, effects: true);
    expect(_shape(b), isNot(_shape(a)));
  });

  test('5 caps: with ToyGlowCaps the pool stops at 25% of full scale; without them it does not', () {
    final texel = (8 * 16 + 8) * 4 + 3;
    final open = buildToyGlowField(lit: [_lamp], isPale: (tx, ty) => false, gridSize: 4);
    final capped = buildToyGlowField(lit: [_lamp], isPale: (tx, ty) => false, gridSize: 4, caps: const ToyGlowCaps());
    expect(open[texel] > 64, isTrue);
    expect(capped[texel], 64);
  });
}
