/// The props of the city map (M17 map3 p2): the four coloured corner districts, each a 2x2 block of houses
/// with a lamp at the board's outer corner, and the eighteen seeded trees on the open ground.
///
/// Each painter takes the [CityStage] it is laid out on and draws in screen pixels through its projection, so
/// the same props sit on the TV and on every phone. Nothing here paints the roads, the Plaza or the tokens.
library;

import 'dart:ui' show Canvas, Color, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';

/// Tiles along each side of a district's block of houses.
const _blockTiles = 2;

/// The share of a district's colour mixed to black for the ground slab under its houses.
const _groundDarkenShare = 0.62;

/// The share of a district's colour mixed to white for a house's walls, and for its roof.
const _wallLightenShare = 0.2;
const _roofLightenShare = 0.45;

/// The share of a district's colour mixed to black for the roof band along the top of each wall.
const _roofBandDarkenShare = 0.1;

/// How much of a house's height the roof band takes, from its top down.
const _roofBandShare = 0.2;

/// Each house's height in tile widths, in the order of [_houseOffsets]; the list is scaled by [_houseScale].
const _houseHeightsTw = [0.5, 0.38, 0.62, 0.5];
const _houseScale = 0.6;

/// The top-left tile of each house in a block, back to front: the back house first, the front one last.
const _houseOffsets = [(dx: 0, dy: 0), (dx: 1, dy: 0), (dx: 0, dy: 1), (dx: 1, dy: 1)];

/// The gold window slits on each house's right wall: their centres across the wall, the slit's half width
/// across it, and the band of the wall's height they fill, from bottom to top.
const _slitCentres = [0.3, 0.7];
const _slitHalfWidth = 0.08;
const _slitBottomShare = 0.35;
const _slitTopShare = 0.65;

/// The lamp's geometry: the pole height in tiles, the pole width and the disc radius in design units. The pole
/// is half a tile, so the disc clears the district name pills on the TV and tablet; a taller pole runs into them.
const cityLampSpec = (heightTiles: 0.5, poleUnits: 6.0, discUnits: 14.0);

/// The gold centre of the lamp's disc, in design units.
const _lampCentreUnits = 6.0;

/// The width of every outline on the props, in design units (the ink line of the map).
const _outlineUnits = 1.4;

/// The trees: how many, the fixed seed of their placement, and the trunk and crown sizes in design units.
const _treeCount = 18;
const _treeSeed = 20260614;
const _treeTrunkHeightTiles = 0.45;
const _treeTrunkUnits = 4.0;
const _crownRadiusUnits = 12.0;
const _glintRadiusUnits = 3.0;
const _glintOffsetUnits = 4.0;

/// The linear congruential generator the tree placement uses: a fixed multiplier, increment and modulus (2^31),
/// so the same seed gives the same trees on every run. The high bits are read, the low bits of a power-of-two
/// modulus repeat too often.
const _lcgMultiplier = 1103515245;
const _lcgIncrement = 12345;
const _lcgMask = 0x7fffffff;
const _lcgHighBitShift = 8;

/// The row reads the bits 16 up, above the column's 8: the two come from different bits of the same state,
/// so a row is not a copy of its column.
const _lcgRowShift = 16;

/// The open 5x5 centre the trees keep off, on tile indices [_centreFirst] to [_centreLast].
const _centreFirst = 4;
const _centreLast = 8;

/// A 2x2 district block's tiles, as cells.
Iterable<CityCell> _blockCells(CityCell block) sync* {
  for (var dy = 0; dy < _blockTiles; dy++) {
    for (var dx = 0; dx < _blockTiles; dx++) {
      yield (gx: block.gx + dx, gy: block.gy + dy);
    }
  }
}

/// One house's height in tile widths and its district colour, so a house takes one style, not two arguments.
typedef _HouseStyle = ({double heightTiles, Color colour});

/// Paints the district at [cornerId]: its ground slab, its four houses back to front, and its lamp at the
/// board's outer corner. Throws an [ArgumentError] for a corner that is not a district.
void paintCityDistrict(Canvas canvas, CityStage stage, String cornerId, ToyLook look) {
  final block = cityDistrictBlocks[cornerId];
  if (block == null) throw ArgumentError.value(cornerId, 'cornerId', 'is not a district corner');
  final colour = CityPalette.districtColour(cornerId);
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _outlineUnits * stage.unit
    ..strokeJoin = StrokeJoin.round
    ..color = look.colors.ink;
  final ground = _blockPath(stage, block, _blockTiles.toDouble(), 0);
  _fillOutlined(canvas, ground, cityDarken(colour, _groundDarkenShare), outline);
  for (var i = 0; i < _houseOffsets.length; i++) {
    final house = (gx: block.gx + _houseOffsets[i].dx, gy: block.gy + _houseOffsets[i].dy);
    _paintHouse(canvas, stage, house, (heightTiles: _houseHeightsTw[i] * _houseScale, colour: colour), outline);
  }
  _paintLamp(canvas, stage, block, look, outline);
}

/// One house on [cell], [heightTiles] tall: its two visible walls, the roof band under its top, the top,
/// and the gold window slits on the right wall. The walls and bands are drawn before the top, so the top
/// sits on them.
void _paintHouse(Canvas canvas, CityStage stage, CityCell cell, _HouseStyle style, Paint outline) {
  final (:heightTiles, :colour) = style;
  final gx = cell.gx.toDouble();
  final gy = cell.gy.toDouble();
  final wall = cityLighten(colour, _wallLightenShare);
  final band = cityDarken(colour, _roofBandDarkenShare);
  final bandBottom = heightTiles * (1 - _roofBandShare);
  final rightEdge = ((gx + 1, gy), (gx + 1, gy + 1));
  final leftEdge = ((gx, gy + 1), (gx + 1, gy + 1));
  _fillOutlined(canvas, _wallPath(stage, rightEdge, 0, heightTiles), wall, outline);
  _paintSlits(canvas, stage, rightEdge, heightTiles);
  _fillOutlined(canvas, _wallPath(stage, leftEdge, 0, heightTiles), wall, outline);
  _fillOutlined(canvas, _wallPath(stage, rightEdge, bandBottom, heightTiles), band, outline);
  _fillOutlined(canvas, _wallPath(stage, leftEdge, bandBottom, heightTiles), band, outline);
  _fillOutlined(canvas, _blockPath(stage, cell, 1, heightTiles), cityLighten(colour, _roofLightenShare), outline);
}

/// The gold window slits on the right wall of a house: two narrow bands across [edge], filling the middle
/// of its height. They are filled with no outline, so they read as openings in the wall.
void _paintSlits(Canvas canvas, CityStage stage, ((double, double), (double, double)) edge, double heightTiles) {
  final fill = Paint()..color = CityPalette.gold;
  final (a, b) = edge;
  for (final centre in _slitCentres) {
    final (uStart, uEnd) = (centre - _slitHalfWidth, centre + _slitHalfWidth);
    final bottom = heightTiles * _slitBottomShare;
    final top = heightTiles * _slitTopShare;
    final path = _polygon([
      _along(stage, a, b, uStart, bottom),
      _along(stage, a, b, uEnd, bottom),
      _along(stage, a, b, uEnd, top),
      _along(stage, a, b, uStart, top),
    ]);
    canvas.drawPath(path, fill);
  }
}

/// The point [share] of the way from [a] to [b] on a wall, [heightTiles] up.
Offset _along(CityStage stage, (double, double) a, (double, double) b, double share, double heightTiles) {
  final gx = a.$1 + (b.$1 - a.$1) * share;
  final gy = a.$2 + (b.$2 - a.$2) * share;
  return stage.project(gx, gy, heightTiles);
}

/// The lamp at the board's outer corner of [block]: an ink pole on the ground corner, a paper disc on top
/// with a gold centre. The outer corner is the block's corner that lies on the board's edge.
void _paintLamp(Canvas canvas, CityStage stage, CityCell block, ToyLook look, Paint outline) {
  final cornerGx = block.gx == 0 ? 0.0 : block.gx + _blockTiles.toDouble();
  final cornerGy = block.gy == 0 ? 0.0 : block.gy + _blockTiles.toDouble();
  final base = stage.project(cornerGx, cornerGy);
  final top = stage.project(cornerGx, cornerGy, cityLampSpec.heightTiles);
  final pole = Paint()
    ..color = look.colors.ink
    ..strokeWidth = cityLampSpec.poleUnits * stage.unit
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(base, top, pole);
  final disc = Path()..addOval(Rect.fromCircle(center: top, radius: cityLampSpec.discUnits * stage.unit));
  _fillOutlined(canvas, disc, CityPalette.paper, outline);
  canvas.drawCircle(top, _lampCentreUnits * stage.unit, Paint()..color = CityPalette.gold);
}

/// The square of [sizeTiles] from [cell]'s top-left tile, [heightTiles] up, as a path on the screen.
Path _blockPath(CityStage stage, CityCell cell, double sizeTiles, double heightTiles) {
  final gx = cell.gx.toDouble();
  final gy = cell.gy.toDouble();
  return _polygon([
    stage.project(gx, gy, heightTiles),
    stage.project(gx + sizeTiles, gy, heightTiles),
    stage.project(gx + sizeTiles, gy + sizeTiles, heightTiles),
    stage.project(gx, gy + sizeTiles, heightTiles),
  ]);
}

/// The wall along [edge] between [lowTiles] and [highTiles] up, as a path on the screen.
Path _wallPath(CityStage stage, ((double, double), (double, double)) edge, double lowTiles, double highTiles) {
  final (a, b) = edge;
  return _polygon([
    stage.project(a.$1, a.$2, lowTiles),
    stage.project(b.$1, b.$2, lowTiles),
    stage.project(b.$1, b.$2, highTiles),
    stage.project(a.$1, a.$2, highTiles),
  ]);
}

/// A closed path through [points], in order.
Path _polygon(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  return path..close();
}

/// Fills [path] with [colour] and then outlines it in [outline].
void _fillOutlined(Canvas canvas, Path path, Color colour, Paint outline) {
  canvas.drawPath(path, Paint()..color = colour);
  canvas.drawPath(path, outline);
}

/// Paints one tree on [cell]: an ink trunk up to the crown, the good-green crown with its outline, and a
/// white glint on its upper left so it reads as a round crown.
void paintCityTree(Canvas canvas, CityStage stage, CityCell cell, ToyLook look) {
  final base = stage.centreOf(cell);
  final crown = stage.project(cell.gx + 0.5, cell.gy + 0.5, _treeTrunkHeightTiles);
  final unit = stage.unit;
  canvas.drawLine(
    base,
    crown,
    Paint()
      ..color = look.colors.ink
      ..strokeWidth = _treeTrunkUnits * unit
      ..strokeCap = StrokeCap.round,
  );
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _outlineUnits * unit
    ..strokeJoin = StrokeJoin.round
    ..color = look.colors.ink;
  _fillOutlined(
    canvas,
    Path()..addOval(Rect.fromCircle(center: crown, radius: _crownRadiusUnits * unit)),
    CityPalette.good,
    outline,
  );
  final glint = Offset(crown.dx - _glintOffsetUnits * unit, crown.dy - _glintOffsetUnits * unit);
  canvas.drawCircle(glint, _glintRadiusUnits * unit, Paint()..color = CityPalette.paper);
}

/// The 18 tree cells, the same on every call: a fixed-seed generator picks cells across the board, skipping
/// every road and lane tile, every district block and the open 5x5 centre, until there are 18. The result is
/// sorted back to front by gx + gy, so a painter that draws the list in order stacks them correctly.
List<CityCell> cityTreeCells() {
  final taken = <CityCell>{
    for (final road in cityRoadCells.values) ...road,
    for (final block in cityDistrictBlocks.values) ..._blockCells(block),
  };
  var state = _treeSeed;
  final cells = <CityCell>[];
  while (cells.length < _treeCount) {
    state = (state * _lcgMultiplier + _lcgIncrement) & _lcgMask;
    final cell = (gx: (state >> _lcgHighBitShift) % cityGridSide, gy: (state >> _lcgRowShift) % cityGridSide);
    final inCentre =
        cell.gx >= _centreFirst && cell.gx <= _centreLast && cell.gy >= _centreFirst && cell.gy <= _centreLast;
    if (taken.contains(cell) || inCentre || cells.contains(cell)) continue;
    cells.add(cell);
  }
  cells.sort((a, b) {
    final depth = (a.gx + a.gy).compareTo(b.gx + b.gy);
    return depth != 0 ? depth : a.gx.compareTo(b.gx);
  });
  return List.unmodifiable(cells);
}
