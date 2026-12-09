import 'package:connection/connection.dart' show HostSnapshot;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;
import 'package:party_host/testing.dart' as party_test;

import 'support/host_app.dart';
import 'support/pump_app.dart';
import 'support/test_font.dart';

/// topbar1 Part B fix round 1, item 1: the host phone's start card, seen at four screens. The code pill stands right
/// after the title and meets nothing (not the status pill at the top center, not the rounds chips, not the corner
/// buttons).
const _screens = [
  ('852x393', Size(852, 393), false),
  ('640x360', Size(640, 360), false),
  ('568x320', Size(568, 320), false),
  ('1180x820', Size(1180, 820), true),
];

Finder _k(String key) => find.byKey(Key(key));

/// Where the drawn letters of [text] end, on screen (the Text widget's own box can be wider than its letters).
double _textRight(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  final boxes = paragraph.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: text.length));
  return paragraph.localToGlobal(Offset(boxes.last.right, 0)).dx;
}

void main() {
  setUpAll(loadHostFonts);
  setUpAll(loadPuzzles);
  setUpAll(loadIconFont);

  for (final (name, size, tablet) in _screens) {
    testWidgets('start card at $name: the code pill follows the title and meets nothing', (tester) async {
      // City Rush saved off: the first route is the night card.
      await pumpHostApp(tester, screen: size, tablet: tablet, saved: savedCityRushOff());
      final host = await enterHostMode(tester);
      await untilShown(tester, _k('nightStartCode'), 'The start card\'s code pill');
      await settle(tester);

      final code = tester.getRect(_k('nightStartCode'));
      final pill = tester.getRect(_k('statusPill'));
      final chips = tester.getRect(find.byType(party.RoundSegment));
      final corner = tester.getRect(_k('floatingCorner'));
      final titleRight = _textRight(tester, 'Party night');
      // ignore: avoid_print
      print('RECTS $name code=$code pill=$pill chips=$chips corner=$corner titleRight=$titleRight');

      expect(
        tester.renderObject<RenderParagraph>(find.text('Party night')).didExceedMaxLines,
        isFalse,
        reason: 'the title is whole at $name, not cut with an ellipsis',
      );
      expect(code.left, greaterThanOrEqualTo(titleRight), reason: 'the code pill follows the title');
      expect(code.left - titleRight, lessThan(40), reason: 'right after the title, as in picture S1');
      expect(code.overlaps(pill), isFalse, reason: 'code $code vs status pill $pill at $name');
      expect(code.overlaps(chips), isFalse, reason: 'code $code vs chips $chips at $name');
      expect(code.overlaps(corner), isFalse, reason: 'code $code vs corner $corner at $name');
      expect(chips.overlaps(pill), isFalse, reason: 'chips $chips vs status pill $pill at $name');
      expect(chips.overlaps(corner), isFalse, reason: 'chips $chips vs corner $corner at $name');

      await tester.runAsync(host.dispose);
    });

    // The code is random, so the pill's width must not depend on which digits it holds (a full check once failed by
    // 0.1 px with a wide code): every code that is one digit four times, each digit being the widest or narrowest of its
    // kind in some face, and a few mixed ones, with at least 2 px between the pill and the code.
    testWidgets('start card at $name: no 4-digit code makes the code pill meet the status pill', (tester) async {
      await pumpHostApp(
        tester,
        screen: size,
        tablet: tablet,
        saved: savedCityRushOff(),
        extra: [party.hostStateProvider.overrideWith(_CodeState.new)],
      );
      final host = await enterHostMode(tester);
      await untilShown(tester, _k('nightStartCode'), 'The start card\'s code pill');
      await settle(tester);

      final shown = hostContainer(tester).read(party.hostStateProvider.notifier) as _CodeState;
      final codes = [for (var d = 0; d < 10; d++) '$d$d$d$d', '0123', '9876', '1111', '8080', '0880'];
      final widths = <String, double>{};
      final tooClose = <String>[];
      var widest = 0.0;
      for (final code in codes) {
        shown.show(code);
        await tester.pump();
        final rect = tester.getRect(_k('nightStartCode'));
        final pill = tester.getRect(_k('statusPill'));
        widths[code] = rect.width;
        widest = rect.width > widest ? rect.width : widest;
        // ignore: avoid_print
        print('CODE $name $code code=$rect pill=$pill');
        if (pill.left - rect.right < 2) tooClose.add('code $code $rect vs status pill $pill');
        if (rect.overlaps(tester.getRect(find.byType(party.RoundSegment)))) {
          tooClose.add('code $code vs chips at $name');
        }
      }
      expect(tooClose, isEmpty, reason: 'at least 2 px between the code pill and the status pill at $name');
      final narrowest = widths.values.reduce((a, b) => a < b ? a : b);
      expect(widest - narrowest, lessThan(0.01), reason: 'the pill is as wide for every code at $name: $widths');

      await tester.runAsync(host.dispose);
    });
  }
}

/// The host state with the pairing code the test sets: the sample state, so the start card shows what it shows with
/// any host, and [show] changes the code the pill reads.
class _CodeState extends party.HostStateNotifier {
  @override
  party.HostViewState build() => _with('0427');

  /// Shows [code] in the start card.
  void show(String code) => state = _with(code);

  static party.HostViewState _with(String code) {
    final sample = party_test.sampleState();
    return party.HostViewState(
      hostName: sample.hostName,
      host: HostSnapshot(running: true, port: sample.host.port, pairingCode: code, controllers: const []),
      addresses: sample.addresses,
      advertise: sample.advertise,
      advertisedName: sample.advertisedName,
    );
  }
}
