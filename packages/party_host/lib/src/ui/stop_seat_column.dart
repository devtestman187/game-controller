import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/stop_cards.dart';
import '../text/shop_text.dart';
import 'city_stop_view.dart';
import 'host_frame.dart';

/// The smallest text the column shows, in real dp (device logical px): a landscape phone at 0.667 dp per frame
/// px would draw 22 px type at 14.7 dp; the floor keeps a smaller scale readable.
const _minTextDp = 12.0;

/// The most columns full rows go to: a third would wrap every row to three lines, no shorter than two.
const _maxFullColumns = 2;

/// The most columns compact rows go to: one line each, so three columns are shortest on the short phone-host
/// body while a name still reads before its ellipsis.
const _maxCompactColumns = 3;

/// How the seat rows are laid out: [isCompact] rows are one line each (name and a short status), in [columns]
/// columns, [listPx] tall in all, crew banner included.
class _Plan {
  const _Plan({required this.isCompact, required this.columns, required this.listPx});

  final bool isCompact;
  final int columns;
  final double listPx;
}

/// How [_stackPx] spaces and cuts its lines: [gapPx] between them, and at most [maxLines] each, null for no cap.
class _Stack {
  const _Stack({this.gapPx = ToySizes.space8, this.maxLines});

  final double gapPx;
  final int? maxLines;
}

/// One row per seat; the rows scroll only when even the shortest layout does not fit.
///
/// The rows read in full ("Ann: Build 2 = 6 Bolts (by default)") while they fit the height given; else each is
/// one compact line ("Ann: Build 2*"), and in two columns when that is shorter.
class StopSeatColumn extends StatelessWidget {
  /// Creates the column: one row per [seats] and, once the stop is over, each player's choice in [reveal];
  /// [tileCost] prices a Build.
  const StopSeatColumn({
    super.key,
    required this.seats,
    required this.reveal,
    required this.tileCost,
    this.gateLines = const [],
  });

  /// The players, one row each, keyed `stopSeat-<id>`.
  final List<StopSeat> seats;

  /// What each player did, or null while the stop is still open.
  final List<StopReveal>? reveal;

  /// What one Build tile costs, in Bolts.
  final int tileCost;

  /// What the gate did, one line each, shown above the rows in the scrolling area (key `stopGateReveal`); empty for
  /// none. Each line is cut to one row, so a long name ends in an ellipsis. They neither change the layout picked nor
  /// the height asked for: they scroll with the rows, so the map never gives up height for them.
  final List<String> gateLines;

  /// The height, in frame px, the column needs at [widthPx] wide: its full-text layout if that stays within
  /// [maxPx], else the first compact one that does, else the shortest there is.
  double heightPx(BuildContext context, double widthPx, double maxPx) => _plan(context, widthPx, maxPx).listPx;

  TextStyle _style(BuildContext context, TextStyle base) {
    final scale = HostFrameInfo.maybeOf(context)?.scale ?? 1.0;
    final color = ToyLookScope.of(context).colors.onBackground;
    return base.copyWith(color: color, fontSize: math.max(base.fontSize ?? 0, _minTextDp / scale));
  }

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, constraints) => _seatList(context, constraints));

  /// The names of the seats whose player went road crew in the reveal.
  List<String> _crewNames() {
    final crewIds = {
      for (final r in reveal ?? const <StopReveal>[])
        if (r.roadCrew) r.playerId,
    };
    return [
      for (final seat in seats)
        if (crewIds.contains(seat.id)) seat.name,
    ];
  }

  List<String> _rows({required bool isCompact}) => [
    for (final seat in seats) ShopText.row(seat.name, _status(seat, isCompact: isCompact)),
  ];

  /// The first layout whose height is within [maxListPx]: full rows in one column, in two, then compact rows in
  /// one, in two; else the shortest of them.
  _Plan _plan(BuildContext context, double widthPx, double maxListPx) {
    final style = _style(context, ToyType.frame.body);
    final crew = [for (final name in _crewNames()) ShopText.roadCrewBanner(name)];
    final crewPx = crew.isEmpty
        ? 0.0
        : _stackPx(context, crew, style, widthPx, const _Stack(gapPx: 0)) + ToySizes.space8;
    final plans = <_Plan>[];
    for (final isCompact in [false, true]) {
      final rows = _rows(isCompact: isCompact);
      for (var columns = 1; columns <= (isCompact ? _maxCompactColumns : _maxFullColumns); columns++) {
        final perColumn = (rows.length + columns - 1) ~/ columns;
        final columnPx = (widthPx - ToySizes.space8 * (columns - 1)) / columns;
        var tallestPx = 0.0;
        for (var start = 0; start < rows.length; start += perColumn) {
          final part = rows.sublist(start, math.min(start + perColumn, rows.length));
          final partPx = _stackPx(
            context,
            part,
            style,
            columnPx,
            _Stack(
              gapPx: _rowGapPx(isCompact: isCompact),
              maxLines: isCompact ? 1 : null,
            ),
          );
          tallestPx = math.max(tallestPx, partPx);
        }
        plans.add(_Plan(isCompact: isCompact, columns: columns, listPx: crewPx + tallestPx));
      }
    }
    return plans.firstWhere(
      (p) => p.listPx <= maxListPx,
      orElse: () => plans.reduce((a, b) => b.listPx < a.listPx ? b : a),
    );
  }

  /// The crew banner over the scrolling rows, which sit in the plan's one or two columns.
  Widget _seatList(BuildContext context, BoxConstraints constraints) {
    final style = _style(context, ToyType.frame.body);
    final plan = _plan(context, constraints.maxWidth, constraints.maxHeight);
    final rows = _rows(isCompact: plan.isCompact);
    final crew = [for (final name in _crewNames()) ShopText.roadCrewBanner(name)];
    final perColumn = (rows.length + plan.columns - 1) ~/ plan.columns;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (crew.isNotEmpty) ...[_crewBanner(crew, style), const SizedBox(height: ToySizes.space8)],
          if (gateLines.isNotEmpty) ...[_gateReveal(style), const SizedBox(height: ToySizes.space8)],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var start = 0; start < rows.length; start += perColumn) ...[
                if (start > 0) const SizedBox(width: ToySizes.space8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = start; i < math.min(start + perColumn, rows.length); i++)
                        _seatRow(
                          i,
                          rows[i],
                          style,
                          isCompact: plan.isCompact,
                          isLast: i == math.min(start + perColumn, rows.length) - 1,
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  /// The road crew lines, in one block keyed `stopRoadCrewBanner`.
  Widget _crewBanner(List<String> crew, TextStyle style) => Column(
    key: const Key('stopRoadCrewBanner'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [for (final line in crew) Text(line, style: style)],
  );

  /// The gate lines, one row each, in one block keyed `stopGateReveal`.
  Widget _gateReveal(TextStyle style) => Column(
    key: const Key('stopGateReveal'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [for (final line in gateLines) Text(line, style: style, maxLines: 1, overflow: TextOverflow.ellipsis)],
  );

  /// The gap under a row, in frame px: compact rows stand closer so one more fits a short column.
  double _rowGapPx({required bool isCompact}) => isCompact ? ToySizes.space4 : ToySizes.space8;

  /// The row of seat [i], showing [row], keyed `stopSeat-<id>`; a compact row is one line ending in an ellipsis.
  Widget _seatRow(int i, String row, TextStyle style, {required bool isCompact, required bool isLast}) => Padding(
    padding: EdgeInsets.only(bottom: isLast ? 0 : _rowGapPx(isCompact: isCompact)),
    child: Text(
      row,
      key: Key('stopSeat-${seats[i].id}'),
      style: style,
      maxLines: isCompact ? 1 : null,
      overflow: isCompact ? TextOverflow.ellipsis : TextOverflow.clip,
    ),
  );

  /// The height, in frame px, of [lines] stacked at [widthPx] wide in [style], spaced and cut as [stack] says.
  double _stackPx(BuildContext context, List<String> lines, TextStyle style, double widthPx, _Stack stack) {
    var total = stack.gapPx * (lines.length - 1);
    for (final line in lines) {
      total += _textPx(context, line, style, widthPx, maxLines: stack.maxLines);
    }
    return total;
  }

  double _textPx(BuildContext context, String text, TextStyle style, double widthPx, {int? maxLines}) {
    final painter = TextPainter(
      // The Text widget merges the ambient style under its own, so the measure does the same.
      text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: maxLines,
      ellipsis: maxLines == null ? null : '…',
    )..layout(maxWidth: widthPx);
    final heightPx = painter.height;
    painter.dispose();
    return heightPx;
  }

  /// What a row says after the name: the player's choice once revealed, else whether they locked in. A compact
  /// status is a word or two with no cost, and a trailing `*` for a default.
  String _status(StopSeat seat, {required bool isCompact}) {
    final reveals = reveal;
    if (reveals == null) {
      if (isCompact) return seat.locked ? ShopText.compactReady : ShopText.compactChoosing;
      return seat.locked ? ShopText.lockedIn : ShopText.choosing;
    }
    final mine = reveals.where((r) => r.playerId == seat.id).firstOrNull;
    if (mine == null) return ShopText.nothing;
    final what = switch (mine) {
      StopReveal(roadCrew: true) => ShopText.roadworks,
      StopReveal(openedGate: true) => isCompact ? ShopText.compactGate : ShopText.openGate,
      StopReveal(saved: true) => isCompact ? ShopText.compactSave : ShopText.save,
      StopReveal(builds: > 0) =>
        isCompact
            ? ShopText.compactBuild(mine.builds)
            : ShopText.counted(ShopText.build, mine.builds, tileCost * mine.builds, ShopText.currency),
      _ => ShopText.nothing,
    };
    if (!mine.byDefault) return what;
    return '$what${isCompact ? ShopText.compactByDefault : ShopText.byDefault}';
  }
}
