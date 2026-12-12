import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:protocol/protocol.dart';

import 'ob_start_card.dart';
import 'opening_support.dart';
import 'systest_support.dart';

/// Map redesign 4c: the opening message a joined phone is sent carries the board time the host draws for the coming game
/// (game 0 at the night's start), so the phone's map and the host's map agree. The expected flags are written out here
/// from the Map setting's rule (Day is day, Night is night, Mix follows the Look: Sunny is day, Night is night), never
/// read back from the code under test.
void main() {
  Future<void> expectFlag(WidgetTester tester, LookChoice choice, MapTime mapTime, {required bool daylight}) async {
    final card = await ObStartCard.open(tester);
    card.container.read(lookSettingsProvider.notifier).setChoice(choice);
    card.container.read(lookSettingsProvider.notifier).setMapTime(mapTime);
    await startAndSeeOpening(tester);
    await elapseS(tester, 1);
    await card.settle();
    for (final phone in card.newOnes) {
      final opening = phone.last<OpeningMessage>();
      expect(opening, isNotNull, reason: '${phone.id} was sent the opening');
      expect(opening!.active, isTrue);
      expect(opening.daylight, daylight, reason: '${phone.id}: $mapTime under $choice');
    }
    expect(tester.takeException(), isNull);
  }

  systestWidgets('OP4C1: Mix under Look Sunny sends a day opening', (tester) async {
    await expectFlag(tester, LookChoice.sunny, MapTime.mix, daylight: true);
  });

  systestWidgets('OP4C2: Mix under Look Night sends a night opening', (tester) async {
    await expectFlag(tester, LookChoice.night, MapTime.mix, daylight: false);
  });

  systestWidgets('OP4C3: Day under Look Night sends a day opening', (tester) async {
    await expectFlag(tester, LookChoice.night, MapTime.day, daylight: true);
  });

  systestWidgets('OP4C4: Night under Look Sunny sends a night opening', (tester) async {
    await expectFlag(tester, LookChoice.sunny, MapTime.night, daylight: false);
  });
}
