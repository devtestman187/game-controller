import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/text/map_home_text.dart';
import 'package:party_host/src/ui/city_face.dart';
import 'package:party_host/src/ui/last_round_beat.dart';
import 'package:party_host/src/ui/map_home_header.dart';

import '../support/all_looks.dart';
import '../support/toy_fonts.dart';

/// Less text (lesstext M4, Dec 10): City Rush's last game reads "Last game!" with a bolt and "x2" beside it. The bolt is
/// a painted [CityStatusIcon], so it is found by its kind; the words are written out here, not read from the code.
const _cityWords = 'Last game!';
const _multiplier = 'x2';

const _beatKey = Key('lastRoundBeat');
const _headerKey = Key('mapHomeHeader');
const _headerLineKey = Key('mapHomeHeaderLine');

/// The stage the header is placed on: the TV's 960x540 frame.
final _stage = CityStage.fit(const Size(960, 540));

/// The bolt icon, not a text glyph.
bool _isBolt(Widget widget) => widget is CityStatusIcon && widget.kind == CityStatusIconKind.bolt;

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  testWidgets('the City Rush last-game beat shows the bolt beside the red "x2" chip', (tester) async {
    await pumpHostLook(tester, HostLook.menu, screen: const LastRoundBeat(rounds: 5, cityRush: true));
    await tester.pump();
    final beat = find.byKey(_beatKey);
    expect(find.descendant(of: beat, matching: find.text(_cityWords)), findsOneWidget);
    expect(find.descendant(of: beat, matching: find.text(_multiplier)), findsOneWidget);
    expect(find.descendant(of: beat, matching: find.byWidgetPredicate(_isBolt)), findsOneWidget);
  });

  testWidgets('a party night beat has no bolt', (tester) async {
    await pumpHostLook(tester, HostLook.menu, screen: const LastRoundBeat(rounds: 3));
    await tester.pump();
    expect(find.descendant(of: find.byKey(_beatKey), matching: find.byWidgetPredicate(_isBolt)), findsNothing);
  });

  for (final lastGame in [true, false]) {
    testWidgets(
      'the map home header line with lastGame=$lastGame ${lastGame ? 'shows' : 'leaves out'} the bolt and "x2"',
      (tester) async {
        await pumpHostLook(
          tester,
          HostLook.menu,
          screen: SizedBox(
            width: 960,
            height: 540,
            child: Stack(
              children: [
                MapHomeHeader(
                  stage: _stage,
                  title: MapHomeText.afterGame(4, 5),
                  line: lastGame ? _cityWords : MapHomeText.closestLeads,
                  lineKey: _headerLineKey,
                  pixelRatio: 2,
                  lastGame: lastGame,
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        final header = find.byKey(_headerKey);
        expect(tester.widget<Text>(find.byKey(_headerLineKey)).data, lastGame ? _cityWords : MapHomeText.closestLeads);
        expect(
          find.descendant(of: header, matching: find.byWidgetPredicate(_isBolt)),
          lastGame ? findsOneWidget : findsNothing,
        );
        expect(find.descendant(of: header, matching: find.text(_multiplier)), lastGame ? findsOneWidget : findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
