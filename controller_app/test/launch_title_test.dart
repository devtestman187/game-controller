import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:controller/src/home/home_text.dart';
import 'package:controller/src/home/launch_title.dart';
import 'package:controller/src/home/phone_home_screen.dart';
import 'package:controller/src/ui/controller_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';

/// The launch's title beat (startseq slice 3): how long it holds, and Home's background.
void main() {
  final title = find.byType(party.TitleScene);

  /// Pumps 50 ms at a time and returns the fake time (since the app's first frame) at which the title is gone.
  Future<Duration> untilTitleGone(WidgetTester tester, {Duration from = Duration.zero}) async {
    var at = from;
    while (title.evaluate().isNotEmpty && at < const Duration(seconds: 5)) {
      await tester.pump(const Duration(milliseconds: 50));
      at += const Duration(milliseconds: 50);
    }
    return at;
  }

  testWidgets('the beat holds at least 0.8 s when the reconnect answers at once', (tester) async {
    await pumpApp(tester, paired: true, launchTitle: const Duration(milliseconds: 800));
    // pumpApp spent 0.5 s.
    final gone = await untilTitleGone(tester, from: const Duration(milliseconds: 500));
    expect(gone, greaterThanOrEqualTo(const Duration(milliseconds: 800)));
    expect(gone, lessThanOrEqualTo(const Duration(milliseconds: 1300)), reason: '0.8 s plus a 0.3 s fade, and a frame');
  });

  testWidgets('the beat lasts at most the reconnect cap plus 0.8 s', (tester) async {
    await pumpApp(
      tester,
      paired: true,
      reconnectWait: const Duration(seconds: 1),
      launchTitle: const Duration(milliseconds: 800),
    );
    final gone = await untilTitleGone(tester, from: const Duration(milliseconds: 500));
    expect(gone, greaterThanOrEqualTo(const Duration(seconds: 1)), reason: 'it waited for the reconnect answer');
    expect(gone, lessThanOrEqualTo(const Duration(milliseconds: 1800)));
  });

  test('the native splash files carry the one plain color, with no image and no dark variant', () {
    // Expected values are the spec's: day grass green 7ACB5A, as the city's sunny ground draws it.
    expect(launchSplashColor, const Color(0xFF7ACB5A));
    const res = 'android/app/src/main/res';
    expect(File('$res/values/launch_colors.xml').readAsStringSync(), contains('#7ACB5A'));
    for (final file in ['$res/drawable/launch_background.xml', '$res/drawable-v21/launch_background.xml']) {
      final xml = File(file).readAsStringSync();
      expect(xml, contains('@color/launch_splash'), reason: file);
      expect(xml, isNot(contains('white')), reason: file);
    }
    for (final file in ['$res/values-v31/styles.xml', '$res/values-night-v31/styles.xml']) {
      final xml = File(file).readAsStringSync();
      expect(xml, contains('windowSplashScreenBackground">@color/launch_splash'), reason: file);
      expect(xml, contains('windowSplashScreenAnimatedIcon">@mipmap/ic_launcher'), reason: file);
    }
    final night = File('$res/values-night/styles.xml').readAsStringSync();
    expect(night, contains('@color/launch_splash'));
    expect(night, isNot(contains('?android:colorBackground')), reason: 'no black');
    final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard').readAsStringSync();
    expect(storyboard, isNot(contains('imageView')));
    expect(storyboard, contains('red="0.478'));
  });

  test("an iPhone's launch picture is the new game's paper, every other iOS device's is still the green", () {
    final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard').readAsStringSync();
    expect(storyboard, contains('<color key="backgroundColor" name="LaunchColor"/>'));
    final file = File('ios/Runner/Assets.xcassets/LaunchColor.colorset/Contents.json');
    final colors = (jsonDecode(file.readAsStringSync()) as Map<String, Object?>)['colors']! as List<Object?>;
    final byDevice = {
      for (final entry in colors.cast<Map<String, Object?>>())
        entry['idiom']: (entry['color']! as Map<String, Object?>)['components'],
    };
    // fff6e4 is PAPER in newgame/scripts/style.gd; 7ACB5A is the green of the test above.
    expect(byDevice, {
      'universal': {'red': '0x7A', 'green': '0xCB', 'blue': '0x5A', 'alpha': '1.000'},
      'iphone': {'red': '0xFF', 'green': '0xF6', 'blue': '0xE4', 'alpha': '1.000'},
    });
  });

  testWidgets('the harness zeroes the minimum: no title beat on the pad', (tester) async {
    await pumpApp(tester, paired: true);
    expect(title, findsNothing);
  });

  for (final (name, hour, palette) in [('sunny', 12, party.ToyPalette.sunny), ('night', 22, party.ToyPalette.night)]) {
    testWidgets('Home\'s background is the title scene at home, in the $name look', (tester) async {
      await pumpApp(tester, paired: true, saved: const {'showTips': false}, clock: () => DateTime(2026, 11, 8, hour));
      unawaited(
        Navigator.of(tester.element(find.byType(ControllerScreen, skipOffstage: false).first))
            .push(MaterialPageRoute<void>(builder: (_) => const PhoneHomeScreen(fromLaunch: false))),
      );
      await settle(tester);
      expect(find.text(HomeText.joinGame), findsOneWidget);
      expect(title, findsOneWidget);
      expect(tester.widget<party.TitleScene>(title).stage, party.TitleStage.home);
      final container = ProviderScope.containerOf(tester.element(title));
      expect(container.read(party.toyLookProvider).palette, palette);
    });
  }
}
