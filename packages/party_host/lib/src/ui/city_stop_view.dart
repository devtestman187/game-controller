import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_map_view.dart';
import '../city/art/city_scene.dart';
import '../city/stop_cards.dart';
import '../text/shop_text.dart';
import 'host_frame.dart';

/// The body width, in frame px, under which the seat column goes under the map instead of beside it.
const _narrowBodyPx = 640.0;

/// The seat column's width beside the map, in frame px: room for "Name: Build 2 = 6 Bolts (by default)".
const _seatColumnPx = 360.0;

/// The local shop panel's width, in frame px: room for a card's title, detail and cost.
const _localPanelPx = 300.0;

/// The share of a narrow body the map takes, as a flex weight; the seats take [_narrowSeatsFlex].
const _narrowMapFlex = 3;

/// The share of a narrow body the seats take, as a flex weight.
const _narrowSeatsFlex = 2;

/// The smallest text the view shows, in real dp (device logical px): a landscape phone at 0.667 dp per frame
/// px would draw 22 px type at 14.7 dp; the floor keeps a smaller scale readable.
const _minTextDp = 12.0;

/// One player's place at a stop: who they are and whether they have locked in their choice.
class StopSeat {
  /// Creates the seat of player [id], shown as [name].
  const StopSeat({required this.id, required this.name, required this.locked});

  /// The player's id; the row's key is `stopSeat-<id>`.
  final String id;

  /// The name shown on the row.
  final String name;

  /// Whether the player has locked in their choice.
  final bool locked;
}

/// The TV's stop screen body (M17 stop3a): the city map, the timer and who has locked in, then every choice
/// revealed at once. Mounted inside the host frame's body; it takes the room it is given.
///
/// The seat column stands right of the map, or under it in a narrow body, and scrolls when the seats do not
/// fit. While [reveal] is null a row reads "locked in" or "choosing..."; with it, each row reads that player's
/// choice and the timer reads "Time is up".
class CityStopView extends StatelessWidget {
  /// Creates the view of [snapshot] with [secondsLeft] on the timer, one row per [seats] and, once the stop
  /// is over, every player's choice in [reveal].
  const CityStopView({
    super.key,
    required this.snapshot,
    required this.secondsLeft,
    required this.seats,
    this.reveal,
    this.localPanel,
    this.banner,
  });

  /// The city to draw.
  final CitySnapshot snapshot;

  /// The seconds left to choose.
  final int secondsLeft;

  /// The players, one row each.
  final List<StopSeat> seats;

  /// What each player did, or null while the stop is still open.
  final List<StopReveal>? reveal;

  /// The host phone's own shop, drawn 300 frame px wide in the right column (key `stopLocalPanel`), or null when no
  /// player sits on the host phone. The map, the timer and the seats then stand in the left column.
  final Widget? localPanel;

  /// A banner stood in the left column above the map, in the layout rather than over it, so its right edge never
  /// passes the left column and it hides no map tile; null for none.
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    final map = KeyedSubtree(
      key: const Key('stopMap'),
      child: CityMapView(snapshot: snapshot),
    );
    final column = _SeatColumn(
      secondsLeft: secondsLeft,
      seats: seats,
      reveal: reveal,
      tileCost: snapshot.rules.tileCost,
    );
    final panel = localPanel;
    final slot = panel == null ? null : SizedBox(key: const Key('stopLocalPanel'), width: _localPanelPx, child: panel);
    final info = HostFrameInfo.maybeOf(context);
    // Thumby's side column is the frame's spare width: the body keeps out of it so the shop panel never lies there.
    final thumbyPad = slot != null && info != null && info.thumbySpot == ThumbySpot.side ? info.extraW : 0.0;
    return Padding(
      padding: EdgeInsets.only(right: thumbyPad),
      child: LayoutBuilder(
        builder: (context, constraints) => _layout(constraints.maxWidth < _narrowBodyPx, map, column, slot),
      ),
    );
  }

  /// The map and seats side by side, or stacked when [isNarrow]; the shop [slot] goes on the right when there is one.
  Widget _layout(bool isNarrow, Widget map, Widget column, Widget? slot) {
    if (slot == null) {
      if (isNarrow) return _leftOf(_mapOver(map, column));
      return Row(
        children: [
          Expanded(child: _leftOf(map)),
          const SizedBox(width: ToySizes.space16),
          SizedBox(width: _seatColumnPx, child: column),
        ],
      );
    }
    if (isNarrow) {
      final seatsAndShop = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: column),
          const SizedBox(width: ToySizes.space8),
          slot,
        ],
      );
      return _leftOf(_mapOver(map, seatsAndShop));
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: _leftOf(_mapOver(map, column))),
        const SizedBox(width: ToySizes.space16),
        slot,
      ],
    );
  }

  /// [child] with the banner, if any, stood above it in the left column.
  Widget _leftOf(Widget child) {
    final head = banner;
    // The banner stands above whatever the left column holds; the map gives up the height it takes.
    if (head == null) return child;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: ToySizes.space8),
          child: head,
        ),
        Expanded(child: child),
      ],
    );
  }

  /// The map with [below] under it, in the map's and the seats' shares of the height.
  Widget _mapOver(Widget map, Widget below) => Column(
    children: [
      Expanded(flex: _narrowMapFlex, child: map),
      const SizedBox(height: ToySizes.space8),
      Expanded(flex: _narrowSeatsFlex, child: below),
    ],
  );
}

/// The timer over one row per seat; the rows scroll.
class _SeatColumn extends StatelessWidget {
  const _SeatColumn({required this.secondsLeft, required this.seats, required this.reveal, required this.tileCost});

  final int secondsLeft;
  final List<StopSeat> seats;
  final List<StopReveal>? reveal;
  final int tileCost;

  @override
  Widget build(BuildContext context) {
    final colors = ToyLookScope.of(context).colors;
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    TextStyle style(TextStyle base) =>
        base.copyWith(color: colors.onBackground, fontSize: math.max(base.fontSize ?? 0, _minTextDp / scale));
    final reveals = reveal;
    final bodyStyle = style(ToyType.frame.body);
    final crewNames = _crewNames(reveals);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          reveals == null ? ShopText.secondsLeft(secondsLeft) : ShopText.timeUp,
          key: const Key('stopTimer'),
          style: style(ToyType.frame.button),
        ),
        const SizedBox(height: ToySizes.space8),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => _seatList(context, constraints, bodyStyle, crewNames),
          ),
        ),
      ],
    );
  }

  /// The names of the seats whose player went road crew in the reveal.
  List<String> _crewNames(List<StopReveal>? reveals) {
    final crewIds = {
      for (final r in reveals ?? const <StopReveal>[])
        if (r.roadCrew) r.playerId,
    };
    return [
      for (final seat in seats)
        if (crewIds.contains(seat.id)) seat.name,
    ];
  }

  /// The road crew banner over the scrolling rows, which sit in one column or, when one would not fit, two.
  Widget _seatList(BuildContext context, BoxConstraints constraints, TextStyle bodyStyle, List<String> crewNames) {
    final reveals = reveal;
    final crew = [for (final name in crewNames) ShopText.roadCrewBanner(name)];
    final rows = [for (final seat in seats) ShopText.row(seat.name, _status(seat, reveals))];
    final crewHeightPx = crew.isEmpty
        ? 0.0
        : _heightPx(context, crew, bodyStyle, constraints.maxWidth, gapPx: 0) + ToySizes.space8;
    final half = (rows.length + 1) ~/ 2;
    // Two columns of rows only when one column would not fit and two are shorter, since half-width rows
    // may wrap; the list still scrolls past that.
    final oneColumnPx = _heightPx(context, rows, bodyStyle, constraints.maxWidth);
    final halfWidthPx = (constraints.maxWidth - ToySizes.space8) / 2;
    final twoColumnsPx = math.max(
      _heightPx(context, rows.sublist(0, half), bodyStyle, halfWidthPx),
      _heightPx(context, rows.sublist(half), bodyStyle, halfWidthPx),
    );
    final isTwoColumns = oneColumnPx + crewHeightPx > constraints.maxHeight && twoColumnsPx < oneColumnPx;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (crew.isNotEmpty) ...[_crewBanner(crew, bodyStyle), const SizedBox(height: ToySizes.space8)],
          if (isTwoColumns)
            _twoColumns(rows, half, bodyStyle)
          else
            for (var i = 0; i < rows.length; i++) _seatRow(i, rows[i], bodyStyle),
        ],
      ),
    );
  }

  /// The road crew lines, in one block keyed `stopRoadCrewBanner`.
  Widget _crewBanner(List<String> crew, TextStyle bodyStyle) => Column(
    key: const Key('stopRoadCrewBanner'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [for (final line in crew) Text(line, style: bodyStyle)],
  );

  /// The rows split into two columns at [half]: the first [half] rows left, the rest right.
  Widget _twoColumns(List<String> rows, int half, TextStyle bodyStyle) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (var i = 0; i < half; i++) _seatRow(i, rows[i], bodyStyle)],
        ),
      ),
      const SizedBox(width: ToySizes.space8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (var i = half; i < rows.length; i++) _seatRow(i, rows[i], bodyStyle)],
        ),
      ),
    ],
  );

  /// The row of seat [i], showing [row], keyed `stopSeat-<id>`.
  Widget _seatRow(int i, String row, TextStyle bodyStyle) => Padding(
    padding: const EdgeInsets.only(bottom: ToySizes.space8),
    child: Text(row, key: Key('stopSeat-${seats[i].id}'), style: bodyStyle),
  );

  /// The height, in frame px, of [lines] stacked at [widthPx] wide in [style], [gapPx] between them.
  double _heightPx(
    BuildContext context,
    List<String> lines,
    TextStyle style,
    double widthPx, {
    double gapPx = ToySizes.space8,
  }) {
    var total = 0.0;
    for (final line in lines) {
      final painter = TextPainter(
        text: TextSpan(text: line, style: style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout(maxWidth: widthPx);
      total += painter.height + gapPx;
      painter.dispose();
    }
    return total;
  }

  /// What a row says after the name: the player's choice once revealed, else whether they locked in.
  String _status(StopSeat seat, List<StopReveal>? reveals) {
    if (reveals == null) return seat.locked ? ShopText.lockedIn : ShopText.choosing;
    final mine = reveals.where((r) => r.playerId == seat.id).firstOrNull;
    if (mine == null) return ShopText.nothing;
    final what = switch (mine) {
      StopReveal(roadCrew: true) => ShopText.roadworks,
      StopReveal(openedGate: true) => ShopText.openGate,
      StopReveal(saved: true) => ShopText.save,
      StopReveal(builds: > 0) => ShopText.counted(
        ShopText.build,
        mine.builds,
        tileCost * mine.builds,
        ShopText.currency,
      ),
      _ => ShopText.nothing,
    };
    return mine.byDefault ? '$what${ShopText.byDefault}' : what;
  }
}
