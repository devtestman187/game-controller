/// The City Rush board as a widget (M17 map2b): the cached static map with the moving layer over
/// it, fitted to whatever room it is given, from a phone to a TV. It only draws the snapshot.
library;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../../ui/host_frame.dart';
import '../board.dart';
import '../rules.dart';
import 'city_grid.dart';
import 'city_layout.dart';
import 'city_opening_layer.dart';
import 'city_overlay_painter.dart';
import 'city_paint_spec.dart';
import 'city_painter.dart';
import 'city_scene.dart';

/// The smallest a token's head may be across, in real dp (device logical px): a thumb-sized mark that
/// stays readable on a phone where eight players crowd the board. The view converts it to frame px with
/// the frame scale; outside a HostFrame the scale is 1.
const cityMinTokenDiameterDp = 24.0;

/// How wide one tile is in stage units: what the stage's unit scales to a tile's width on screen.
const cityTileDesignUnits = 120.0;

/// A tile narrower than this, in physical px, means the phone host: the TV is 120 px wide, a tablet 80 and
/// a phone 40, and only the phone has no room for the four district names.
const cityPhoneTileMaxPx = 60.0;

/// Draws [snapshot] on the room it is given: the board, road tiles, characters and the Bolts strip. The
/// parent must give it a bounded width and height.
class CityMapView extends StatefulWidget {
  /// Creates a view of [snapshot].
  const CityMapView({required this.snapshot, this.colorOf, this.opening, super.key});

  /// What to draw.
  final CitySnapshot snapshot;

  /// The color each player chose, by player id. Without it, or for a player it answers null for, a character,
  /// stud and strip card take the color of their seat.
  final CityColorOf? colorOf;

  /// What the opening draws over the map: name tags, landing rings, lit roads. Null is the map as it is.
  final CityOpeningMarks? opening;

  @override
  State<CityMapView> createState() => _CityMapViewState();
}

class _CityMapViewState extends State<CityMapView> {
  final CityStaticCache _cache = CityStaticCache();
  CityLayout? _layout;
  Board? _layoutBoard;
  CityRules? _layoutRules;

  @override
  void dispose() {
    _cache.dispose();
    super.dispose();
  }

  /// The layout for [size], kept while the size, board and rules are the same.
  CityLayout _layoutFor(Size size, CitySnapshot snapshot) {
    final kept = _layout;
    if (kept != null &&
        kept.size == size &&
        identical(_layoutBoard, snapshot.board) &&
        identical(_layoutRules, snapshot.rules)) {
      return kept;
    }
    final layout = CityLayout.compute(size: size, board: snapshot.board, rules: snapshot.rules);
    _layout = layout;
    _layoutBoard = snapshot.board;
    _layoutRules = snapshot.rules;
    return layout;
  }

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final snapshot = widget.snapshot;
    // Device dp per frame px; the layout and the painter work in frame px, the thresholds are in dp.
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    // The frame's MediaQuery says 1.0, so the real device ratio comes from the view itself.
    final pixelRatio = scale * View.of(context).devicePixelRatio;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth || !constraints.hasBoundedHeight) {
          throw FlutterError(
            'CityMapView needs a bounded size, but its parent gave it unbounded constraints: $constraints',
          );
        }
        final size = constraints.biggest;
        final layout = _layoutFor(size, snapshot);
        return SizedBox.fromSize(
          size: size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: CityPainter(
                  layout: layout,
                  board: snapshot.board,
                  look: look,
                  cache: _cache,
                  pixelRatio: pixelRatio,
                ),
              ),
              RepaintBoundary(
                child: CustomPaint(
                  painter: CityOverlayPainter(
                    layout: layout,
                    scene: CityScene.from(snapshot),
                    look: look,
                    colorOf: widget.colorOf,
                    opening: widget.opening,
                    paint: CityPaintSpec(
                      minTokenDiameter: cityMinTokenDiameterDp / scale,
                      phone: cityTileDesignUnits * CityStage.fit(size).unit * pixelRatio < cityPhoneTileMaxPx,
                      pixelRatio: pixelRatio,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
