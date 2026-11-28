import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/board.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/ui/host_frame.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// The landscape phone: a 1200x540 frame px map room drawn at 0.667 dp per frame px, about 800x360 dp.
const _landscapePhone = Size(1200, 540);
const _landscapePhoneScale = 0.667;

/// The tablet: a 960x600 frame px room at 1.33 dp per frame px.
const _tablet = Size(960, 600);
const _tabletScale = 1.33;

/// The TV frame: a 960x540 frame px room at 2.0 dp per frame px, the 1920x1080 TV.
const _tvFrame = Size(960, 540);
const _tvScale = 2.0;

/// Each frame a map is drawn in, with the scale its HostFrame gives. A null scale mounts the view with no
/// HostFrame at all, where the scale reads as 1.
const _frames = <({Size frame, double? scale})>[
  (frame: _landscapePhone, scale: _landscapePhoneScale),
  (frame: _tablet, scale: _tabletScale),
  (frame: _tvFrame, scale: _tvScale),
  (frame: _tvFrame, scale: null),
  (frame: phonePortrait, scale: null),
];

const _eightPlayers = 8;

/// The tile a token stands on: past the start, short of the Plaza.
const _tokenTile = 2;

/// The number badges on the tokens: two of the eight players carry one on the standard board.
const _badgesShown = 2;

CitySnapshot _snapshotFor(int players) {
  final board = boardFor(players);
  final ids = [for (var i = 0; i < players; i++) 'p$i'];
  return CitySnapshot(
    board: board,
    rules: CityRules.standard,
    tilesBuilt: {for (final district in board.districts) district.id: 1},
    tokens: [
      for (var i = 0; i < players; i++)
        Token(playerId: ids[i], roadId: board.districts[i].id, tilePosition: _tokenTile),
    ],
    bolts: Bolts({for (final id in ids) id: 3}),
    hasRoadworks: false,
  );
}

/// The device dp per frame px the view is drawn at: the frame's scale, or 1 with no HostFrame.
double _scaleFor(double? scale) => scale ?? 1;

/// Mounts the view in [frame] px at [scale], inside a HostFrame when there is a scale.
Future<void> _pump(WidgetTester tester, HostLook look, Size frame, double? scale, CitySnapshot snapshot) async {
  final view = SizedBox.fromSize(
    size: frame,
    child: CityMapView(snapshot: snapshot),
  );
  await pumpHostLook(
    tester,
    look,
    screen: scale == null ? view : HostFrameInfo(scale: scale, frame: frame, child: view),
    size: frame,
  );
  // The view requested its static image while it was pumped; this only waits for that build.
  await untilBuilt(tester, _board(tester).cache, frame, () {}, pixelRatio: scale ?? 1.0);
  await tester.pump();
}

/// The first painter of type [T] among the view's custom paints, typed so callers need no cast.
T _paintOf<T extends CustomPainter>(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
    .map((paint) => paint.painter)
    .whereType<T>()
    .first;

CityOverlayPainter _overlay(WidgetTester tester) => _paintOf<CityOverlayPainter>(tester);

CityPainter _board(WidgetTester tester) => _paintOf<CityPainter>(tester);

void main() {
  group('CityMapView token floor is in real dp', () {
    testWidgets('8 players keep tokens at least 24 dp wide in every frame and look', (tester) async {
      await forEachLook(tester, (look) async {
        for (final place in _frames) {
          final scale = _scaleFor(place.scale);
          await _pump(tester, look, place.frame, place.scale, _snapshotFor(_eightPlayers));
          final overlay = _overlay(tester);
          final where = '${place.frame} at $scale dp per px, ${look.name}';

          expect(tester.takeException(), isNull, reason: where);
          expect(_board(tester).layout.size, place.frame, reason: 'the layout is for the frame it got');
          expect(overlay.tokenRadius, greaterThanOrEqualTo(cityMinTokenDiameterDp / scale / 2), reason: where);
        }
      });
    });
  });

  group('CityMapView chips are dropped under 20 dp a tile', () {
    testWidgets('chips are dropped exactly when a tile is under 20 dp, and the number badges stay', (tester) async {
      await forEachLook(tester, (look) async {
        for (final place in _frames) {
          final scale = _scaleFor(place.scale);
          await _pump(tester, look, place.frame, place.scale, _snapshotFor(_eightPlayers));
          final overlay = _overlay(tester);
          final tileDp = overlay.layout.tileSize * scale;
          final dropped = tileDp < cityChipMinTileSize;
          final where = '${place.frame} at $scale dp per px: tile $tileDp dp, ${look.name}';

          expect(overlay.scene.chips, dropped ? isEmpty : hasLength(_eightPlayers), reason: where);
          expect(overlay.scene.tokens.where((t) => t.badgeNumber != null), hasLength(_badgesShown), reason: where);
        }
      });
    });

    testWidgets('the same 960x540 map box shows chips at scale 2.0 and hides them at 0.667', (tester) async {
      await forEachLook(tester, (look) async {
        await _pump(tester, look, _tvFrame, _tvScale, _snapshotFor(_eightPlayers));
        final atTv = _overlay(tester);
        // The box's tile is 26.1 frame px: 52.2 dp at 2.0 (shown) and 17.4 dp at 0.667 (hidden).
        expect(atTv.layout.tileSize * _tvScale, greaterThanOrEqualTo(cityChipMinTileSize), reason: look.name);
        expect(atTv.scene.chips, hasLength(_eightPlayers), reason: look.name);

        await _pump(tester, look, _tvFrame, _landscapePhoneScale, _snapshotFor(_eightPlayers));
        final atPhone = _overlay(tester);
        expect(atPhone.layout.tileSize, atTv.layout.tileSize, reason: 'the scale does not change the layout');
        expect(atPhone.layout.tileSize * _landscapePhoneScale, lessThan(cityChipMinTileSize), reason: look.name);
        expect(atPhone.scene.chips, isEmpty, reason: look.name);
      });
    });

    testWidgets('8 players on the 1200x540 landscape phone hide chips: the tile is 19.3 dp', (tester) async {
      await forEachLook(tester, (look) async {
        await _pump(tester, look, _landscapePhone, _landscapePhoneScale, _snapshotFor(_eightPlayers));
        final overlay = _overlay(tester);

        // The tile is 28.9 frame px (the 0.9 fit of the 45.4 px nearest road gap over root 2), so 19.3 dp at 0.667.
        expect(overlay.layout.tileSize * _landscapePhoneScale, lessThan(cityChipMinTileSize), reason: look.name);
        expect(overlay.scene.chips, isEmpty, reason: look.name);
        expect(overlay.scene.tokens.where((t) => t.badgeNumber != null), hasLength(_badgesShown), reason: look.name);
      });
    });
  });
}
