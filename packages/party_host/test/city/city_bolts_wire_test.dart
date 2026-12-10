import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show citySnapshotOfMessage;
import 'package:party_host/src/bolts_setting.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/night/city_broadcaster.dart';
import 'package:protocol/protocol.dart';

const _codec = MessageCodec();

final _standardPlaces = CityRules.standard.placementBolts;

/// Custom places of the standard length, each different from the standard one.
final _customPlaces = [for (var i = 0; i < _standardPlaces.length; i++) (i % 7) + 3];

CityNight _night({CityRules base = CityRules.standard}) =>
    CityNight.start(playerIds: ['p0', 'p1', 'p2'], baseRules: base);

CityStateMessage _overTheWire(CityNight night) =>
    _codec.decode(_codec.encode(cityStateOf(night)!))! as CityStateMessage;

void main() {
  final custom = withBoltsValues(CityRules.standard, tileCost: 5, placeBolts: _customPlaces, saveBonus: 4);

  test('a custom night broadcasts its own three Bolts values', () {
    final message = _overTheWire(_night(base: custom));
    expect(message.tileCost, 5);
    expect(message.placeBolts, _customPlaces);
    expect(message.saveBonus, 4);
  });

  test('a phone rebuilding a custom night gets the custom rules', () {
    final snapshot = citySnapshotOfMessage(_overTheWire(_night(base: custom)))!;
    expect(snapshot.rules.tileCost, 5);
    expect(snapshot.rules.placementBolts, _customPlaces);
    expect(snapshot.rules.saveBonus, 4);
  });

  test('a message from an old host, without the fields, gives the standard values', () {
    final night = _night();
    final old = CityStateMessage.fromPayload({
      'startPlayers': night.startPlayers,
      'kids': false,
      'roadLength': night.rules.roadLength,
      'gate': null,
      'tilesBuilt': <String, int>{},
      'tokens': <Object>[],
      'bolts': <String, int>{},
      'roadworks': false,
    })!;
    final snapshot = citySnapshotOfMessage(old)!;
    expect(snapshot.rules.tileCost, night.rules.tileCost);
    expect(snapshot.rules.placementBolts, _standardPlaces);
    expect(snapshot.rules.saveBonus, CityRules.standard.saveBonus);
  });

  test('a default night broadcasts the standard values and rebuilds the same', () {
    final night = _night();
    final message = _overTheWire(night);
    expect(message.tileCost, night.rules.tileCost);
    expect(message.placeBolts, _standardPlaces);
    expect(message.saveBonus, CityRules.standard.saveBonus);
    final snapshot = citySnapshotOfMessage(message)!;
    expect(snapshot.rules.tileCost, night.rules.tileCost);
    expect(snapshot.rules.placementBolts, _standardPlaces);
    expect(snapshot.rules.saveBonus, CityRules.standard.saveBonus);
  });
}
