import 'dart:async';

import 'package:controller/src/home/home_text.dart';
import 'package:controller/src/home/phone_home_screen.dart';
import 'package:controller/src/ui/controller_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' as party;

import 'support/pump_app.dart';

/// Look settings the test fixes by hand.
final class _FixedLook extends party.LookSettingsNotifier {
  _FixedLook(this._settings);

  final party.LookSettings _settings;

  @override
  party.LookSettings build() => _settings;
}

/// Opens Home on this phone, as a launch does, with the Look's Map time at [mapTime], and returns the board time the
/// title scene reads. The title is shown outside the host's Navigator, so only the app's own board time root can
/// give it a time: [party.ToyBoardTime.maybeOf] is null when no root is above it.
Future<party.ToyTime?> _titleBoardTime(WidgetTester tester, {required party.MapTime mapTime}) async {
  await pumpApp(
    tester,
    paired: true,
    saved: const {'showTips': false},
    extra: [party.lookSettingsProvider.overrideWith(() => _FixedLook(party.LookSettings(mapTime: mapTime)))],
  );
  unawaited(
    Navigator.of(tester.element(find.byType(ControllerScreen, skipOffstage: false).first))
        .push(MaterialPageRoute<void>(builder: (_) => const PhoneHomeScreen(fromLaunch: false))),
  );
  await settle(tester);
  expect(find.text(HomeText.joinGame), findsOneWidget, reason: 'Home is up');
  final title = find.byType(party.TitleScene);
  expect(title, findsOneWidget, reason: 'Home draws the title scene as its background');
  return party.ToyBoardTime.maybeOf(tester.element(title));
}

void main() {
  testWidgets("the phone's title draws day when the Look's map time is day", (tester) async {
    final time = await _titleBoardTime(tester, mapTime: party.MapTime.day);
    expect(time, party.ToyTime.day, reason: 'the app root gives the title the time; no root is night, never null');
  });

  testWidgets("the phone's title draws night when the Look's map time is night", (tester) async {
    final time = await _titleBoardTime(tester, mapTime: party.MapTime.night);
    expect(time, isNotNull, reason: 'the app root is above the title');
    expect(time, party.ToyTime.night);
  });
}
