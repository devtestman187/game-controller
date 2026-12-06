import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show citySnapshotOfMessage;
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/city_night.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/stop_shop.dart';
import 'package:party_host/src/night/city_broadcaster.dart';
import 'package:protocol/protocol.dart';

const _codec = MessageCodec();
const _eightPlayers = 8;

CityNight _night(int players, {bool kids = false}) =>
    CityNight.start(playerIds: [for (var i = 0; i < players; i++) 'p$i'], kids: kids);

/// The message as a phone gets it: through the wire.
CityStateMessage _overTheWire(CityNight night) {
  final message = cityStateOf(night)!;
  return _codec.decode(_codec.encode(message))! as CityStateMessage;
}

void main() {
  test('an 8-player message rebuilds the snapshot and the scene draws all 8 tokens', () {
    final night = _night(_eightPlayers);
    for (var i = 0; i < _eightPlayers; i++) {
      for (var save = 0; save <= i; save++) {
        night.saveBolts('p$i');
      }
    }
    final frame = _codec.encode(cityStateOf(night)!);
    // The size OB10 reports: printed so the test output carries it.
    // ignore: avoid_print
    print('city message, $_eightPlayers players: ${utf8.encode(frame).length} bytes');

    final snapshot = citySnapshotOfMessage(_overTheWire(night))!;
    final scene = CityScene.from(snapshot);

    expect(scene.tokens, hasLength(_eightPlayers), reason: 'all 8 tokens are drawn');
    expect(snapshot.rules.tileCost, night.rules.tileCost, reason: 'the rules are rebuilt as the night has them');
    expect(snapshot.board.districts.map((d) => d.id), night.board.districts.map((d) => d.id));
    final host = citySnapshot(night);
    expect(snapshot.tilesBuilt.keys.toSet(), host.tilesBuilt.keys.toSet());
    expect(snapshot.bolts!.byPlayer, host.bolts!.byPlayer);
    expect(
      [for (final t in snapshot.tokens) (t.playerId, t.roadId, t.tilePosition)],
      [for (final t in host.tokens) (t.playerId, t.roadId, t.tilePosition)],
    );
  });

  test('the gate, its kind and whether it is open come through', () {
    final night = _night(4);
    final road = night.board.districts.first.id;
    night.board.placeGate(Gate(roadId: road, tileIndex: 1, kind: GateKind.riverFerry));
    var snapshot = citySnapshotOfMessage(_overTheWire(night))!;
    expect(snapshot.board.gate?.kind, GateKind.riverFerry);
    expect(snapshot.board.gate?.tileIndex, 1);
    expect(snapshot.board.gateOpen, isFalse);

    night.board.openGate();
    snapshot = citySnapshotOfMessage(_overTheWire(night))!;
    expect(snapshot.board.gateOpen, isTrue);
  });

  test('a message whose road length is not the rules\' gives no snapshot', () {
    final good = _overTheWire(_night(2));
    final wrong = CityStateMessage(
      startPlayers: good.startPlayers,
      kids: good.kids,
      roadLength: good.roadLength == 12 ? 11 : good.roadLength + 1,
      tilesBuilt: good.tilesBuilt,
      tokens: good.tokens,
      bolts: good.bolts,
      roadworks: false,
    );
    expect(citySnapshotOfMessage(wrong), isNull);
  });

  test('a gate of an unknown kind or off the board is left off, and a token off the board is left out', () {
    final good = _overTheWire(_night(2));
    CityStateMessage with_({CityGateState? gate, List<CityTokenState>? tokens}) => CityStateMessage(
      startPlayers: good.startPlayers,
      kids: good.kids,
      roadLength: good.roadLength,
      gate: gate,
      tilesBuilt: good.tilesBuilt,
      tokens: tokens ?? good.tokens,
      bolts: good.bolts,
      roadworks: false,
    );
    final road = good.tokens.first.roadId;
    expect(
      citySnapshotOfMessage(
        with_(
          gate: CityGateState(roadId: road, tileIndex: 1, kind: 'dragon', open: false),
        ),
      )!.board.gate,
      isNull,
      reason: 'a kind this build does not know',
    );
    expect(
      citySnapshotOfMessage(
        with_(
          gate: const CityGateState(roadId: 'nowhere', tileIndex: 1, kind: 'riverFerry', open: false),
        ),
      )!.board.gate,
      isNull,
    );
    final stray = [
      ...good.tokens,
      const CityTokenState(playerId: 'x', roadId: 'nowhere', tilePosition: 0, absent: false),
    ];
    expect(citySnapshotOfMessage(with_(tokens: stray))!.tokens, hasLength(good.tokens.length));
  });

  test('the stop shop carries the seat\'s Bolts, tiles, road, token and gate state, and none for a stranger', () {
    final night = _night(3);
    night.saveBolts('p1');
    night.board.placeGate(Gate(roadId: night.tokenOf('p1')!.roadId, tileIndex: 1, kind: GateKind.brokenBridge));
    final shop = stopShop(night, 'p1')!;
    expect(shop.bolts, night.bolts('p1'));
    expect(shop.bolts, greaterThan(0));
    expect(shop.tilesBuilt, 0);
    expect(shop.roadLength, night.rules.roadLength);
    expect(shop.tokenIndex, night.tokenOf('p1')!.tilePosition);
    expect(shop.nextTileGated, night.nextTileGated('p1'));
    expect(shop.byDefault, isFalse);
    expect(stopShop(night, 'stranger'), isNull);
  });
}
