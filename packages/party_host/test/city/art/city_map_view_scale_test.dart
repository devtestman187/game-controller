import 'dart:typed_data';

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
const _fourPlayers = 4;
const _districtNames = 4;

/// The tile a token stands on: past the start, short of the Plaza.
const _tokenTile = 2;

CitySnapshot _snapshotFor(int players, {bool withBolts = true}) {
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
    bolts: withBolts ? Bolts({for (final id in ids) id: 3}) : null,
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

/// How many name paragraphs the overlay draws for a scene with no strip: the Plaza's, and the districts'.
int _names(WidgetTester tester) {
  final canvas = _ParagraphCounter();
  final overlay = _overlay(tester);
  overlay.paint(canvas, overlay.layout.size);
  // Every token paints its seat number on a badge, a paragraph that is not a name.
  return canvas.paragraphs - overlay.scene.tokens.length;
}

/// A canvas that only counts the paragraphs it is asked to draw.
class _ParagraphCounter implements Canvas {
  int paragraphs = 0;

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #drawParagraph) paragraphs++;
    return null;
  }
}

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

  group('CityMapView tells the overlay whether it is the phone host', () {
    testWidgets('1200x540 at 0.667 shows only the Plaza name, 960x540 at 2.0 shows all four district names', (
      tester,
    ) async {
      await forEachLook(tester, (look) async {
        final snapshot = _snapshotFor(_fourPlayers, withBolts: false);
        await _pump(tester, look, _landscapePhone, _landscapePhoneScale, snapshot);
        expect(_overlay(tester).spec.phone, isTrue, reason: 'phone host, ${look.name}');
        expect(_names(tester), 1, reason: 'only the Plaza name on the phone, ${look.name}');

        await _pump(tester, look, _tvFrame, _tvScale, snapshot);
        expect(_overlay(tester).spec.phone, isFalse, reason: 'TV host, ${look.name}');
        expect(_names(tester), 1 + _districtNames, reason: 'Plaza and four districts on the TV, ${look.name}');
      });
    });
  });

  group('CityMapView Bolts strip is shown at every scale', () {
    testWidgets('the strip has a card for each of 8 players in every frame and look', (tester) async {
      await forEachLook(tester, (look) async {
        for (final place in _frames) {
          await _pump(tester, look, place.frame, place.scale, _snapshotFor(_eightPlayers));
          final where = '${place.frame} at ${_scaleFor(place.scale)} dp per px, ${look.name}';

          expect(_overlay(tester).scene.strip, hasLength(_eightPlayers), reason: where);
        }
      });
    });
  });
}
