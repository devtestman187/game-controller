import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show cityLifeProvider;
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_map_view.dart';
import 'package:party_host/src/city/art/city_painter.dart';
import 'package:party_host/src/city/art/city_scene.dart';
import 'package:party_host/src/city/city_demo_snapshot.dart';

import '../../support/all_looks.dart';
import 'city_art_support.dart';

/// Pixel reads on a rendered dense 8-player board, shared by the look tests and the baseline probe.
///
/// The probe in build/probe renders the same board with the m17 paint (the commit before the map redesign) and prints the
/// same numbers; this file touches only the public map view, so it compiles against both.

const lookSize = Size(960, 540);
final _boundaryKey = GlobalKey();

/// The eight players: p0, p1 and p2 all wear Blue (colour slot 1), then Orange, Purple, Teal, Pink, Yellow.
const lookColourSlots = <int>[1, 1, 1, 2, 3, 4, 5, 6];

/// Tiles built per seat (seats 0 to 7): several each, and some roads long enough to light their second lamp.
const lookBuilt = <int, int>{0: 5, 1: 3, 2: 2, 3: 5, 4: 3, 5: 4, 6: 5, 7: 2};

/// The dense board: eight seated roads, three of them on one colour, several built tiles each.
CitySnapshot denseLookSnapshot() =>
    cityDemoSnapshot(builtPerRoad: lookBuilt, lobbyPlayerIds: [for (var i = 0; i < 8; i++) 'p$i']);

/// The colour slot (1 to 6) a dense-board player wears.
int? denseLookSlotOf(String playerId) => lookColourSlots[int.parse(playerId.substring(1))];

/// Builds the map under test for a snapshot and the daylight flag.
typedef LookMapBuilder = Widget Function(CitySnapshot snapshot, bool daylight);

/// A rendered frame: RGBA bytes of a [width] by [height] image.
class LookImage {
  LookImage(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;

  /// The colour at [p] as (r, g, b) bytes.
  (int, int, int) at(Offset p) {
    final x = p.dx.round().clamp(0, width - 1);
    final y = p.dy.round().clamp(0, height - 1);
    final i = (y * width + x) * 4;
    return (rgba[i], rgba[i + 1], rgba[i + 2]);
  }

  /// The mean colour of the (2 radius + 1) square around [p]: a box blur.
  (double, double, double) blurredAt(Offset p, {int radius = 5}) {
    var r = 0, g = 0, b = 0, n = 0;
    for (var dy = -radius; dy <= radius; dy++) {
      for (var dx = -radius; dx <= radius; dx++) {
        final c = at(p + Offset(dx.toDouble(), dy.toDouble()));
        r += c.$1;
        g += c.$2;
        b += c.$3;
        n++;
      }
    }
    return (r / n, g / n, b / n);
  }
}

/// Renders the dense board with the map from [build] and returns the settled frame.
Future<LookImage> renderLook(WidgetTester tester, LookMapBuilder build, {bool daylight = false}) async {
  final snapshot = denseLookSnapshot();
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpHostLook(
    tester,
    HostLook.tv,
    overrides: [cityLifeProvider.overrideWithValue(false)],
    screen: Center(
      child: RepaintBoundary(
        key: _boundaryKey,
        child: SizedBox.fromSize(size: lookSize, child: build(snapshot, daylight)),
      ),
    ),
  );
  tester.view.physicalSize = lookSize;
  tester.view.devicePixelRatio = 1.0;
  tester.element(find.byType(CityMapView)).markNeedsBuild();
  await tester.pump();
  final painter = tester
      .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
      .map((paint) => paint.painter)
      .whereType<CityPainter>()
      .first;
  await untilBuilt(tester, painter.cache, lookSize, () {});
  // Glow decodes, the bake and the 0.3 s crossfade land in real time; stop once two frames in a row agree.
  Uint8List? last;
  var steady = 0;
  late LookImage image;
  for (var i = 0; i < 60; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
    await tester.pump(const Duration(milliseconds: 50));
    image = await _capture(tester);
    if (last != null && _same(last, image.rgba)) {
      if (++steady >= 4) return image;
    } else {
      steady = 0;
    }
    last = image.rgba;
  }
  return image;
}

bool _same(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

Future<LookImage> _capture(WidgetTester tester) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final result = await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData())!;
    return LookImage(Uint8List.fromList(data.buffer.asUint8List()), image.width, image.height);
  });
  return result!;
}

CityStage lookStage() {
  final snapshot = denseLookSnapshot();
  return CityLayout.compute(size: lookSize, board: snapshot.board, rules: snapshot.rules).stage;
}

/// An [n] by [n] lattice of points inside [cell]'s diamond. [skipCentre] leaves out the middle (the owner stud).
List<Offset> cellPoints(CityStage stage, CityCell cell, {int n = 8, bool skipCentre = false}) {
  final points = <Offset>[];
  for (var i = 0; i < n; i++) {
    for (var j = 0; j < n; j++) {
      final u = (i + 0.5) / n;
      final v = (j + 0.5) / n;
      if (skipCentre && (u - 0.5).abs() < 0.2 && (v - 0.5).abs() < 0.2) continue;
      points.add(stage.project(cell.gx + u, cell.gy + v));
    }
  }
  return points;
}

/// The built tiles of the road at [seat], as grid cells.
List<CityCell> builtCells(int seat) =>
    cityRoadCells[cityRoadIds[seat]]!.take(math.min(lookBuilt[seat] ?? 0, 5)).toList();

/// The mean 5 px blurred colour over the built tiles of the road at [seat].
(double, double, double) roadMean(LookImage img, CityStage stage, int seat) {
  var r = 0.0, g = 0.0, b = 0.0, n = 0;
  for (final cell in builtCells(seat)) {
    for (final p in cellPoints(stage, cell, n: 5, skipCentre: true)) {
      final c = img.blurredAt(p);
      r += c.$1;
      g += c.$2;
      b += c.$3;
      n++;
    }
  }
  return (r / n, g / n, b / n);
}

double luma((double, double, double) c) => 0.299 * c.$1 + 0.587 * c.$2 + 0.114 * c.$3;

/// The mean absolute RGB difference of two colours, 0 to 255.
double rgbDistance((double, double, double) a, (double, double, double) b) =>
    ((a.$1 - b.$1).abs() + (a.$2 - b.$2).abs() + (a.$3 - b.$3).abs()) / 3;

/// Every cell of the 13 by 13 board.
List<CityCell> allCells() => [
  for (var gx = 0; gx < cityGridSide; gx++)
    for (var gy = 0; gy < cityGridSide; gy++) (gx: gx, gy: gy),
];

bool isHot((int, int, int) c) => c.$1 > 230 && c.$2 > 230 && c.$3 > 230;

/// The share (0 to 1) of board points whose every channel is above 230.
double hotShare(LookImage img, CityStage stage) {
  var hot = 0, n = 0;
  for (final cell in allCells()) {
    for (final p in cellPoints(stage, cell, n: 6)) {
      n++;
      if (isHot(img.at(p))) hot++;
    }
  }
  return hot / n;
}

/// The worst share of hot points in any 2 by 2 tile window of the board.
double worstWindowShare(LookImage img, CityStage stage) {
  final hot = <CityCell, int>{};
  const per = 36;
  for (final cell in allCells()) {
    hot[cell] = cellPoints(stage, cell, n: 6).where((p) => isHot(img.at(p))).length;
  }
  var worst = 0.0;
  for (var gx = 0; gx < cityGridSide - 1; gx++) {
    for (var gy = 0; gy < cityGridSide - 1; gy++) {
      final sum =
          hot[(gx: gx, gy: gy)]! +
          hot[(gx: gx + 1, gy: gy)]! +
          hot[(gx: gx, gy: gy + 1)]! +
          hot[(gx: gx + 1, gy: gy + 1)]!;
      worst = math.max(worst, sum / (4 * per));
    }
  }
  return worst;
}

/// The mean value (largest channel, 0 to 1) over the built road tiles of every seat, away from the studs.
double builtRoadValue(LookImage img, CityStage stage) {
  var sum = 0.0, n = 0;
  for (var seat = 0; seat < 8; seat++) {
    for (final cell in builtCells(seat)) {
      for (final p in cellPoints(stage, cell, n: 5, skipCentre: true)) {
        final c = img.at(p);
        sum += math.max(c.$1, math.max(c.$2, c.$3)) / 255;
        n++;
      }
    }
  }
  return sum / n;
}

/// The largest per-channel mean (0 to 255) over the built tiles of any one road.
double builtRoadChannelMax(LookImage img, CityStage stage) {
  var worst = 0.0;
  for (var seat = 0; seat < 8; seat++) {
    final m = roadMean(img, stage, seat);
    worst = math.max(worst, math.max(m.$1, math.max(m.$2, m.$3)));
  }
  return worst;
}

/// The pale surfaces: road tiles that are not built, and the Plaza.
List<CityCell> paleCells() {
  final cells = <CityCell>[];
  for (var seat = 0; seat < 8; seat++) {
    final built = math.min(lookBuilt[seat] ?? 0, 5);
    final road = cityRoadCells[cityRoadIds[seat]]!;
    cells.addAll(road.take(5).skip(built));
  }
  for (final cell in allCells()) {
    if (isCityPlazaCell(cell)) cells.add(cell);
  }
  return cells;
}

/// The mean value (largest channel, 0 to 1) over the pale surfaces.
double paleValue(LookImage img, CityStage stage) {
  var sum = 0.0, n = 0;
  for (final cell in paleCells()) {
    for (final p in cellPoints(stage, cell, n: 5, skipCentre: true)) {
      final c = img.at(p);
      sum += math.max(c.$1, math.max(c.$2, c.$3)) / 255;
      n++;
    }
  }
  return sum / n;
}
