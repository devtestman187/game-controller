import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/map_shop/map_shop_cards.dart';
import 'package:party_host/src/ui/map_shop/map_shop_round.dart';
import 'package:protocol/protocol.dart' show ChoiceCard;
import 'package:toy_look/toy_look.dart';

import 'support/toy_fonts.dart';

// Faces looked smaller than the mockups: the character must fill its box (the head's width at least 78% of the box)
// and the face on a gate-pick button must fill at least 60% of the button's height.

const _box = 100.0;
const _pad = 20.0;

Future<List<int>> _centreRowSpan(WidgetTester tester, int seat) async {
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: const Key('boundary'),
          child: Padding(
            padding: const EdgeInsets.all(_pad),
            child: CityFace(seat: seat, name: 'P', size: _box),
          ),
        ),
      ),
    ),
  );
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const Key('boundary')));
  final image = (await tester.runAsync(() => boundary.toImage()))!;
  final data = (await tester.runAsync(image.toByteData))!;
  final y = (_pad + _box / 2).round();
  var left = -1;
  var right = -1;
  for (var x = 0; x < image.width; x++) {
    if (data.getUint8((y * image.width + x) * 4 + 3) == 0) continue;
    if (left < 0) left = x;
    right = x;
  }
  return [left, right];
}

final _look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
const _actions = MapShopActions(onPick: _pick, onStep: _step, onLock: _noop, onUndo: _noop);
void _pick(String id) {}
void _step(String id, int delta) {}
void _noop() {}

void main() {
  setUpAll(loadLookFonts);

  for (final seat in [0, 3]) {
    testWidgets('seat $seat: the head spans at least 78% of the box width', (tester) async {
      final span = await _centreRowSpan(tester, seat);
      final width = span[1] - span[0] + 1;
      expect(width / _box, greaterThanOrEqualTo(0.78));
      expect(width, lessThanOrEqualTo(_box.toInt()));
    });
  }

  for (final screen in [const Size(1280, 800), const Size(1920, 1080)]) {
    testWidgets(
      'the rival face fills at least 60% of the pick button at ${screen.width.toInt()}x${screen.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const card = ChoiceCard(id: 'gate:p2', title: 'Sam');
        await tester.pumpWidget(
          ToyLookScope(
            look: _look,
            child: MaterialApp(
              home: Scaffold(
                body: Align(
                  child: SizedBox(
                    width: 140,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CardTile(
                          card: card,
                          round: MapShopRound(
                            cards: const [card],
                            pickedId: null,
                            count: 1,
                            locked: false,
                            isPaused: false,
                            leftMs: () => 10000,
                          ),
                          shop: null,
                          inert: false,
                          actions: _actions,
                          saveBonus: 2,
                          seatOf: (id) => 1,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final face = tester.getSize(find.byKey(const Key('railFace-gate:p2')));
        final button = tester.getSize(find.byType(RailTile));
        expect(
          face.height / button.height,
          greaterThanOrEqualTo(0.6),
          reason: 'face ${face.height} in ${button.height}',
        );
      },
    );
  }
}
