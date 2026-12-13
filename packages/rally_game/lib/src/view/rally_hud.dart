/// The Wind-Up Rally TV's HUD, part A: the lap pill top left, the time pill top centre, and a places
/// strip down the right with each car's place, colour, name and bolt count.
///
/// Every size comes from the box's height, so the same layout holds on a 1280x800 TV and a 1920x1080
/// one. Player text is at least 2.5% of the height and the badges at least 2%; text takes at most two
/// lines, then ellipsizes.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../sim/rally_view.dart';
import 'rally_car_look.dart' show rallyCpuBadgeText;
import 'rally_car_painter.dart' show RallyCarLook;
import 'rally_stage.dart' show rallyHudBand, rallyHudMarginShare, rallyStripWidthShare;

/// Places its child against one edge of the box and slides it past any of the app's readouts
/// (`ViewContext.hudRects`, in the box's own px) it would cover: a top child moves down below the
/// readout, a bottom child up above it. Used for the pills, the places strip and the toasts.
class RallyClearLayout extends SingleChildLayoutDelegate {
  const RallyClearLayout({
    required this.horizontal,
    required this.sideInset,
    required this.edgeInset,
    required this.gap,
    required this.hudRects,
    this.fromBottom = false,
    this.width,
  });

  /// -1 against the left side, 0 in the middle, 1 against the right side.
  final int horizontal;

  /// The space to the side, for a child against a side.
  final double sideInset;

  /// The space between the child and the top (or bottom) edge.
  final double edgeInset;

  /// The space kept between the child and a readout it was moved past.
  final double gap;

  final List<Rect> hudRects;
  final bool fromBottom;

  /// The child's exact width, or null to let it take what it needs.
  final double? width;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => width == null
      ? BoxConstraints(maxWidth: constraints.maxWidth, maxHeight: constraints.maxHeight)
      : BoxConstraints(minWidth: width!, maxWidth: width!, maxHeight: constraints.maxHeight);

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = switch (horizontal) {
      < 0 => sideInset,
      > 0 => size.width - sideInset - childSize.width,
      _ => (size.width - childSize.width) / 2,
    };
    var y = fromBottom ? size.height - edgeInset - childSize.height : edgeInset;
    for (var i = 0; i <= hudRects.length; i++) {
      final spot = Offset(x, y) & childSize;
      final hit = hudRects.where((r) => r.overlaps(spot)).firstOrNull;
      if (hit == null) break;
      y = fromBottom ? hit.top - gap - childSize.height : hit.bottom + gap;
    }
    return Offset(x, y.clamp(0.0, math.max(0.0, size.height - childSize.height)));
  }

  @override
  bool shouldRelayout(RallyClearLayout old) =>
      old.horizontal != horizontal ||
      old.sideInset != sideInset ||
      old.edgeInset != edgeInset ||
      old.gap != gap ||
      old.fromBottom != fromBottom ||
      old.width != width ||
      !listEquals(old.hudRects, hudRects);
}

/// The HUD over a race's [view]: [looks] gives each car its colour (by car ID), [roster] its name (by
/// car ID), and [cpuNames] a computer car's colour name (by car ID), so a computer car reads
/// `<ColourName> CPU`. [hudRects] are the app's own readouts drawn over the game, which the pills and
/// the strip keep clear of.
class RallyHud extends StatelessWidget {
  const RallyHud({
    super.key,
    required this.view,
    required this.looks,
    required this.roster,
    this.cpuNames = const {},
    this.hudRects = const [],
  });

  final RallyView view;
  final Map<String, RallyCarLook> looks;
  final Map<String, String> roster;
  final Map<String, String> cpuNames;
  final List<Rect> hudRects;

  /// Font sizes as shares of the box height.
  static const _pillShare = 0.03;
  static const _textShare = 0.025;
  static const _badgeShare = 0.03;

  /// The strip's top, as a share of the height: below the two pills.
  static const _stripTopShare = 0.1;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        final pad = h * rallyHudMarginShare;
        final band = rallyHudBand(Size(box.maxWidth, h));
        final pillFont = h * _pillShare;
        final textFont = h * _textShare;
        final badge = h * _badgeShare;
        final cars = [...view.cars]..sort((a, b) => a.place.compareTo(b.place));
        final leaderLap = cars.isEmpty ? 0 : cars.first.lap;
        final lapText = 'Lap ${leaderLap + 1}/${view.laps}'; // TODO-owner: draft word
        return Stack(
          children: [
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: RallyClearLayout(
                  horizontal: -1,
                  sideInset: pad,
                  edgeInset: pad,
                  gap: pad,
                  hudRects: hudRects,
                ),
                child: _pill(look, pillFont, lapText, const ValueKey('lap')),
              ),
            ),
            // The time pill centers over the board, which sits left of the strip's band.
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              right: band,
              child: CustomSingleChildLayout(
                delegate: RallyClearLayout(horizontal: 0, sideInset: pad, edgeInset: pad, gap: pad, hudRects: hudRects),
                child: _pill(look, pillFont, _clock(view.time), const ValueKey('time')),
              ),
            ),
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: RallyClearLayout(
                  horizontal: 1,
                  sideInset: pad,
                  edgeInset: h * _stripTopShare,
                  gap: pad,
                  hudRects: hudRects,
                  width: box.maxWidth * rallyStripWidthShare,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final car in cars)
                      Padding(
                        padding: EdgeInsets.only(bottom: pad * 0.5),
                        child: _row(look, car, textFont, badge),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// A paper pill with an ink edge and ink text, one line.
  Widget _pill(ToyLook look, double font, String text, Key key) {
    final ink = look.colors.ink;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: font * 0.6, vertical: font * 0.3),
      decoration: BoxDecoration(
        color: look.colors.paper,
        borderRadius: BorderRadius.circular(font * 2),
        border: Border.all(color: ink, width: look.sizes.outlineWidth),
      ),
      child: Text(
        text,
        key: key,
        style: look.type.button.copyWith(fontSize: font, color: ink),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  /// One car's row in the strip: place, colour swatch, name, then bolt glyph and count.
  Widget _row(ToyLook look, RallyCarView car, double font, double badge) {
    final ink = look.colors.ink;
    final carLook = looks[car.id];
    final style = look.type.body.copyWith(fontSize: font, color: ink);
    final gap = font * 0.5;
    return Container(
      key: ValueKey('row-${car.id}'),
      padding: EdgeInsets.symmetric(horizontal: gap, vertical: font * 0.3),
      decoration: BoxDecoration(
        color: look.colors.paper,
        borderRadius: BorderRadius.circular(font),
        border: Border.all(color: ink, width: look.sizes.outlineWidth),
      ),
      child: Row(
        children: [
          Text('${car.place}', key: ValueKey('rank-${car.id}'), style: style),
          SizedBox(width: gap),
          Container(
            width: badge,
            height: badge,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: carLook?.body ?? look.colors.paper,
              border: Border.all(color: ink, width: look.sizes.outlineWidth),
            ),
          ),
          SizedBox(width: gap),
          Expanded(
            child: Text(
              _nameOf(car.id, carLook, roster, cpuNames),
              key: ValueKey('name-${car.id}'),
              style: style,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          SizedBox(width: gap),
          CustomPaint(
            key: ValueKey('bolt-${car.id}'),
            size: Size(badge, badge),
            painter: _BoltPainter(color: ink),
          ),
          SizedBox(width: font * 0.25),
          Text('${car.bolts}', key: ValueKey('bolts-${car.id}'), style: style),
        ],
      ),
    );
  }
}

/// A computer car's name: `<colour name> CPU` when [cpuNames] has its colour, else "CPU". A phone
/// car's name is its roster entry.
String _nameOf(String id, RallyCarLook? look, Map<String, String> roster, Map<String, String> cpuNames) {
  if (look == null || !look.cpu) return roster[id] ?? '';
  final colour = cpuNames[id];
  return colour == null || colour.isEmpty ? rallyCpuBadgeText : '$colour $rallyCpuBadgeText';
}

/// The clock as m:ss, digits only.
String _clock(double seconds) {
  final whole = seconds.floor();
  return '${whole ~/ 60}:${(whole % 60).toString().padLeft(2, '0')}';
}

/// A small lightning bolt, filled in [color].
class _BoltPainter extends CustomPainter {
  const _BoltPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final bolt = Path()
      ..moveTo(w * 0.6, 0)
      ..lineTo(w * 0.15, h * 0.58)
      ..lineTo(w * 0.48, h * 0.58)
      ..lineTo(w * 0.36, h)
      ..lineTo(w * 0.86, h * 0.38)
      ..lineTo(w * 0.54, h * 0.38)
      ..close();
    canvas.drawPath(bolt, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BoltPainter oldDelegate) => oldDelegate.color != color;
}
