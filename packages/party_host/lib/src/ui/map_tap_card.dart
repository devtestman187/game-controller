import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_grid.dart' show CityCamera, cityCellCentreUnits, cityRoadCells, cityTileUnits;
import '../city/art/city_scene.dart' show CitySnapshot;
import '../city/art/city_standing.dart';
import '../city/board.dart' show Gate, Token;
import '../text/phone_text.dart';
import 'map_shop/map_shop_text.dart';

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
    required this.cardTop,
    required this.cardLeft,
  });

  final CitySnapshot snapshot;
  final CityCamera camera;
  final String me;
  final String? Function(String playerId) nameOf;

  /// Where the card stands: its top left corner on the layer.
  final double cardTop;
  final double cardLeft;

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

  /// The card's lines, or null when what it was about is gone from the snapshot.
  List<String>? _lines() {
    final snapshot = widget.snapshot;
    final id = _playerId;
    if (id != null) {
      final standing = cityStandings(snapshot).where((s) => s.playerId == id).firstOrNull;
      if (standing == null) return null;
      final who = id == widget.me ? MapShopText.you : widget.nameOf(id) ?? MapShopText.someone;
      return [
        '$who · ${PhoneText.place(standing.rank)}',
        MapShopText.toGo(standing.tilesToGo),
        MapShopText.bolts(standing.bolts),
      ];
    }
    final gate = snapshot.board.gate;
    if (!_isGate || gate == null) return null;
    final owner = snapshot.tokens.where((t) => t.roadId == gate.roadId).firstOrNull?.playerId;
    final isOwn = owner == widget.me;
    final name = isOwn ? null : (owner == null ? null : widget.nameOf(owner)) ?? MapShopText.someone;
    final how = snapshot.board.gateOpen
        ? MapShopText.gateOpen
        : isOwn
        ? MapShopText.gateOpensOwn
        : MapShopText.gateOpensOther;
    return [MapShopText.gateOn(gate.kind.name, owner: name), how];
  }

  @override
  Widget build(BuildContext context) {
    final lines = _lines();
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            key: const Key('mapTapLayer'),
            behavior: HitTestBehavior.translucent,
            onTapUp: (details) => _onTap(details.localPosition),
          ),
        ),
        if (lines != null)
          Positioned(
            top: widget.cardTop,
            left: widget.cardLeft,
            child: _TapCard(lines: lines, onClose: _close),
          ),
      ],
    );
  }
}

/// The card: its lines in the look's paper and ink, and the 48 pt close button at its right.
class _TapCard extends StatelessWidget {
  const _TapCard({required this.lines, required this.onClose});

  final List<String> lines;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 280),
      child: DecoratedBox(
        key: const Key('mapTapCard'),
        decoration: BoxDecoration(
          color: look.colors.paper,
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
          border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
        ),
        child: Padding(
          padding: const EdgeInsets.only(left: ToySizes.space12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(lines.first, style: look.type.button.copyWith(fontSize: 17, color: look.colors.ink)),
                    for (final line in lines.skip(1))
                      Text(line, style: look.type.body.copyWith(color: look.colors.inkSoft)),
                  ],
                ),
              ),
              GestureDetector(
                key: const Key('mapTapClose'),
                behavior: HitTestBehavior.opaque,
                onTap: onClose,
                child: SizedBox.square(
                  dimension: 48,
                  child: Icon(Icons.close, semanticLabel: MapShopText.close, color: look.colors.ink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
