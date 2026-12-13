import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

const _pink = Color(0xFFE03030);
const _blue = Color(0xFF3060E0);

RallyCarView _car(String id, {int driftTier = 0, double boost = 0, bool finished = false}) => RallyCarView(
  id: id,
  x: 0,
  y: 0,
  heading: 0,
  speed: 0,
  driftTier: driftTier,
  boostRemaining: boost,
  progress: 0,
  lap: 0,
  finished: finished,
);

RallyView _view(
  List<RallyCarView> cars, {
  double lastCall = 0,
  RallyPhase phase = RallyPhase.racing,
  double countdown = 0,
}) => RallyView(
  track: RallyTrack.loopA,
  time: 10,
  cars: cars,
  laps: 3,
  lastCallRemaining: lastCall,
  phase: phase,
  countdownRemaining: countdown,
);

const _names = {'p1': 'Pink', 'p2': 'Blue', 'p3': 'Green', 'p4': 'Yellow'};
const _looks = {'p1': RallyCarLook(body: _pink), 'p2': RallyCarLook(body: _blue)};

List<String> _texts(RallyView prev, RallyView next) => [
  for (final t in rallyToastsBetween(prev, next, _names, _looks)) t.text,
];

Future<void> _pumpLayer(WidgetTester tester, Size size, List<RallyToast> toasts) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
        child: SizedBox.fromSize(
          size: size,
          child: RallyToastLayer(toasts: toasts),
        ),
      ),
    ),
  );
}

Future<void> _pumpBanner(WidgetTester tester, Size size, RallyView view, {double? goRemaining}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
        child: SizedBox.fromSize(
          size: size,
          child: RallyCountdownBanner(view: view, goRemaining: goRemaining),
        ),
      ),
    ),
  );
}

void main() {
  group('rallyToastsBetween', () {
    test('double drift boost fires when tier 2 goes to 0 with more boost', () {
      final prev = _view([_car('p1', driftTier: 2, boost: 0.5)]);
      final next = _view([_car('p1', boost: 1.5)]);
      expect(_texts(prev, next), ['Pink: double drift boost!']);
    });

    test('double drift boost does not fire for tier 2 to 1, or when boost did not rise', () {
      final prev = _view([_car('p1', driftTier: 2, boost: 0.5)]);
      expect(_texts(prev, _view([_car('p1', driftTier: 1, boost: 1.5)])), isEmpty);
      expect(_texts(prev, _view([_car('p1', boost: 0.2)])), isEmpty);
    });

    test('last call fires only when it starts', () {
      final before = _view([_car('p1')]);
      expect(_texts(before, _view([_car('p1')], lastCall: 30)), ['Last call!']);
      expect(_texts(_view([_car('p1')], lastCall: 20), _view([_car('p1')], lastCall: 19)), isEmpty);
      expect(_texts(before, before), isEmpty);
    });

    test('a car finishing fires once, when finished turns true', () {
      final prev = _view([_car('p1')]);
      final next = _view([_car('p1', finished: true)]);
      expect(_texts(prev, next), ['Pink finished!']);
      expect(_texts(next, next), isEmpty);
    });

    test('at most 3 toasts per call', () {
      final prev = _view([
        _car('p1', driftTier: 2, boost: 0.5),
        _car('p2', driftTier: 2, boost: 0.5),
        _car('p3', driftTier: 2, boost: 0.5),
        _car('p4'),
      ]);
      final next = _view([
        _car('p1', boost: 1),
        _car('p2', boost: 1),
        _car('p3', boost: 1),
        _car('p4', finished: true),
      ], lastCall: 30);
      expect(_texts(prev, next), hasLength(3));
    });
  });

  for (final size in const [Size(1280, 800), Size(1920, 1080)]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('layer pills sit inside the box with text at least 2.5% of height at $label', (tester) async {
      await _pumpLayer(tester, size, const [
        RallyToast(text: 'Pink: double drift boost!', color: _pink, ttl: 2.5),
        RallyToast(text: 'Last call!', color: _blue, ttl: 2.5),
      ]);
      final screen = Offset.zero & size;
      for (final key in const [ValueKey('toast-0'), ValueKey('toast-1')]) {
        final rect = tester.getRect(find.byKey(key));
        expect(screen.contains(rect.topLeft), isTrue, reason: '$key top-left');
        expect(screen.contains(rect.bottomRight), isTrue, reason: '$key bottom-right');
      }
      final texts = find.byType(Text);
      expect(texts, findsNWidgets(2));
      for (var i = 0; i < 2; i++) {
        final para = tester.renderObject<RenderParagraph>(texts.at(i));
        final style = (para.text as TextSpan).style!;
        expect(style.fontSize!, greaterThanOrEqualTo(0.025 * size.height));
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('two stacked toasts do not overlap at $label', (tester) async {
      await _pumpLayer(tester, size, const [
        RallyToast(text: 'Last call!', color: _blue, ttl: 2.5),
        RallyToast(text: 'Pink finished!', color: _pink, ttl: 2.5),
      ]);
      final first = tester.getRect(find.byKey(const ValueKey('toast-0')));
      final second = tester.getRect(find.byKey(const ValueKey('toast-1')));
      final separated = first.bottom <= second.top || second.bottom <= first.top;
      expect(separated, isTrue, reason: 'toast rects $first and $second');
    });

    testWidgets('the start countdown shows whole-second digits 3, 2, 1 at $label', (tester) async {
      for (final (remaining, digit) in [(2.4, '3'), (1.4, '2'), (0.4, '1')]) {
        await _pumpBanner(tester, size, _view([_car('p1')], phase: RallyPhase.countdown, countdown: remaining));
        expect(tester.widget<Text>(find.byKey(const ValueKey('count'))).data, digit, reason: 'at $remaining');
        final font = tester.widget<Text>(find.byKey(const ValueKey('count'))).style!.fontSize!;
        expect(font, greaterThanOrEqualTo(0.10 * size.height));
      }
    });
  }

  testWidgets('Go! shows only while goRemaining is given', (tester) async {
    await _pumpBanner(tester, const Size(1280, 800), _view([_car('p1')]), goRemaining: 0.5);
    expect(tester.widget<Text>(find.byKey(const ValueKey('go'))).data, 'Go!');
  });

  testWidgets('the banner shows nothing when racing with no goRemaining', (tester) async {
    await _pumpBanner(tester, const Size(1280, 800), _view([_car('p1')]));
    expect(find.byType(Text), findsNothing);
  });

  testWidgets('a fading toast lowers its opacity over the last 0.3 s of ttl', (tester) async {
    await _pumpLayer(tester, const Size(1280, 800), const [RallyToast(text: 'Last call!', color: _blue, ttl: 0.15)]);
    expect(tester.widget<Opacity>(find.byKey(const ValueKey('toast-0'))).opacity, closeTo(0.5, 0.001));
    await _pumpLayer(tester, const Size(1280, 800), const [RallyToast(text: 'Last call!', color: _blue, ttl: 1.0)]);
    expect(tester.widget<Opacity>(find.byKey(const ValueKey('toast-0'))).opacity, 1.0);
  });
}
