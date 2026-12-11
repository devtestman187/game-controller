import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart' show CityCamera, cityCellCentreUnits, cityRoadCells, cityTileUnits, citySeatOf;
import '../city/art/city_scene.dart' show CityColorOf, CitySnapshot;
import '../city/art/city_standing.dart';
import '../city/board.dart' show Gate, Token;
import '../city/rules.dart' show gateOpenCost;
import '../text/phone_text.dart';
import 'map_shop/map_shop_text.dart';
import 'map_tap_card_view.dart';

/// What a tap on the zoomed map landed on: a player's token or the night's gate.
sealed class MapTapTarget {
  const MapTapTarget();
}

/// A token: its player is [Token.playerId].
final class MapTapToken extends MapTapTarget {
  const MapTapToken(this.token);

  final Token token;
}

/// The night's one gate.
final class MapTapGate extends MapTapTarget {
  const MapTapGate(this.gate);

  final Gate gate;
}

/// The token's body above its tile, in stage units' share: the foot is the tile's middle and the head stands this many
/// times [_headUnits] (floored at 12 px) over it, as the map's character art does.
const _headUnits = 30.0;
const _headFloorPx = 12.0;

/// The smallest radius a tap on a token or a gate lands in, in logical pixels (a thumb is wider than a small token).
const _minHitPx = 24.0;

/// The gate's hit radius as a share of the tile's width.
const _gateHitShare = 0.4;

/// Where tile [index] of road [roadId] is on the screen under [camera], or null when the road or tile is unknown.
Offset? _tileAt(CityCamera camera, String roadId, int index) {
  final cells = cityRoadCells[roadId];
  if (cells == null || index < 0 || index >= cells.length) return null;
  final unit = camera.tileWidth / cityTileUnits;
  return camera.at + (cityCellCentreUnits(cells[index]) - camera.focus) * unit;
}

/// What stands under [point] (on the screen) in [snapshot] drawn with [camera]: a token first (its body, from its foot
/// to its head), else the gate's tile; null for anything else. Hit-tested in stage units through the camera, so it holds
/// whatever the screen.
MapTapTarget? mapTapTargetAt({required Offset point, required CitySnapshot snapshot, required CityCamera camera}) {
  final unit = camera.tileWidth / cityTileUnits;
  final head = math.max(_headUnits * unit, _headFloorPx);
  for (final token in snapshot.tokens) {
    final foot = _tileAt(camera, token.roadId, token.tilePosition);
    if (foot == null) continue;
    final body = foot - Offset(0, head * 0.6);
    if ((point - body).distance <= math.max(head * 0.9, _minHitPx)) return MapTapToken(token);
  }
  final gate = snapshot.board.gate;
  if (gate == null) return null;
  final tile = _tileAt(camera, gate.roadId, gate.tileIndex);
  if (tile == null) return null;
  return (point - tile).distance <= math.max(camera.tileWidth * _gateHitShare, _minHitPx) ? MapTapGate(gate) : null;
}

/// The tap layer of the zoomed map (map-home A6): a tap on a token or the gate opens a small card (a token's place, tiles
/// to go and Bolts; the gate's road and how it opens), a tap on anything else does nothing, and the close button (48 pt)
/// closes it. Put it over the map and under the rail; it takes taps only where the map is, and draws only the card.
/// Mount it for the zoomed map only: the whole-city map answers no tap.
///
/// The words come from the same standing helper as the crown ([cityStandings]) and from [MapShopText]. The wire does not
/// say who placed the gate, so the card names the road's owner and never the placer. [nameOf] names a player (null: the
/// player has no name here); [me] is this screen's player, whose own words are "You" and "your road".
class MapTapLayer extends StatefulWidget {
  const MapTapLayer({
    super.key,
    required this.snapshot,
    required this.camera,
    required this.me,
    required this.nameOf,
    required this.keepClear,
    this.colorOf,
  });

  final CitySnapshot snapshot;
  final CityCamera camera;
  final String me;
  final String? Function(String playerId) nameOf;

  /// The parts of the layer the card stays off: the rail and the buttons, as rects on the layer.
  final List<Rect> keepClear;

  /// The color each player chose, as the map draws them; a player it answers null for has their seat's color.
  final CityColorOf? colorOf;

  @override
  State<MapTapLayer> createState() => _MapTapLayerState();
}

class _MapTapLayerState extends State<MapTapLayer> {
  /// What the card is about, as ids that survive a new snapshot: a player's id, or null with [_isGate] for the gate.
  String? _playerId;
  bool _isGate = false;

  void _onTap(Offset point) {
    final target = mapTapTargetAt(point: point, snapshot: widget.snapshot, camera: widget.camera);
    switch (target) {
      case null:
        return;
      case MapTapToken(:final token):
        setState(() {
          _playerId = token.playerId;
          _isGate = false;
        });
      case MapTapGate():
        setState(() {
          _playerId = null;
          _isGate = true;
        });
    }
  }

  void _close() => setState(() {
    _playerId = null;
    _isGate = false;
  });

  /// The card's lines and the rect of its target on the layer, or null when what it was about is gone from the snapshot.
  (TapCardLines, Rect)? _card() {
    final snapshot = widget.snapshot;
    final camera = widget.camera;
    final id = _playerId;
    if (id != null) {
      final standing = cityStandings(snapshot).where((s) => s.playerId == id).firstOrNull;
      final token = snapshot.tokens.where((t) => t.playerId == id).firstOrNull;
      final foot = token == null ? null : _tileAt(camera, token.roadId, token.tilePosition);
      if (standing == null || token == null || foot == null) return null;
      final named = id == widget.me ? null : widget.nameOf(id);
      final who = id == widget.me ? MapShopText.you : named ?? MapShopText.someone;
      final lines = TapCardLines.token(
        name: who,
        face: named == null ? null : (seat: citySeatOf(token.roadId), name: named),
        standing: MapShopText.placeToGo(PhoneText.place(standing.rank), standing.tilesToGo),
        bolts: MapShopText.bolts(standing.bolts),
        dot: widget.colorOf?.call(id) ?? cityPlayerColour(citySeatOf(token.roadId)),
      );
      final head = foot - Offset(0, _bodyRisePx(camera) * 1.4);
      return (lines, Rect.fromPoints(head, foot).inflate(_targetPadPx));
    }
    final gate = snapshot.board.gate;
    final tile = gate == null ? null : _tileAt(camera, gate.roadId, gate.tileIndex);
    if (!_isGate || gate == null || tile == null) return null;
    final owner = snapshot.tokens.where((t) => t.roadId == gate.roadId).firstOrNull?.playerId;
    final isOwn = owner == widget.me;
    // The wire does not say who placed the gate: the card names the road's owner and never the placer.
    final name = isOwn ? null : (owner == null ? null : widget.nameOf(owner)) ?? MapShopText.someone;
    final cost = gateOpenCost(rules: snapshot.rules);
    final ownerName = isOwn || owner == null ? null : widget.nameOf(owner);
    final face = ownerName == null ? null : (seat: citySeatOf(gate.roadId), name: ownerName);
    final lines = TapCardLines.gate(
      title: MapShopText.gateOn(gate.kind.name, owner: name),
      body: snapshot.board.gateOpen ? MapShopText.gateOpen : MapShopText.gateOpens(owner: name, cost: cost),
      titleFace: face,
      titleAround: face == null ? null : MapShopText.aroundName((n) => MapShopText.gateOn(gate.kind.name, owner: n)),
      bodyFace: snapshot.board.gateOpen ? null : face,
      bodyAround: face == null || snapshot.board.gateOpen
          ? null
          : MapShopText.aroundName((n) => MapShopText.gateOpens(owner: n, cost: cost)),
    );
    return (lines, Rect.fromCircle(center: tile, radius: _targetPadPx + camera.tileWidth * 0.2));
  }

  /// Every token's body on the layer: the card keeps off them as well as off its own target.
  List<Rect> _tokenRects() => [
    for (final token in widget.snapshot.tokens)
      if (_tileAt(widget.camera, token.roadId, token.tilePosition) case final foot?)
        Rect.fromPoints(foot - Offset(0, _bodyRisePx(widget.camera) * 1.4), foot).inflate(_targetPadPx),
  ];

  @override
  Widget build(BuildContext context) {
    final card = _card();
    return LayoutBuilder(
      builder: (context, box) {
        Widget? shown;
        if (card != null) {
          final (lines, target) = card;
          final size = tapCardSize(isGate: lines.isGate, bodyChars: lines.bodyChars, room: box.maxWidth - 16);
          final placed = placeTapCard(
            area: box.biggest,
            card: size,
            target: target,
            keepClear: [...widget.keepClear, ..._tokenRects()],
          );
          final rect = placed.rect;
          // A card above its target hangs from the target's edge, so its pointer meets it whatever the real height.
          final above = placed.side == TapSide.above;
          shown = Positioned(
            left: rect.left,
            top: above ? null : rect.top,
            bottom: above ? box.maxHeight - rect.bottom : null,
            width: rect.width,
            child: TapCardView(lines: lines, side: placed.side, along: placed.along, onClose: _close),
          );
        }
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                key: const Key('mapTapLayer'),
                behavior: HitTestBehavior.translucent,
                onTapUp: (details) => _onTap(details.localPosition),
              ),
            ),
            ?shown,
          ],
        );
      },
    );
  }
}

/// How far a token's body rises over its tile's middle, and the room round a target the card stays off, in logical pixels.
double _bodyRisePx(CityCamera camera) => math.max(_headUnits * camera.tileWidth / cityTileUnits, _headFloorPx);
const _targetPadPx = 18.0;
