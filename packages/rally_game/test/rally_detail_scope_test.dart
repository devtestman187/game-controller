import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

ViewContext _ctx() => (
  roster: const <String, ({int number, String name})>{},
  playerId: null,
  wholeMatch: false,
  padRects: const <Rect>[],
  hudRects: const <Rect>[],
  pxPerMm: 1,
  characters: const {},
);

RallyFrame _frame() => RallyFrame.of(RallyView(track: RallyTrack.loopA, time: 1, cars: const []));

const _s = Duration(seconds: 1);

Widget _app({RallyDetail? scope}) {
  Widget board = Builder(builder: (c) => const RallyViewer().build(c, _frame(), _ctx()));
  if (scope != null) board = RallyDetailScope(detail: scope, child: board);
  return Directionality(
    textDirection: TextDirection.ltr,
    child: ToyLookScope(
      look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
      child: SizedBox(width: 800, height: 600, child: board),
    ),
  );
}

RallyBoardPainter _painter(WidgetTester tester) => [
  for (final p in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
    if (p.painter case final RallyBoardPainter board) board,
].single;

Duration _at(int seconds) => Duration(seconds: seconds);

bool _strained({double? battery, bool charging = false, String? thermal, bool lowPower = false}) =>
    rallyHostStrained(battery: battery, charging: charging, thermal: thermal, lowPower: lowPower);

void main() {
  group('rallyHostStrained', () {
    test('serious or worse heat strains', () {
      expect(_strained(thermal: 'serious'), isTrue);
      expect(_strained(thermal: 'critical'), isTrue);
      expect(_strained(thermal: 'fair'), isFalse);
      expect(_strained(thermal: 'nominal'), isFalse);
      expect(_strained(battery: 0.9), isFalse);
    });

    test('low power strains', () {
      expect(_strained(lowPower: true), isTrue);
      expect(_strained(), isFalse);
    });

    test('under 15% battery strains only while not charging', () {
      expect(_strained(battery: 0.14), isTrue);
      expect(_strained(battery: 0.14, charging: true), isFalse);
      expect(_strained(battery: 0.15), isFalse, reason: '15% is not under 15%');
      expect(_strained(battery: 0.5), isFalse);
      expect(_strained(), isFalse);
    });
  });

  group('rallyPickDetail', () {
    test('starts normal and goes low at once on a strained sample', () {
      final calm = rallyPickDetail(const RallyDetailPick(), strained: false, now: Duration.zero);
      expect(calm.detail, RallyDetail.normal);
      final hot = rallyPickDetail(calm, strained: true, now: _s);
      expect(hot.detail, RallyDetail.low);
    });

    test('goes back to normal only after 30 s calm', () {
      var pick = rallyPickDetail(const RallyDetailPick(), strained: true, now: Duration.zero);
      pick = rallyPickDetail(pick, strained: false, now: _at(10));
      expect(pick.detail, RallyDetail.low);
      pick = rallyPickDetail(pick, strained: false, now: _at(39));
      expect(pick.detail, RallyDetail.low, reason: '29 s calm');
      pick = rallyPickDetail(pick, strained: false, now: _at(40));
      expect(pick.detail, RallyDetail.normal, reason: '30 s calm');
    });

    test('a strained sample restarts the calm count, so it never flickers', () {
      var pick = rallyPickDetail(const RallyDetailPick(), strained: true, now: Duration.zero);
      pick = rallyPickDetail(pick, strained: false, now: _at(5));
      pick = rallyPickDetail(pick, strained: false, now: _at(30));
      pick = rallyPickDetail(pick, strained: true, now: _at(31));
      pick = rallyPickDetail(pick, strained: false, now: _at(32));
      pick = rallyPickDetail(pick, strained: false, now: _at(61));
      expect(pick.detail, RallyDetail.low, reason: 'only 29 s since the second calm began');
      pick = rallyPickDetail(pick, strained: false, now: _at(62));
      expect(pick.detail, RallyDetail.normal);
    });
  });

  group('RallyDetailScope', () {
    testWidgets('the viewer draws low detail under the scope', (tester) async {
      late BuildContext inner;
      await tester.pumpWidget(
        RallyDetailScope(
          detail: RallyDetail.low,
          child: Builder(
            builder: (c) {
              inner = c;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(RallyDetailScope.of(inner), RallyDetail.low);
      await tester.pumpWidget(_app(scope: RallyDetail.low));
      expect(_painter(tester).detail, RallyDetail.low);
    });

    testWidgets('without a scope the viewer stays normal', (tester) async {
      await tester.pumpWidget(_app());
      expect(_painter(tester).detail, RallyDetail.normal);
    });
  });
}
