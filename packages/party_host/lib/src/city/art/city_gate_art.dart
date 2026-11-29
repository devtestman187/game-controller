/// The gate's art on its tile: the planks, the hanging plank, the rails, the pole with its sign or pennant.
part of 'city_gate.dart';

/// The ink outline of the bridge and the marker, in stage units, and the least it may be on screen.
const _inkUnits = 1.4;
const _minInkPx = 1.0;

/// The bridge's planks: six across the span, planks 3 and 4 (counted from 1) missing when closed.
/// The planks run between [_plankU0] and [_plankU1] across the tile, each with a gap of
/// [_plankGapShare] of its slot along the tile.
const _plankCount = 6;
const _missingPlanks = {2, 3};
const _plankU0 = 0.2;
const _plankU1 = 0.8;
const _plankGapShare = 0.06;

/// The closed bridge's hanging plank: it hangs from the edge of the last plank before the gap, its free end
/// dropping [_hangDropShare] of the plank's length (its extent across the span) below the deck and reaching
/// [_hangReachShare] of a plank's width along the span into the gap.
const _hangingFromPlank = 1;
const _hangDropShare = 0.4;
const _hangReachShare = 0.8;

/// The rails of an open bridge: a band [_railRiseUnits] above the deck and [_railThickUnits] thick,
/// on posts [_postThickUnits] wide.
const _railRiseUnits = 14.0;
const _railThickUnits = 3.0;
const _postThickUnits = 4.0;

/// The pole that holds the closed sign or the open pennant: its base is [_poleOffsetUnits] from the tile's
/// center (its x is mirrored by [cityGateSignSide]), to keep the sign clear of a token standing on the tile.
/// Height and thickness in stage units.
const _poleOffsetUnits = Offset(44.0, 6.0);
const _poleUnits = 56.0;
const _poleThickUnits = 4.0;

/// The closed sign's red triangle on top of the pole: half its base and its height, in stage units.
const _signHalfBaseUnits = 14.0;
const _signHeightUnits = 24.0;

/// The "!" on the sign: the radius of the disc it is drawn for, and how far that disc's center sits above the
/// triangle's base, in stage units.
const _signGlyphRadiusUnits = 11.0;
const _signGlyphLiftUnits = 9.0;

/// The pennant's size in stage units.
const _flagWidthUnits = 22.0;
const _flagHeightUnits = 14.0;

/// The side of tile [tileIndex] of [roadId] the pole, sign and pennant stand on: 1 (right) or -1 (left), away
/// from the road's own token, which stands on tile max(0, tile - 1). Tile 0 keeps the right; else the side
/// opposite to where the previous tile lies on the screen.
int cityGateSignSide(String roadId, int tileIndex) {
  final cell = _gateCell(roadId, tileIndex);
  if (tileIndex == 0) return 1;
  final stage = CityStage.fit(const Size(cityStageWidth, cityStageHeight));
  final previous = stage.centreOf(cityRoadCells[roadId]![tileIndex - 1]) - stage.centreOf(cell);
  return previous.dx > 0 ? -1 : 1;
}

/// The side of gate tile [cell]: the road tiles 0 to 4 of the 8 roads share no cell, so the cell names its road.
int _signSideOn(CityCell cell) {
  for (final road in cityRoadCells.entries) {
    for (var tile = 0; tile <= cityGateLastTile; tile++) {
      if (road.value[tile] == cell) return cityGateSignSide(road.key, tile);
    }
  }
  throw ArgumentError.value(cell, 'cell', 'is not a gate tile');
}

/// The pole's base on the stage for the tile centered at [center], on [side] of it.
Offset _poleBase(CityStage stage, Offset center, int side) =>
    center + Offset(_poleOffsetUnits.dx * side, _poleOffsetUnits.dy) * stage.unit;

/// The points of the closed sign that must stay clear of a token on the tile of [tileIndex] of [roadId]: the
/// triangle's corners and the pole's four corners, on the screen.
List<Offset> cityGateSignPoints(CityStage stage, {required String roadId, required int tileIndex}) {
  final side = cityGateSignSide(roadId, tileIndex);
  final base = _poleBase(stage, stage.centreOf(_gateCell(roadId, tileIndex)), side);
  final (corners, top) = _poleCorners(stage, base);
  return [...corners, ..._signTriangle(stage, top)];
}

/// The pole's four corners on the screen from [base]: bottom left, bottom right, top right, top left. Also
/// returns the pole's top, so the sign points and the drawn pole cannot differ.
(List<Offset>, Offset) _poleCorners(CityStage stage, Offset base) {
  final top = base - Offset(0, _poleUnits * stage.unit);
  final half = Offset(_poleThickUnits * stage.unit / 2, 0);
  return ([base - half, base + half, top + half, top - half], top);
}

/// The sign's triangle on the pole whose top is [top]: bottom left, bottom right and the apex.
List<Offset> _signTriangle(CityStage stage, Offset top) => [
  top - Offset(_signHalfBaseUnits * stage.unit, 0),
  top + Offset(_signHalfBaseUnits * stage.unit, 0),
  top - Offset(0, _signHeightUnits * stage.unit),
];

/// Draws the bridge on [cell]: its water and planks, then the rails and pennant or the sign.
void _paintBridge(Canvas canvas, CityStage stage, ToyLook look, CityCell cell, {required bool open}) {
  final diamond = stage.diamond(cell);
  final side = _signSideOn(cell);
  if (!open) {
    toyShape(canvas, _polygon(diamond), CityPalette.water, _inkStyle(stage, look), shade: look.shade);
  }
  _paintPlanks(canvas, stage, look, diamond, open: open);
  final base = _poleBase(stage, stage.centreOf(cell), side);
  if (open) {
    _paintRails(canvas, stage, look, diamond);
    _paintPennant(canvas, stage, look, base, side);
  } else {
    _paintHangingPlank(canvas, stage, look, diamond);
    _paintSign(canvas, stage, look, base);
  }
}

/// The ink outline shared by the bridge, the marker and the sign. The look's own shadow is off here:
/// the marker draws its sticker shadow itself.
ToyShapeStyle _inkStyle(CityStage stage, ToyLook look) =>
    ToyShapeStyle(ink: look.colors.ink, outlineWidth: math.max(_inkUnits * stage.unit, _minInkPx), shadowAlpha: 0);

/// The v range of plank [i] along the tile: its slot less the gap at both ends.
(double, double) _plankSpan(int i) => (i / _plankCount + _plankGapShare, (i + 1) / _plankCount - _plankGapShare);

/// Draws the bridge's planks across the tile. A closed bridge leaves out [_missingPlanks].
void _paintPlanks(Canvas canvas, CityStage stage, ToyLook look, List<Offset> diamond, {required bool open}) {
  final style = _inkStyle(stage, look);
  for (var i = 0; i < _plankCount; i++) {
    if (!open && _missingPlanks.contains(i)) continue;
    final (v0, v1) = _plankSpan(i);
    final plank = [
      _onDiamond(diamond, _plankU0, v0),
      _onDiamond(diamond, _plankU1, v0),
      _onDiamond(diamond, _plankU1, v1),
      _onDiamond(diamond, _plankU0, v1),
    ];
    toyShape(canvas, _polygon(plank), i.isOdd ? CityPalette.woodDark : CityPalette.wood, style, shade: look.shade);
  }
}

/// Draws the plank that hangs from the gap's edge: a skewed plank whose free end has dropped.
void _paintHangingPlank(Canvas canvas, CityStage stage, ToyLook look, List<Offset> diamond) {
  final (v0, v1) = _plankSpan(_hangingFromPlank);
  final left = _onDiamond(diamond, _plankU0, v1);
  final right = _onDiamond(diamond, _plankU1, v1);
  final width = _onDiamond(diamond, _plankU0, v1) - _onDiamond(diamond, _plankU0, v0);
  final length = right - left;
  final free = width * _hangReachShare + Offset(0, length.distance * _hangDropShare);
  toyShape(
    canvas,
    _polygon([left, right, right + free, left + free]),
    CityPalette.woodDark,
    _inkStyle(stage, look),
    shade: look.shade,
  );
}

/// Draws the open bridge's two paper rails along its edges, each on a post at both ends.
void _paintRails(Canvas canvas, CityStage stage, ToyLook look, List<Offset> diamond) {
  final style = _inkStyle(stage, look);
  final rise = Offset(0, -_railRiseUnits * stage.unit);
  final thick = Offset(0, _railThickUnits * stage.unit);
  final postWidth = Offset(_postThickUnits * stage.unit, 0);
  for (final u in const [_plankU0, _plankU1]) {
    final near = _onDiamond(diamond, u, 0);
    final far = _onDiamond(diamond, u, 1);
    final rail = [near + rise, far + rise, far + rise + thick, near + rise + thick];
    toyShape(canvas, _polygon(rail), CityPalette.paper, style, shade: look.shade);
    for (final foot in [near, far]) {
      final post = [foot, foot + postWidth, foot + postWidth + rise, foot + rise];
      toyShape(canvas, _polygon(post), CityPalette.wood, style, shade: look.shade);
    }
  }
}

/// Draws the closed bridge's sign: a pole from [base] with a red triangle on top, carrying a "!".
void _paintSign(Canvas canvas, CityStage stage, ToyLook look, Offset base) {
  final top = _paintPole(canvas, stage, look, base);
  toyShape(canvas, _polygon(_signTriangle(stage, top)), CityPalette.bad, _inkStyle(stage, look), shade: look.shade);
  _exclamation(canvas, top - Offset(0, _signGlyphLiftUnits * stage.unit), _signGlyphRadiusUnits * stage.unit);
}

/// Draws the open bridge's pennant: a green flag on a pole from [base], flying toward [side].
void _paintPennant(Canvas canvas, CityStage stage, ToyLook look, Offset base, int side) {
  final top = _paintPole(canvas, stage, look, base);
  final flag = [
    top,
    top + Offset(side * _flagWidthUnits * stage.unit, _flagHeightUnits * stage.unit / 2),
    top + Offset(0, _flagHeightUnits * stage.unit),
  ];
  toyShape(canvas, _polygon(flag), CityPalette.good, _inkStyle(stage, look), shade: look.shade);
}

/// Draws a pole from [base] up [_poleUnits] and returns its top.
Offset _paintPole(Canvas canvas, CityStage stage, ToyLook look, Offset base) {
  final (pole, top) = _poleCorners(stage, base);
  toyShape(canvas, _polygon(pole), CityPalette.woodDark, _inkStyle(stage, look), shade: look.shade);
  return top;
}

/// Draws a "!" in paper for a disc of [radius] centered on [center]: a bar and a dot.
void _exclamation(Canvas canvas, Offset center, double radius) {
  final paint = Paint()..color = CityPalette.paper;
  final bar = RRect.fromRectAndRadius(
    Rect.fromCenter(
      center: center - Offset(0, radius * _barLiftShare),
      width: radius * _barWidthShare * 2,
      height: radius * _barHeightShare,
    ),
    Radius.circular(radius * _barWidthShare),
  );
  canvas.drawRRect(bar, paint);
  canvas.drawCircle(center + Offset(0, radius * _dotDropShare), radius * _dotShare, paint);
}

/// The "!" on a disc: the bar's center above the disc's center, its width, height, and the dot's
/// drop and radius, all as shares of the disc's radius.
const _barLiftShare = 0.2;
const _barWidthShare = 0.15;
const _barHeightShare = 0.9;
const _dotDropShare = 0.55;
const _dotShare = 0.18;

/// The tick on a disc as shares of the disc's radius: its start (left, a little below the center), its
/// elbow (lower, left of the center) and its tip (right, above the center), and its stroke width.
const _tickStartX = -0.5;
const _tickStartY = 0.05;
const _tickElbowX = -0.1;
const _tickElbowY = 0.45;
const _tickTipX = 0.5;
const _tickTipY = -0.4;
const _tickStrokeShare = 0.25;

/// Draws a tick in paper on a green dot of [radius] centered on [center].
void _tick(Canvas canvas, Offset center, double radius) {
  final path = Path()
    ..moveTo(center.dx + radius * _tickStartX, center.dy + radius * _tickStartY)
    ..lineTo(center.dx + radius * _tickElbowX, center.dy + radius * _tickElbowY)
    ..lineTo(center.dx + radius * _tickTipX, center.dy + radius * _tickTipY);
  canvas.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * _tickStrokeShare
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = CityPalette.paper,
  );
}

/// A point on [diamond] at [u] along its top-right edge and [v] along its top-left edge: (0, 0) is
/// the top corner and (1, 1) the bottom one.
Offset _onDiamond(List<Offset> diamond, double u, double v) =>
    diamond[0] + (diamond[1] - diamond[0]) * u + (diamond[3] - diamond[0]) * v;

/// A closed path through [points], in order.
Path _polygon(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (final point in points.skip(1)) {
    path.lineTo(point.dx, point.dy);
  }
  return path..close();
}
