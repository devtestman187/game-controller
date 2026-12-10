import 'package:connection/connection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/bolts_setting.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/city/stop_controller.dart';

const _seats = ['a', 'b'];

/// The Save card's title in the cards the stop offers player 'a' on a night built from [rules].
Future<String> _saveTitle(CityNight night) async {
  final server = HostServer(
    hostId: 'host-1',
    hostName: 'Test TV',
    appVersion: 'test',
    listeners: [InProcessListener()],
  );
  await server.start();
  ChoiceRoundSetup? setup;
  final controller = StopController(
    night: night,
    seatIds: _seats,
    rounds: StopRounds(
      nowMs: () => 1000,
      roundFor: (present, s, timing) {
        setup = s;
        return ChoiceRound(server: server, players: present, setup: s, timing: timing);
      },
      listsChoices: (_) => true,
    ),
  );
  addTearDown(() async {
    controller.cancel();
    await server.dispose();
  });
  controller.start();
  return setup!.cardsFor('a').firstWhere((c) => c.id == stopSaveId).title;
}

CityRules _withSave(int bonus) =>
    BoltsSettings(placeBolts: BoltsSettings.standard().placeBolts, saveBonus: bonus).applyTo(CityRules.standard);

void main() {
  test('the stop cards title the Save card with the night\'s save bonus', () {
    final cards = stopCards(bolts: 0, tileCost: 3, buildCap: 3, tilesLeft: 5, nextTileGated: false, saveBonus: 3);
    expect(cards.firstWhere((c) => c.id == stopSaveId).title, 'Save +3');
  });

  test('the stop cards title Save +2 when no bonus is given', () {
    final cards = stopCards(bolts: 0, tileCost: 3, buildCap: 3, tilesLeft: 5, nextTileGated: false);
    expect(cards.firstWhere((c) => c.id == stopSaveId).title, 'Save +2');
  });

  test('a night on the default rules shows Save +2 at its stop', () async {
    final night = CityNight.start(playerIds: _seats);
    expect(await _saveTitle(night), 'Save +2');
  });

  test('a night started with a save bonus of 3 shows Save +3 at its stop', () async {
    final night = CityNight.start(playerIds: _seats, baseRules: _withSave(3));
    expect(await _saveTitle(night), 'Save +3');
  });

  test('a setting changed after the night started does not change that night\'s label', () async {
    final night = CityNight.start(playerIds: _seats);
    final changed = _withSave(5);
    expect(changed.saveBonus, 5);
    expect(await _saveTitle(night), 'Save +2');
  });
}
