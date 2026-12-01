import 'dart:math' as math;

import 'package:connection/connection.dart' show maxNicknameLength;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';

import 'support/all_looks.dart';

/// The key of one row's parts: the row itself, its name, its reason and its score.
Key _rowKey(int i) => Key('reasonRow-$i');
Key _nameKey(int i) => Key('reasonName-$i');
Key _reasonKey(int i) => Key('reasonLine-$i');
Key _totalKey(int i) => Key('reasonTotal-$i');

/// The three reasons a crown's row shows (DESIGN section 4), by name for the test titles.
const reasonTexts = <String, String>{
  'crownPlaza': NightText.crownPlaza,
  'crownPlazaBolts': NightText.crownPlazaBolts,
  'crownPlazaShared': NightText.crownPlazaShared,
};

/// The device sizes the host runs at, as `(width, height)` in device px.
const reasonSizes = <Size>[Size(960, 540), Size(960, 600), Size(640, 360), Size(1200, 540)];

/// How many crowned rows a card shows: one winner, a tie of two and the largest tie of four.
const reasonWinnerCounts = <int>[1, 2, 4];

/// How many rows stand behind the winners, so the last winner has a next row.
const _rowsBehind = 2;

/// The longest name the host keeps: the nickname rule's own limit, in its widest letter.
final reasonLongestName = 'W' * maxNicknameLength;

/// The card's own padding either side, in frame px: the scoreboard's `space24`.
const _cardPaddingPx = 24.0;

/// The frame's scale for a device: `min(W/960, H/540)` (DESIGN section 2).
double reasonScale(Size device) => math.min(device.width / 960, device.height / 540);

/// The key the render test finds the card's paint boundary by.
const reasonBoundaryKey = Key('reasonBoundary');

/// Mounts [winners] crowned rows, each with [reason] (or none), and two rows behind them, in the host frame and
/// [look] on the real sky (the card as the night's scoreboard draws it).
Future<void> pumpReasonRows(
  WidgetTester tester,
  HostLook look, {
  required Size device,
  required int winners,
  required String? reason,
}) async {
  final rows = <Widget>[
    for (var i = 0; i < winners + _rowsBehind; i++)
      ScoreRow(
        row: ScoreRowData(
          rank: i < winners ? 1 : i + 1,
          number: i % 4 + 1,
          name: reasonLongestName,
          points: i < winners ? 30 : 20 - 10 * (i - winners),
          tied: winners > 1 && i < winners,
          isWinner: i < winners,
          medal: i < winners ? ScoreRowMedal.gold : null,
          subtitle: i < winners ? reason : null,
        ),
        maxPoints: 30,
        keys: ScoreRowKeys(
          row: _rowKey(i),
          name: _nameKey(i),
          rank: Key('reasonRank-$i'),
          total: _totalKey(i),
          subtitle: _reasonKey(i),
        ),
        badgeMark: i < winners ? const NightCrown(size: 30) : null,
      ),
  ];
  await pumpHostLook(
    tester,
    look,
    size: device,
    framed: true,
    screen: RepaintBoundary(
      key: reasonBoundaryKey,
      child: ToyBackground(
        child: Material(
          type: MaterialType.transparency,
          // The card takes the frame's width less the gutters, as the night's scoreboard does.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(hostFrameGutterPx),
                child: ToyCard(
                  padding: const EdgeInsets.symmetric(horizontal: _cardPaddingPx),
                  popIn: false,
                  child: Column(mainAxisSize: MainAxisSize.min, children: rows),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The rects (device px) of one row's parts.
typedef _Parts = ({Rect row, Rect name, Rect bar, Rect total, Rect? reason});

_Parts _parts(WidgetTester tester, int i) {
  final row = find.byKey(_rowKey(i));
  final reason = find.byKey(_reasonKey(i));
  return (
    row: tester.getRect(row),
    name: tester.getRect(find.byKey(_nameKey(i))),
    bar: tester.getRect(find.descendant(of: row, matching: find.byKey(const Key('scoreRowBar')))),
    total: tester.getRect(find.byKey(_totalKey(i))),
    reason: reason.evaluate().isEmpty ? null : tester.getRect(reason),
  );
}

/// The area two rects share, in device px squared: 0 when they only touch or are apart.
double _overlap(Rect a, Rect b) {
  final shared = a.intersect(b);
  return shared.width > 0 && shared.height > 0 ? shared.width * shared.height : 0;
}

void main() {
  for (final MapEntry(key: reasonName, value: text) in reasonTexts.entries) {
    for (final device in reasonSizes) {
      final title = '$reasonName at ${device.width.toInt()}x${device.height.toInt()}';
      testWidgets('$title: the reason is read in full on one line under the bar, clear of every other part', (
        tester,
      ) async {
        final scale = reasonScale(device);
        await forEachLook(tester, (look) async {
          for (final winners in reasonWinnerCounts) {
            final where = '$title $look $winners winners';
            await pumpReasonRows(tester, look, device: device, winners: winners, reason: text);
            final plain = <_Parts>[];
            for (var i = 0; i < winners + _rowsBehind; i++) {
              plain.add(_parts(tester, i));
            }
            for (var i = 0; i < winners; i++) {
              final parts = plain[i];
              final reason = parts.reason!;

              // (a) one line, full text: the painter fits it, and the rendered text is as wide as the painter's.
              final paragraph = tester.renderObject<RenderParagraph>(find.byKey(_reasonKey(i)));
              final room = (parts.bar.right - reason.left) / scale;
              final painter = TextPainter(text: paragraph.text, textDirection: TextDirection.ltr, maxLines: 1)
                ..layout(maxWidth: room);
              expect(painter.didExceedMaxLines, isFalse, reason: '$where row $i: the text fits one line in $room px');
              expect(paragraph.didExceedMaxLines, isFalse, reason: '$where row $i: the rendered text is not cut');
              expect(
                reason.width / scale,
                closeTo(painter.width, 0.5),
                reason: '$where row $i: the rendered width is the full text\'s width ${painter.width}',
              );
              expect(reason.right, lessThanOrEqualTo(parts.bar.right + 0.01), reason: '$where row $i: ends by the bar');

              // (b) zero overlap with the bar, the score and the next row.
              final onBar = _overlap(reason, parts.bar);
              final onTotal = _overlap(reason, parts.total);
              final onNext = _overlap(reason, plain[i + 1].row);
              expect(onBar, 0, reason: '$where row $i: the reason clears the bar');
              expect(onTotal, 0, reason: '$where row $i: the reason clears the score');
              expect(onNext, 0, reason: '$where row $i: the reason stays in its row');
              expect(reason.top, greaterThanOrEqualTo(parts.row.top - 0.01), reason: '$where row $i: inside its row');
              expect(
                reason.bottom,
                lessThanOrEqualTo(parts.row.bottom + 0.01),
                reason: '$where row $i: inside its row',
              );
              expect(reason.left, closeTo(parts.name.left, 0.01), reason: '$where row $i: same left edge as the name');
            }

            // (c) rows unchanged: the same card with no reason has the same heights, bar and name column.
            await pumpReasonRows(tester, look, device: device, winners: winners, reason: null);
            for (var i = 0; i < winners + _rowsBehind; i++) {
              final bare = _parts(tester, i);
              final withReason = plain[i];
              final heightPx = i < winners ? scoreWinnerRowHeightPx : scoreRowHeightPx;
              expect(withReason.row.height / scale, closeTo(heightPx, 0.01), reason: '$where row $i: row height');
              expect(bare.row.height / scale, closeTo(heightPx, 0.01), reason: '$where row $i: bare row height');
              expect(withReason.bar.left, closeTo(bare.bar.left, 0.01), reason: '$where row $i: bar left');
              expect(withReason.bar.width, closeTo(bare.bar.width, 0.01), reason: '$where row $i: bar width');
              expect(withReason.name.left, closeTo(bare.name.left, 0.01), reason: '$where row $i: name left');
              expect(withReason.name.width, closeTo(bare.name.width, 0.01), reason: '$where row $i: name width');
              expect(bare.reason, isNull, reason: '$where row $i: (d) a row with no reason draws none');
            }
            expect(tester.takeException(), isNull, reason: where);
          }
        });
      });
    }
  }
}
