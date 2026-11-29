import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/stop_cards.dart';
import 'package:party_host/src/text/shop_text.dart';
import 'package:protocol/protocol.dart';

/// The rule values the phone shop uses: a Build costs 3 Bolts, up to 3 Builds a stop.
const _tileCost = 3;
const _buildCap = 3;

ChoiceCard _cardWithId(List<ChoiceCard> cards, String id) => cards.singleWhere((c) => c.id == id);

void main() {
  group('stopCards, not gated', () {
    test('6 Bolts, 5 tiles left: Build costs 3 and may be taken 2 times, Save is offered', () {
      final cards = stopCards(bolts: 6, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: false);
      final build = _cardWithId(cards, stopBuildId);
      expect(build.title, ShopText.build);
      expect(build.cost, _tileCost);
      expect(build.maxCount, 2);
      expect(build.enabled, isTrue);
      final save = _cardWithId(cards, stopSaveId);
      expect(save.title, ShopText.save);
      expect(save.enabled, isTrue);
    });

    test('Save has the id save', () {
      final cards = stopCards(bolts: 6, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: false);
      expect(_cardWithId(cards, 'save').id, stopSaveId);
      expect(stopSaveId, 'save');
      expect(stopBuildId, 'build');
    });

    test('20 Bolts, 5 tiles left: Build may be taken only up to the build cap of 3', () {
      final cards = stopCards(bolts: 20, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: false);
      expect(_cardWithId(cards, stopBuildId).maxCount, 3);
      expect(_cardWithId(cards, stopBuildId).enabled, isTrue);
    });

    test('20 Bolts, 2 tiles left: Build may be taken only 2 times, the tiles left', () {
      final cards = stopCards(bolts: 20, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 2, nextTileGated: false);
      expect(_cardWithId(cards, stopBuildId).maxCount, 2);
    });

    test('2 Bolts: Build is greyed out with maxCount 1 on the wire, and Save stays enabled', () {
      final cards = stopCards(bolts: 2, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: false);
      final build = _cardWithId(cards, stopBuildId);
      expect(build.enabled, isFalse);
      expect(build.maxCount, 1);
      expect(_cardWithId(cards, stopSaveId).enabled, isTrue);
    });
  });

  group('stopCards, next tile gated', () {
    test('Build reads Open gate, is one pick, costs 3, and is enabled with 3 Bolts', () {
      final cards = stopCards(bolts: 3, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: true);
      final build = _cardWithId(cards, stopBuildId);
      expect(build.title, ShopText.openGate);
      expect(build.detail, ShopText.openGateDetail);
      expect(build.maxCount, 1);
      expect(build.cost, _tileCost);
      expect(build.enabled, isTrue);
    });

    test('Build is disabled with 2 Bolts', () {
      final cards = stopCards(bolts: 2, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: true);
      final build = _cardWithId(cards, stopBuildId);
      expect(build.title, ShopText.openGate);
      expect(build.enabled, isFalse);
      expect(build.maxCount, 1);
    });

    test('Save is still offered and enabled when the next tile is gated', () {
      final cards = stopCards(bolts: 2, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: true);
      expect(_cardWithId(cards, stopSaveId).enabled, isTrue);
    });
  });

  test('every title is 24 code points or fewer, for both looks of Build', () {
    for (final gated in [false, true]) {
      final cards = stopCards(bolts: 20, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: gated);
      for (final card in cards) {
        expect(card.title.runes.length, lessThanOrEqualTo(ChoiceCard.maxTitleLength), reason: card.title);
      }
    }
  });

  test('ids are unique within the stop', () {
    final cards = stopCards(bolts: 6, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: false);
    final ids = cards.map((c) => c.id).toSet();
    expect(ids.length, cards.length);
  });

  group('StopReveal', () {
    test('two reveals with the same fields are equal and hash alike', () {
      const a = StopReveal(playerId: 'p1', builds: 2, saved: false, byDefault: false);
      const b = StopReveal(playerId: 'p1', builds: 2, saved: false, byDefault: false);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('a reveal that opened a gate is not equal to one that did not', () {
      const plain = StopReveal(playerId: 'p1', builds: 0, saved: false, byDefault: false);
      const gate = StopReveal(playerId: 'p1', builds: 0, saved: false, byDefault: false, openedGate: true);
      expect(gate, isNot(plain));
    });

    test('a saved reveal is not equal to a build reveal', () {
      const saved = StopReveal(playerId: 'p1', builds: 0, saved: true, byDefault: false);
      const built = StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false);
      expect(saved, isNot(built));
    });

    test('roadCrew defaults to false', () {
      const reveal = StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false);
      expect(reveal.roadCrew, isFalse);
    });

    test('a reveal with the road crew is not equal to one without it', () {
      const plain = StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false);
      const crew = StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false, roadCrew: true);
      expect(crew, isNot(plain));
      expect(crew.hashCode, isNot(plain.hashCode));
    });

    test('two reveals that both have the road crew are equal and hash alike', () {
      const a = StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false, roadCrew: true);
      const b = StopReveal(playerId: 'p1', builds: 1, saved: false, byDefault: false, roadCrew: true);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('stopCards with the Roadworks card', () {
    test('offered: Roadworks is the third card, free and enabled, with the roadworks detail', () {
      final cards = stopCards(
        bolts: 6,
        tileCost: _tileCost,
        buildCap: _buildCap,
        tilesLeft: 5,
        nextTileGated: false,
        roadworks: true,
      );
      expect(cards, hasLength(3));
      final roadworks = cards[2];
      expect(roadworks.id, stopRoadworksId);
      expect(roadworks.title, ShopText.roadworks);
      expect(roadworks.detail, ShopText.roadworksDetail);
      expect(roadworks.cost, isNull);
      expect(roadworks.enabled, isTrue);
    });

    test('not offered by default: the stop lists only Build and Save', () {
      final cards = stopCards(bolts: 6, tileCost: _tileCost, buildCap: _buildCap, tilesLeft: 5, nextTileGated: false);
      expect(cards.map((c) => c.id).toList(), [stopBuildId, stopSaveId]);
    });
  });

  test('the Roadworks card id is roadworks', () {
    expect(stopRoadworksId, 'roadworks');
  });
}
