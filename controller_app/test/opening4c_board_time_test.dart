import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:protocol/protocol.dart';

import 'support/ob1b_rig.dart';

/// Map redesign 4c: the phone draws the opening's map with the board time the host sent, so both screens agree.
void main() {
  final size = ob1bSizes.entries.first;

  Future<CityMapView> openingMap(WidgetTester tester, {required bool? daylight}) async {
    final app = await pumpOb1b(tester, size.value);
    app.client.city(ob1bCity(ob1bMe(tester)));
    app.client.opening(
      daylight == null
          ? const OpeningMessage(active: true, seat: 0, players: 2, price: 3, games: 5)
          : OpeningMessage(active: true, seat: 0, players: 2, price: 3, games: 5, daylight: daylight),
    );
    await tester.pump();
    await tester.pump();
    expect(tester.takeException(), isNull);
    return tester.widget<CityMapView>(find.byType(CityMapView));
  }

  testWidgets('a day opening draws the map as a day board', (tester) async {
    expect((await openingMap(tester, daylight: true)).daylight, isTrue);
  });

  testWidgets('a night opening draws the map as a night board', (tester) async {
    expect((await openingMap(tester, daylight: false)).daylight, isFalse);
  });

  testWidgets('an opening that never said (an older host) draws a night board', (tester) async {
    expect((await openingMap(tester, daylight: null)).daylight, isFalse);
  });
}
