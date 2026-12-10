import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/text/night_lobby_text.dart';
import 'package:party_host/src/text/night_setup_text.dart';
import 'package:party_host/src/text/night_text.dart';

import '../../support/lobby_harness.dart';

/// The lobby's three footer labels are whole at a landscape phone and a laptop size: each label's own width fits the
/// inside of its button, and none is cut short with an ellipsis. Display here shows the lobby with no player yet (the
/// waiting label); Play here shows it with players joined (the start label).
void main() {
  /// Pumps the lobby with [players] joined on a device of [physical] pixels at [ratio] device pixels per logical pixel.
  Future<void> pumpOnDevice(
    WidgetTester tester, {
    required int players,
    required Size physical,
    required double ratio,
  }) async {
    await pumpLobby(tester, players: players, size: physical / ratio);
    tester.view.devicePixelRatio = ratio;
    tester.view.physicalSize = physical;
    await tester.pump(const Duration(seconds: 1));
  }

  /// Checks each footer button's label: it is not cut short, and it is drawn inside its button.
  void expectFooterLabelsFit(WidgetTester tester, Map<Key, String> labels) {
    for (final entry in labels.entries) {
      final button = find.byKey(entry.key);
      expect(button, findsOneWidget, reason: '${entry.key}');
      final text = find.descendant(of: button, matching: find.text(entry.value));
      expect(text, findsOneWidget, reason: '${entry.key} label "${entry.value}"');
      final paragraph = tester.renderObject<RenderParagraph>(text);
      final painter = TextPainter(
        text: paragraph.text,
        textDirection: paragraph.textDirection,
        textScaler: paragraph.textScaler,
      )..layout();
      final naturalWidth = painter.width;
      painter.dispose();
      expect(
        paragraph.size.width,
        greaterThanOrEqualTo(naturalWidth - 0.5),
        reason: '${entry.key} label "${entry.value}" is cut short with an ellipsis',
      );
      final buttonRect = tester.getRect(button);
      final textRect = tester.getRect(text);
      expect(
        textRect.left >= buttonRect.left - 0.5 && textRect.right <= buttonRect.right + 0.5,
        isTrue,
        reason: '${entry.key} label "${entry.value}" $textRect is outside its button $buttonRect',
      );
    }
  }

  const devices = [
    (name: '1920x1080 at 2.0', physical: Size(1920, 1080), ratio: 2.0),
    (name: '2400x1080 at 2.5', physical: Size(2400, 1080), ratio: 2.5),
  ];

  for (final device in devices) {
    testWidgets('Display here: the waiting label fits on ${device.name}', (tester) async {
      await pumpOnDevice(tester, players: 0, physical: device.physical, ratio: device.ratio);
      expectFooterLabelsFit(tester, {
        lobbyOtherGamesKey: NightLobbyText.otherGames,
        lobbySettingsKey: NightLobbyText.settings,
        lobbyStartKey: NightText.waitingForPlayer,
      });
    });

    testWidgets('Play here: the start label fits on ${device.name}', (tester) async {
      await pumpOnDevice(tester, players: 3, physical: device.physical, ratio: device.ratio);
      expectFooterLabelsFit(tester, {
        lobbyOtherGamesKey: NightLobbyText.otherGames,
        lobbySettingsKey: NightLobbyText.settings,
        lobbyStartKey: NightSetupText.startTheNight,
      });
    });
  }
}
