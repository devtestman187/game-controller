import 'package:connection/connection.dart' show GamePlayer;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/ui/night/night_lobby_tokens.dart';
import 'package:protocol/protocol.dart';

import '../../support/all_looks.dart';
import '../../support/toy_fonts.dart';

const _crown = PlayerCharacter(colourSlot: 4, accessory: PlayerAccessory.crown);

void main() {
  setUpAll(loadLookFonts);

  testWidgets('the night lobby passes each player colour slot to the map it draws', (tester) async {
    await pumpHostLook(
      tester,
      HostLook.tv,
      framed: true,
      screen: const LobbyMap(
        players: [
          GamePlayer(id: 'p1', number: 1, character: _crown),
          GamePlayer(id: 'p2', number: 2),
        ],
      ),
    );
    await tester.pump();
    final map = tester.widget<CityMapView>(find.byType(CityMapView));
    expect(map.slotOf, isNotNull, reason: 'the lobby hands its slot lookup to the map');
    expect(map.slotOf!('p1'), 4, reason: 'p1 chose colour slot 4');
    expect(map.slotOf!('p2'), isNull, reason: 'p2 chose no character, so the seat decides');
  });
}
