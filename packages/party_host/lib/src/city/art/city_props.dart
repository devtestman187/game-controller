/// The props of the city map (M17 map3 p2): the four coloured corner districts, each a 2x2 block of houses,
/// and the eighteen seeded trees on the open ground (the trees themselves are drawn by the life layer, which
/// sways them; see city_life_plants.dart).
///
/// Each painter takes the [CityStage] it is laid out on and draws in screen pixels through its projection, so
/// the same props sit on the TV and on every phone. Nothing here paints the roads, the Plaza or the tokens.
library;

import 'dart:ui' show Canvas, Color, FilterQuality, Offset, Paint, PaintingStyle, Path, Rect, StrokeCap, StrokeJoin;

import 'package:toy_look/toy_look.dart';

import 'city_grid.dart';
import 'city_house_sprites.dart';
import 'city_shadows.dart';

/// Tiles along each side of a district's block of houses.
const _blockTiles = 2;

/// The share of a district's colour mixed to black for the ground slab under its houses.
const _groundDarkenShare = 0.62;

/// The share of a district's colour mixed to white for a house's walls.
const _wallLightenShare = 0.2;

/// The share of a district's colour mixed to white for a house's roof top.
const _roofLightenShare = 0.45;

/// The share of a district's colour mixed to black for the roof band along the top of each wall.
const _roofBandDarkenShare = 0.1;

/// By night (map redesign 4e) the walls lean from the district colour toward [_nightWallTarget] by [_nightWallShare],
/// the roof top is the district colour darkened by [_nightRoofDarkenShare], the roof band by [_nightBandDarkenShare],
/// and each window's trim is the gold darkened by [_nightTrimDarkenShare]: a warm frame, not white.
const _nightWallTarget = Color(0xFF5A4E7A);
const _nightWallShare = 0.45;
const _nightRoofDarkenShare = 0.25;
const _nightBandDarkenShare = 0.35;
const _nightTrimDarkenShare = 0.3;

/// The white trim round each window slit: how far it reaches past the slit, along the wall and up and down it,
/// as shares of the wall's length and of the house's height.
const _trimColour = Color(0xFFFFFFFF);
const _trimAlongShare = 0.06;
const _trimHeightShare = 0.1;

/// How much of a house's height the roof band takes, from its top down.
const _roofBandShare = 0.2;

/// Each house's height in tile widths, in the order of [_houseOffsets]; the list is scaled by [_houseScale].
const _houseHeightsTw = [0.5, 0.38, 0.62, 0.5];
const _houseScale = 0.6;

/// The top-left tile of each house in a block, back to front: the back house first, the front one last.
const _houseOffsets = [(dx: 0, dy: 0), (dx: 1, dy: 0), (dx: 0, dy: 1), (dx: 1, dy: 1)];

/// The height in tiles of the house at [cell], a tile of a district whose block starts at [block], as the map draws
/// it. A cell outside the 2x2 block has no house: its height is 0.
double cityHouseHeightTiles(CityCell block, CityCell cell) {
  for (var i = 0; i < _houseOffsets.length; i++) {
    if (cell.gx == block.gx + _houseOffsets[i].dx && cell.gy == block.gy + _houseOffsets[i].dy) {
      return _houseHeightsTw[i] * _houseScale;
    }
  }
  return 0;
}

/// The gold window slits on each house's right wall: their centres across the wall, the slit's half width
/// across it, and the band of the wall's height they fill, from bottom to top.
const _slitCentres = [0.3, 0.7];
const _slitHalfWidth = 0.08;
const _slitBottomShare = 0.35;
const _slitTopShare = 0.65;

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

/// The tree's crown radius in design units and the crown's height above the ground in tile widths, for the life
/// layer that sways the crown (city_life_plants.dart).
const cityTreeCrownRadiusUnits = _crownRadiusUnits;
const cityTreeCrownHeightTiles = _treeTrunkHeightTiles;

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

/// Paints the district at [cornerId]: its ground slab and its four houses back to front. The street lamps are in
/// the life layer (city_life_lamps.dart). Throws an [ArgumentError] for a corner that is not a district.
///
/// By [daylight] the houses cast their violet shadows on the ground first (map redesign 4d1); [shadows] false leaves them
/// out, so a test can tell the shadows from the rest.
void paintCityDistrict(
  Canvas canvas,
  CityStage stage,
  String cornerId,
  ToyLook look, {
  bool daylight = false,
  bool shadows = true,
  bool houses = true,
  CityHouseSprites? houseSprites,
}) {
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
  if (daylight && shadows) {
    final shadow = Path();
    for (var i = 0; i < _houseOffsets.length; i++) {
      final house = (gx: block.gx + _houseOffsets[i].dx, gy: block.gy + _houseOffsets[i].dy);
      shadow.addPath(cityBoxShadow(stage, house, _houseHeightsTw[i] * _houseScale), Offset.zero);
    }
    paintCityShadow(canvas, stage, shadow);
  }
  if (!houses) return;
  for (var i = 0; i < _houseOffsets.length; i++) {
    paintCityDistrictSlot(canvas, stage, cornerId, i, look, daylight: daylight, houseSprites: houseSprites);
  }
}

/// Paints the house with height index [index] of the district at [cornerId] where it stands: from [houseSprites] when
/// they hold it, else the painted house. The ground slab is not drawn.
void paintCityDistrictSlot(
  Canvas canvas,
  CityStage stage,
  String cornerId,
  int index,
  ToyLook look, {
  required bool daylight,
  CityHouseSprites? houseSprites,
}) {
  final block = cityDistrictBlocks[cornerId];
  if (block == null) throw ArgumentError.value(cornerId, 'cornerId', 'is not a district corner');
  final drawn = houseSprites == null
      ? null
      : cityDistrictHouseSprite(stage, cornerId, index, houseSprites, daylight: daylight);
  if (drawn != null) {
    final sprite = drawn.sprite;
    final src = Rect.fromLTWH(0, 0, sprite.image.width.toDouble(), sprite.image.height.toDouble());
    canvas.drawImageRect(sprite.image, src, drawn.dst, Paint()..filterQuality = FilterQuality.medium);
    return;
  }
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _outlineUnits * stage.unit
    ..strokeJoin = StrokeJoin.round
    ..color = look.colors.ink;
  _paintHouse(
    canvas,
    stage,
    (gx: block.gx + _houseOffsets[index].dx, gy: block.gy + _houseOffsets[index].dy),
    (heightTiles: _houseHeightsTw[index] * _houseScale, colour: CityPalette.districtColour(cornerId)),
    outline,
    daylight: daylight,
  );
}

/// How far back a house stands, as gx + gy of the middle of its tile: the sort key that puts it among the props.
double cityDistrictHouseDepth(String cornerId, int index) {
  final block = cityDistrictBlocks[cornerId]!;
  return block.gx + _houseOffsets[index].dx + block.gy + _houseOffsets[index].dy + 1.0;
}

/// How many houses a district block has (the height indices 0 to this minus one).
const cityHousesPerDistrict = 4;

/// The image and the screen rect of the house with height index [index] in district [cornerId] on [stage], from the day
/// set ([daylight]) or the night set of [sprites]; null when the set has none (the painter draws that house). The one place
/// the rect is worked out: the static layer draws the house there, and the night tint is cut out at the same rect.
({CityHouseSprite sprite, Rect dst})? cityDistrictHouseSprite(
  CityStage stage,
  String cornerId,
  int index,
  CityHouseSprites sprites, {
  required bool daylight,
}) {
  final block = cityDistrictBlocks[cornerId];
  final sprite = sprites.spriteFor(cornerId, index, daylight: daylight);
  if (block == null || sprite == null) return null;
  final house = (gx: block.gx + _houseOffsets[index].dx, gy: block.gy + _houseOffsets[index].dy);
  return (sprite: sprite, dst: sprites.destinationFor(sprite, stage, house));
}

/// Paints the house with height index [index] of the district at [cornerId] alone, on [cell], as the map draws it
/// (no shadow, no ground). The Blender spike records these as placeholder sprites.
void paintCityDistrictHouse(
  Canvas canvas,
  CityStage stage,
  String cornerId,
  int index,
  CityCell cell,
  ToyLook look, {
  required bool daylight,
}) {
  final outline = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _outlineUnits * stage.unit
    ..strokeJoin = StrokeJoin.round
    ..color = look.colors.ink;
  _paintHouse(
    canvas,
    stage,
    cell,
    (heightTiles: _houseHeightsTw[index] * _houseScale, colour: CityPalette.districtColour(cornerId)),
    outline,
    daylight: daylight,
  );
}

/// One house on [cell], [heightTiles] tall: its two visible walls, the roof band under its top, the top,
/// and the gold window slits on the right wall. The walls and bands are drawn before the top, so the top
/// sits on them. By [daylight] false the walls, roof and trim take the night colours (map redesign 4e).
void _paintHouse(
  Canvas canvas,
  CityStage stage,
  CityCell cell,
  _HouseStyle style,
  Paint outline, {
  required bool daylight,
}) {
  final (:heightTiles, :colour) = style;
  final gx = cell.gx.toDouble();
  final gy = cell.gy.toDouble();
  final wall = daylight
      ? cityLighten(colour, _wallLightenShare)
      : Color.lerp(colour, _nightWallTarget, _nightWallShare)!;
  final band = cityDarken(colour, daylight ? _roofBandDarkenShare : _nightBandDarkenShare);
  final roofTop = daylight ? cityLighten(colour, _roofLightenShare) : cityDarken(colour, _nightRoofDarkenShare);
  final bandBottom = heightTiles * (1 - _roofBandShare);
  final rightEdge = ((gx + 1, gy), (gx + 1, gy + 1));
  final leftEdge = ((gx, gy + 1), (gx + 1, gy + 1));
  _fillOutlined(canvas, _wallPath(stage, rightEdge, 0, heightTiles), wall, outline);
  _paintSlits(canvas, stage, rightEdge, heightTiles, daylight: daylight);
  _fillOutlined(canvas, _wallPath(stage, leftEdge, 0, heightTiles), wall, outline);
  _fillOutlined(canvas, _wallPath(stage, rightEdge, bandBottom, heightTiles), band, outline);
  _fillOutlined(canvas, _wallPath(stage, leftEdge, bandBottom, heightTiles), band, outline);
  _fillOutlined(canvas, _blockPath(stage, cell, 1, heightTiles), roofTop, outline);
}

/// The gold window slits on the right wall of a house: two narrow bands across [edge], filling the middle
/// of its height. Each has a white trim round it, drawn first, so the slit reads as a lit window in a white frame.
/// They are filled with no outline, so they read as openings in the wall.
void _paintSlits(
  Canvas canvas,
  CityStage stage,
  ((double, double), (double, double)) edge,
  double heightTiles, {
  required bool daylight,
}) {
  final fill = Paint()..color = CityPalette.gold;
  final trim = Paint()..color = daylight ? _trimColour : cityDarken(CityPalette.gold, _nightTrimDarkenShare);
  final (a, b) = edge;
  for (final centre in _slitCentres) {
    canvas.drawPath(
      _slitPath(stage, a, b, centre, heightTiles, _slitHalfWidth + _trimAlongShare, _trimHeightShare),
      trim,
    );
    canvas.drawPath(_slitPath(stage, a, b, centre, heightTiles, _slitHalfWidth, 0), fill);
  }
}

/// A slit's quadrilateral on [edge]: [centre] across the wall, [halfWidth] either side of it, and the band of the
/// house's height from [_slitBottomShare] to [_slitTopShare], grown by [grow] of the height at both ends.
Path _slitPath(
  CityStage stage,
  (double, double) a,
  (double, double) b,
  double centre,
  double heightTiles,
  double halfWidth,
  double grow,
) {
  final (uStart, uEnd) = (centre - halfWidth, centre + halfWidth);
  final bottom = heightTiles * (_slitBottomShare - grow);
  final top = heightTiles * (_slitTopShare + grow);
  return _polygon([
    _along(stage, a, b, uStart, bottom),
    _along(stage, a, b, uEnd, bottom),
    _along(stage, a, b, uEnd, top),
    _along(stage, a, b, uStart, top),
  ]);
}

/// The point [share] of the way from [a] to [b] on a wall, [heightTiles] up.
Offset _along(CityStage stage, (double, double) a, (double, double) b, double share, double heightTiles) {
  final gx = a.$1 + (b.$1 - a.$1) * share;
  final gy = a.$2 + (b.$2 - a.$2) * share;
  return stage.project(gx, gy, heightTiles);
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
/// white glint on its upper left so it reads as a round crown. [crownShift] moves the crown and its glint on the
/// screen (the life layer's sway); the trunk stays where it is, and a zero shift draws the tree at rest.
void paintCityTree(Canvas canvas, CityStage stage, CityCell cell, ToyLook look, {Offset crownShift = Offset.zero}) {
  final base = stage.centreOf(cell);
  final rest = stage.project(cell.gx + 0.5, cell.gy + 0.5, _treeTrunkHeightTiles);
  final crown = rest + crownShift;
  final unit = stage.unit;
  canvas.drawLine(
    base,
    rest,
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
