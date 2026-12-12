import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show CityMapView;
import 'package:protocol/protocol.dart';

import 'support/ob1b_rig.dart';
import 'support/pump_app.dart';

const _crown = PlayerCharacter(colourSlot: 4, accessory: PlayerAccessory.crown);

/// The joined phone's opening map (opening1b B4) takes its own colour slot for its own token only: the phone's
/// character is colour slot 4, and the other player on the map has no slot to hand, so the seat decides for it.
void main() {
  testWidgets('the opening map gives this phone its colour slot and no other player one', (tester) async {
    final app = await pumpOb1b(tester, ob1bSizes['852x393']!);
    app.client.emit(
      ClientSnapshot(status: ClientStatus.connected, target: tv, hostName: 'Android TV', player: 1, character: _crown),
    );
    await settle(tester);
    app.client.city(ob1bCity(ob1bMe(tester)));
    app.client.opening(const OpeningMessage(active: true, seat: 0, players: 2, price: 3, games: 5));
    await tester.pump();
    await tester.pump();
    final map = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(map.slotOf, isNotNull, reason: 'the opening map hands its slot lookup to the map');
    expect(map.slotOf!(ob1bMe(tester)), 4, reason: 'this phone chose colour slot 4');
    expect(map.slotOf!('b'), isNull, reason: 'another player: the seat decides');
  });
}
