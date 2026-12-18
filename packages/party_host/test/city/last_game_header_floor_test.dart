import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart' show Key, SizedBox, Text;
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_vote.dart';
import 'package:party_host/src/ui/city_face.dart' show CityStatusIcon, CityStatusIconKind;

import '../support/toy_fonts.dart';
import '../systest/city_rig.dart';
import '../systest/maphome_tv_support.dart';
import '../systest/systest_support.dart' show systestWidgets;

/// Md6 (cityread): City Rush's last-game header line ("Last game!", a bolt, "x2") keeps the TV text floor and the TV icon
/// floor after every scaling step, and the map home turns it on only when voting before the last game. The words are
/// written out here, not read from the code. The floors are 2.5 percent of the screen height (docs/kid-readability.md).

const _words = 'Last game!';
const _multiplier = 'x2';
const _headerKey = Key('mapHomeHeader');
const _lineKey = Key('mapHomeHeaderLine');

/// The factor a widget's own px are drawn at on the screen (the frame's and every FittedBox's scale together).
double _drawnScale(WidgetTester tester, Finder finder) =>
    tester.renderObject<RenderBox>(finder).getTransformTo(null).getMaxScaleOnAxis();

/// A five-game City Rush night with a vote, [games] whole games played (each stop finished).
Future<CityRig> _open(WidgetTester tester, int players, Size device, int games) async {
  final rig = await openTv(tester, players, picker: NightPicker.vote, device: device, overrides: gameScreenOverrides());
  rig.container
      .read(nightSettingsProvider.notifier)
      .update(
        const NightSettings(picker: NightPicker.vote, length: NightLength.five, cityRush: true, pool: {'bumperRound'}),
      );
  rig.container.read(nightVoteProvider.notifier).cancel();
  for (var game = 1; game <= games; game++) {
    await playGame(rig, game);
    await rig.finishStop(game, picks: everyoneSaves(rig));
  }
  return rig;
}

/// Opens the vote for [round] (the map home is voting while it runs); the returned future ends it. The night's flow
/// already opened this round's vote at its scoreboard and it ran out during the stop, so the test drops that settled
/// vote first and opens its own (run does nothing while the state holds the round).
Future<void> Function() _openVote(WidgetTester tester, CityRig rig, int round) {
  rig.container.read(nightVoteProvider.notifier).cancel();
  final run = rig.container.read(nightVoteProvider.notifier).run(round);
  return () async {
    for (final phone in rig.t.phones) {
      phone.vote(0);
    }
    await rig.t.elapse(const Duration(seconds: 6));
    await run;
    await tester.pump();
  };
}

Finder _bolt() => find.descendant(
  of: find.byKey(_headerKey),
  matching: find.byWidgetPredicate((w) => w is CityStatusIcon && w.kind == CityStatusIconKind.bolt),
);

void main() {
  setUpAll(loadLookFonts);
  setUpAll(loadMaterialIcons);

  for (final device in const [Size(1280, 720), Size(1280, 800), Size(1920, 1080)]) {
    for (final players in [4, 8]) {
      systestWidgets('the last-game header line meets the TV floors, $players players at '
          '${device.width.toInt()}x${device.height.toInt()}', (tester) async {
        final rig = await _open(tester, players, device, 4);
        final settle = _openVote(tester, rig, 5);
        await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 5));
        await tester.pump();
        final floor = 0.025 * device.height;
        final header = find.byKey(_headerKey);
        expect(header, findsOneWidget);

        final words = find.byKey(_lineKey);
        expect(tester.widget<Text>(words).data, _words);
        final wordsPx = tester.widget<Text>(words).style!.fontSize! * _drawnScale(tester, words);
        expect(wordsPx, greaterThanOrEqualTo(floor), reason: '"Last game!" drawn at $wordsPx lp, floor $floor');

        final times = find.descendant(of: header, matching: find.text(_multiplier));
        expect(times, findsOneWidget);
        final timesPx = tester.widget<Text>(times).style!.fontSize! * _drawnScale(tester, times);
        expect(timesPx, greaterThanOrEqualTo(floor), reason: '"x2" drawn at $timesPx lp, floor $floor');

        expect(_bolt(), findsOneWidget);
        final boltPx = tester.getSize(_bolt()).shortestSide * _drawnScale(tester, _bolt());
        expect(boltPx, greaterThanOrEqualTo(floor), reason: 'bolt drawn at $boltPx lp, floor $floor');
        expect(tester.takeException(), isNull);
        await settle();
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  systestWidgets('the header line is "Last game!" with the bolt only when voting before the last game', (tester) async {
    final rig = await _open(tester, 4, const Size(1920, 1080), 3);
    var settle = _openVote(tester, rig, 4);
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 4));
    await tester.pump();
    // Voting before game 4 of 5: not the last game.
    expect(tester.widget<Text>(find.byKey(_lineKey)).data, isNot(_words));
    expect(_bolt(), findsNothing);
    expect(find.descendant(of: find.byKey(_headerKey), matching: find.text(_multiplier)), findsNothing);
    await settle();

    // Voting before game 5 of 5: the last game.
    await playGame(rig, 4);
    await rig.finishStop(4, picks: everyoneSaves(rig));
    settle = _openVote(tester, rig, 5);
    await rig.t.until(() => rig.t.phones.every((p) => p.offers.isNotEmpty && p.offers.last.round == 5));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(_lineKey)).data, _words);
    expect(_bolt(), findsOneWidget);
    expect(find.descendant(of: find.byKey(_headerKey), matching: find.text(_multiplier)), findsOneWidget);
    await settle();
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
