import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_lit_roads.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_opening_layer.dart';
import 'package:party_host/src/city/art/city_overlay_painter.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/art/city_tiles.dart';
import 'package:party_host/src/city/rules.dart';
import 'package:party_host/src/text/opening_text.dart';
import 'package:toy_look/toy_look.dart';

import '../../support/all_looks.dart';
import '../../support/pixels.dart';
import 'city_art_support.dart';

const _green = Color(0xFF2E8B2E);
const _navy = Color(0xFF101040);
const _chosenId = 'p2';
const _longName = 'Bartholomew Longname';
const _longDetail = 'Lantern Ridge Lane';

/// How near a recorded shape's center must be to a tile's center to count as that tile's, in screen px.
const _centreTolerance = 1.0;

/// How near to a tile's center a shape of the lit layer may not be on a road nobody plays, in screen px: half a
/// tile's height, so a neighbor's shapes (a whole tile away) never count.
const _darkRadius = 25.0;

ToyLook _look() => ToyLook.build(palette: ToyPalette.sunny, tv: true);

CityStage _stage() => CityStage.fit(tvSize);

/// One token per player at the start of the road of seat `i`, as the opening stands them after night.start.
CityScene _startScene(int players) => CityScene(
  roads: const [],
  tokens: [
    for (var i = 0; i < players; i++)
      CityTokenScene(playerId: 'p$i', seat: i, roadId: cityRoadIds[i], tilePosition: 0, absent: false),
  ],
  gate: null,
  hasRoadworksCone: false,
  strip: const [],
);

/// Every player landed, named, with the road's district under the name.
CityOpeningMarks _marksFor(int players, {String name = 'Name', String? detail, double lit = 0, bool lines = true}) =>
    CityOpeningMarks(
      names: {for (var i = 0; i < players; i++) 'p$i': '$name$i'},
      details: {for (var i = 0; i < players; i++) 'p$i': detail ?? OpeningText.districtName(cityRoadIds[i])},
      landing: {for (var i = 0; i < players; i++) 'p$i': 1.0},
      litProgress: lit,
      leadLines: lines,
    );

Color? _chosen(String id) => id == _chosenId ? _green : null;

CityOverlayPainter _overlayOf(CityScene scene, {CityOpeningMarks? opening, CityColorOf? colorOf}) => CityOverlayPainter(
  layout: CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard),
  scene: scene,
  look: _look(),
  opening: opening,
  colorOf: colorOf,
);

/// One recorded canvas call, with what a test reads of it taken at the time of the call.
typedef _Op = ({String name, ui.Rect bounds, ui.Color? color, ui.PaintingStyle? style, ui.RRect? rrect});

/// A canvas that records the shapes it is asked to draw and counts every other call.
class _Recorder implements ui.Canvas {
  final ops = <_Op>[];
  int other = 0;

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  void _add(String name, ui.Rect bounds, ui.Paint paint, [ui.RRect? rrect]) =>
      ops.add((name: name, bounds: bounds, color: paint.color, style: paint.style, rrect: rrect));

  @override
  void drawPath(ui.Path path, ui.Paint paint) => _add('drawPath', path.getBounds(), paint);

  @override
  void drawOval(ui.Rect rect, ui.Paint paint) => _add('drawOval', rect, paint);

  @override
  void drawCircle(ui.Offset c, double radius, ui.Paint paint) =>
      _add('drawCircle', ui.Rect.fromCircle(center: c, radius: radius), paint);

  @override
  void drawRRect(ui.RRect rrect, ui.Paint paint) => _add('drawRRect', rrect.outerRect, paint, rrect);

  @override
  void drawLine(ui.Offset p1, ui.Offset p2, ui.Paint paint) => _add('drawLine', ui.Rect.fromPoints(p1, p2), paint);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    other++;
    return null;
  }

  Iterable<_Op> named(String name) => ops.where((op) => op.name == name);

  /// The filled shapes of [name] whose rect center lies within [_centreTolerance] of [centre].
  Iterable<_Op> filledAt(String name, ui.Offset centre) =>
      named(name)
          .where((op) => op.style == ui.PaintingStyle.fill && (op.bounds.center - centre).distance <= _centreTolerance);

  int get total => ops.length + other;
}

/// The recorder after [paint] has drawn on it.
_Recorder _record(void Function(ui.Canvas canvas) paint) {
  final recorder = _Recorder();
  paint(recorder);
  return recorder;
}

/// The lit roads of [scene] at [progress], recorded.
_Recorder _lit(CityScene scene, double progress, {CityColorOf? colorOf}) =>
    _record((canvas) => paintCityLitRoads(canvas, _stage(), scene.tokens, progress, colorOf: colorOf));

/// The tags and landing marks around the tokens of [scene], recorded; [onTokens] runs where the tokens are drawn.
_Recorder _around(CityScene scene, CityOpeningMarks? marks, {CityColorOf? colorOf, void Function()? onTokens}) {
  final painter = _overlayOf(scene);
  final recorder = _Recorder();
  paintCityOpening(marks, recorder, _stage(), scene, _look(), colorOf, painter.tokenRadius, () => onTokens?.call());
  return recorder;
}

ui.Offset _foot(CityTokenScene token) => _stage().centreOf(cityRoadCells[token.roadId]![token.tilePosition]);

/// The part of the board around a token a tag must keep off: its head, ring and number badge.
ui.Rect _tokenArea(CityTokenScene token, double headRadius) {
  final head = _foot(token).translate(0, -headRadius * cityHeadRaiseShare);
  final ring = ui.Rect.fromCircle(center: head, radius: headRadius * cityRingRadiusShare);
  return ring.expandToInclude(cityBadgeRect(headCentre: head, headRadius: headRadius));
}

void main() {
  const counts = [1, 4, 8];

  group('name tag geometry on the TV stage', () {
    for (final players in counts) {
      final scene = _startScene(players);
      final headRadius = _overlayOf(scene).tokenRadius;
      final stage = _stage();

      List<({String playerId, ui.Rect rect})> tags(CityOpeningMarks marks) =>
          cityOpeningTags(stage, scene.tokens, marks, headRadius: headRadius);

      for (final (label, marks) in [
        ('district names', _marksFor(players)),
        ('the longest name and district', _marksFor(players, name: _longName, detail: _longDetail)),
      ]) {
        test('$players players, $label: one tag each, all inside the map area', () {
          final found = tags(marks);

          expect(found.map((tag) => tag.playerId), [for (var i = 0; i < players; i++) 'p$i']);
          for (final tag in found) {
            expect(stage.rect.contains(tag.rect.topLeft) && stage.rect.contains(tag.rect.bottomRight), isTrue);
          }
        });

        test('$players players, $label: no tag touches a token head, ring or number badge', () {
          for (final tag in tags(marks)) {
            for (final token in scene.tokens) {
              final area = _tokenArea(token, headRadius);
              expect(tag.rect.overlaps(area), isFalse, reason: '${tag.playerId} tag ${tag.rect} on ${token.playerId}');
            }
          }
        });

        test('$players players, $label: no two tags overlap', () {
          final found = tags(marks);
          for (var a = 0; a < found.length; a++) {
            for (var b = a + 1; b < found.length; b++) {
              expect(found[a].rect.overlaps(found[b].rect), isFalse, reason: '${found[a].rect} and ${found[b].rect}');
            }
          }
        });
      }
    }

    test('a player with no name gets no tag', () {
      final scene = _startScene(4);
      final marks = CityOpeningMarks(names: const {'p1': 'Sam'}, landing: {for (var i = 0; i < 4; i++) 'p$i': 1.0});

      final found = cityOpeningTags(_stage(), scene.tokens, marks, headRadius: 30);

      expect(found.map((tag) => tag.playerId), ['p1']);
    });
  });

  group('the tag colors', () {
    test('a tag is filled with the looked-up color, and a player the lookup does not know keeps the seat color', () {
      final scene = _startScene(4);
      final painter = _overlayOf(scene);
      final recorder = _around(scene, _marksFor(4), colorOf: _chosen);
      final tags = cityOpeningTags(_stage(), scene.tokens, _marksFor(4), headRadius: painter.tokenRadius);

      for (final tag in tags) {
        final seat = int.parse(tag.playerId.substring(1));
        final expected = tag.playerId == _chosenId ? _green : cityPlayerColour(seat);
        final fills = recorder.named('drawRRect').where((op) => op.style == ui.PaintingStyle.fill);
        final onTag = fills.where((op) => op.bounds == tag.rect);

        expect(onTag.map((op) => argb(op.color!)), contains(argb(expected)), reason: tag.playerId);
      }
      expect(recorder.total, isNonZero);
    });

    test('the text on a tag is ink on a light fill and paper on a dark one', () {
      final look = _look();

      expect(cityOpeningTextOn(CityPalette.gold, look), look.colors.ink);
      expect(cityOpeningTextOn(_navy, look), look.colors.paper);
    });
  });

  group('lead lines and landing marks', () {
    test('each landed player has a lead line from the tag to the token, unless the lines are off', () {
      final scene = _startScene(4);

      expect(_around(scene, _marksFor(4)).named('drawLine'), hasLength(4));
      expect(_around(scene, _marksFor(4, lines: false)).named('drawLine'), isEmpty);
    });

    test('a landing ring in the player color lies under every landed token', () {
      final scene = _startScene(4);
      final recorder = _around(scene, _marksFor(4), colorOf: _chosen);

      for (final token in scene.tokens) {
        final expected = token.playerId == _chosenId ? _green : cityPlayerColour(token.seat);
        final rings = recorder.named('drawOval').where((op) => (op.bounds.center - _foot(token)).distance < 1);

        expect(rings.map((op) => argb(op.color!)), contains(argb(expected)), reason: token.playerId);
      }
    });

    test('a player who has not landed has no tag, no line and no ring; the landed ones keep theirs', () {
      final scene = _startScene(4);
      final marks = CityOpeningMarks(
        names: {for (var i = 0; i < 4; i++) 'p$i': 'N$i'},
        landing: const {'p0': 1.0, 'p1': 0.0, 'p2': 1.0},
      );
      final tags = cityOpeningTags(_stage(), scene.tokens, marks, headRadius: 30);
      final recorder = _around(scene, marks);

      expect(tags.map((tag) => tag.playerId), ['p0', 'p2']);
      expect(recorder.named('drawLine'), hasLength(2));
      final p1 = _foot(scene.tokens[1]);
      expect(recorder.named('drawOval').where((op) => (op.bounds.center - p1).distance < 1), isEmpty);
    });

    test('lit roads and landing rings are drawn before the tokens, the lines and tags after them', () {
      final scene = _startScene(4);
      final recorder = _Recorder();
      var litBefore = 0;
      var ringsBefore = 0;
      var linesBefore = 0;
      var tagsBefore = 0;
      paintCityOpening(_marksFor(4, lit: 1), recorder, _stage(), scene, _look(), null, 30, () {
        litBefore = recorder.named('drawPath').length;
        ringsBefore = recorder.named('drawOval').length;
        linesBefore = recorder.named('drawLine').length;
        tagsBefore = recorder.named('drawRRect').length;
      });

      expect(litBefore, greaterThan(0));
      expect(ringsBefore, greaterThan(0));
      expect(linesBefore, 0, reason: 'no lead line before the tokens');
      expect(tagsBefore, 0, reason: 'no tag before the tokens');
      expect(recorder.named('drawRRect').length, greaterThan(0), reason: 'tags after the tokens');
    });
  });

  group('lit roads', () {
    for (final players in [1, 2, 4, 8]) {
      test('$players players: every road tile of every seat is filled in its color', () {
        final scene = _startScene(players);
        final stage = _stage();
        final recorder = _lit(scene, 1, colorOf: _chosen);

        for (final token in scene.tokens) {
          final expected = token.playerId == _chosenId ? _green : cityPlayerColour(token.seat);
          final cells = cityRoadCells[token.roadId]!;
          expect(cells, hasLength(cityRoadTileCount + 1));
          for (final cell in cells) {
            final fills = recorder.filledAt('drawPath', stage.centreOf(cell));
            expect(fills.map((op) => argb(op.color!)), [argb(expected)], reason: '${token.roadId} $cell');
          }
        }
      });

      test('$players players: a corner or lane nobody plays stays dark', () {
        final scene = _startScene(players);
        final stage = _stage();
        final recorder = _lit(scene, 1);

        for (final roadId in cityRoadIds.skip(players)) {
          for (final cell in cityRoadCells[roadId]!) {
            final centre = stage.centreOf(cell);
            final near = recorder.ops.where((op) => (op.bounds.center - centre).distance <= _darkRadius);
            expect(near, isEmpty, reason: '$roadId $cell is dark');
          }
        }
      });
    }

    test('the Plaza gets a gold ring around the fountain', () {
      final recorder = _lit(_startScene(4), 1);
      final fountain = _stage().centreOf(cityPlazaFountainCell);

      final rings = recorder
          .named('drawOval')
          .where((op) => op.style == ui.PaintingStyle.stroke && (op.bounds.center - fountain).distance < 1);

      expect(rings.map((op) => argb(op.color!)), contains(argb(CityPalette.gold)));
    });

    test('at progress 0 nothing is drawn, and at half the fills are fainter than at full', () {
      final scene = _startScene(4);
      final cell = _stage().centreOf(cityRoadCells['cog-hill']![0]);

      expect(_lit(scene, 0).total, 0);
      final half = _lit(scene, 0.5).filledAt('drawPath', cell).single.color!;
      final full = _lit(scene, 1).filledAt('drawPath', cell).single.color!;
      expect(half.a, lessThan(full.a));
      expect(half.a, greaterThan(0));
    });

    test('chevrons point each road toward the Plaza: one stroked chevron per tile of the road', () {
      final scene = _startScene(1);
      final strokes = _lit(scene, 1).named('drawPath').where((op) => op.style == ui.PaintingStyle.stroke);

      expect(strokes, hasLength(cityRoadTileCount + 1));
    });
  });

  group('the overlay painter with opening marks', () {
    test('with no opening marks it paints exactly as before: the same calls, and none from the opening', () {
      final scene = _startScene(4);
      final plain = _record((canvas) => _overlayOf(scene).paint(canvas, tvSize));
      final marked = _record((canvas) => _overlayOf(scene, opening: const CityOpeningMarks()).paint(canvas, tvSize));
      final lit = _record(
        (canvas) => _overlayOf(scene, opening: const CityOpeningMarks(litProgress: 0.5)).paint(canvas, tvSize),
      );

      expect(plain.total, greaterThan(0));
      expect(marked.total, plain.total, reason: 'marks that show nothing add nothing');
      expect(lit.total, greaterThan(plain.total));
    });

    test('shouldRepaint follows the opening marks by value', () {
      final scene = _startScene(4);
      final layout = CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);
      final look = _look();
      CityOverlayPainter of(CityOpeningMarks? marks) =>
          CityOverlayPainter(layout: layout, scene: scene, look: look, opening: marks);

      expect(of(null).shouldRepaint(of(null)), isFalse);
      expect(of(_marksFor(4)).shouldRepaint(of(_marksFor(4))), isFalse);
      expect(of(_marksFor(4)).shouldRepaint(of(_marksFor(4, lit: 0.5))), isTrue);
      expect(of(_marksFor(4)).shouldRepaint(of(_marksFor(4, name: 'Other'))), isTrue);
      expect(of(null).shouldRepaint(of(_marksFor(4))), isTrue);
      expect(of(_marksFor(4)).shouldRepaint(of(null)), isTrue);
    });
  });

  group('CityMapView', () {
    final snapshot = CitySnapshot(
      board: boardFor(2),
      rules: CityRules.standard,
      tilesBuilt: const {},
      tokens: const [],
      bolts: null,
      hasRoadworks: false,
    );

    Future<CityOverlayPainter> pumpView(WidgetTester tester, {CityOpeningMarks? opening}) async {
      await pumpHostLook(
        tester,
        HostLook.tv,
        screen: CityMapView(snapshot: snapshot, opening: opening),
        size: tvSize,
      );
      final board = tester
          .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
          .map((paint) => paint.painter)
          .whereType<CityPainter>()
          .first;
      await untilBuilt(tester, board.cache, tvSize, () {});
      await tester.pump();
      return tester
          .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
          .map((paint) => paint.painter)
          .whereType<CityOverlayPainter>()
          .first;
    }

    testWidgets('passes the opening marks to the overlay, and null leaves today\'s map', (tester) async {
      const marks = CityOpeningMarks(litProgress: 0.25);

      expect((await pumpView(tester, opening: marks)).opening, same(marks));
      expect((await pumpView(tester)).opening, isNull);
    });
  });
}
