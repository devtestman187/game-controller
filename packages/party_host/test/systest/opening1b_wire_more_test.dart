import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/city_night_provider.dart' show cityNightProvider;
import 'package:protocol/protocol.dart';

import 'ob_start_card.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// How long the cases let the clock run after a start, in s: past the opening's first beats, short of its end.
const _beatsS = 3;

/// Who is seated in OB8: two phones of the new build, one of the old build and the host's own player.
const _seated = 4;

/// opening1b system cases OB8 and OB12 (docs/test/system-test-plan.md), the opening's side of the wire: the real start
/// card on a host with real WebSocket phones. OB1, OB2, OB3, OB7, OB10 and OB13 are in opening1b_wire_test.dart.
void main() {
  systestWidgets(
    'OB8: the opening and the city go to the remote phones of the new build and never to the host\'s own player',
    (tester) async {
      final card = await ObStartCard.open(tester, localPlayer: true, oldPhones: 1);
      await startAndSeeOpening(tester);
      await elapseS(tester, _beatsS);
      await card.settle();

      final rules = card.container.read(cityNightProvider)!.rules;
      final seats = <int>{};
      for (final phone in card.newOnes) {
        final opening = phone.all<OpeningMessage>();
        expect(opening, hasLength(1), reason: '${phone.id} got one opening message while the opening runs');
        expect(opening.single.active, isTrue);
        expect(opening.single.players, _seated, reason: 'two new phones, one older phone and the host phone itself');
        expect(opening.single.games, rules.nightGames);
        expect(opening.single.price, rules.tileCost);
        seats.add(opening.single.seat);
        final city = phone.last<CityStateMessage>();
        expect(city, isNotNull, reason: '${phone.id} got the start state of the city with the opening');
        expect(city!.startPlayers, _seated);
        expect(
          city.tokens,
          hasLength(_seated),
          reason: 'the local player\'s token is in the city; it is only never sent to',
        );
      }
      expect(seats, hasLength(card.newOnes.length), reason: 'each phone has its own spot');
      expect(card.oldOnes.single.all<OpeningMessage>(), isEmpty, reason: 'the older phone is sent none');
      expect(card.oldOnes.single.all<CityStateMessage>(), isEmpty);

      await tapSkip(tester);
      await card.settle();
      for (final phone in card.newOnes) {
        expect(phone.last<OpeningMessage>()!.active, isFalse, reason: 'a Skip ends it on every phone');
      }
      expect(tester.takeException(), isNull);
    },
  );

  systestWidgets('OB12: a Quick night sends no opening, no city and no shop', (tester) async {
    final card = await ObStartCard.open(tester, settings: quickNight);
    await tapBumper(tester);
    await elapseS(tester, _beatsS);
    await card.settle();

    for (final phone in card.phones.values) {
      expect(phone.all<OpeningMessage>(), isEmpty, reason: '${phone.id}: no opening on a Quick night');
      expect(phone.all<CityStateMessage>(), isEmpty, reason: '${phone.id}: no city on a Quick night');
      expect(phone.all<ChoicesMessage>().where((c) => c.shop != null), isEmpty, reason: '${phone.id}: no shop');
    }
    expect(openingScreen, findsNothing, reason: 'a Quick night has no opening screen either');
    expect(tester.takeException(), isNull);
  });
}
