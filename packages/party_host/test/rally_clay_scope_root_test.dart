import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:rally_game/rally_game.dart' show RallyClayScope;

import 'support/fake_prefs.dart';

/// The clay look follows the New look switch alone.

final class _FixedLook extends LookSettingsNotifier {
  _FixedLook(this._settings);

  final LookSettings _settings;

  @override
  LookSettings build() => _settings;
}

/// Pumps the TV route root over a probe child and returns what the probe reads from [RallyClayScope].
Future<bool> _clayBelow(WidgetTester tester, {required bool switchOn}) async {
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      lookSettingsProvider.overrideWith(() => _FixedLook(LookSettings(newLook: switchOn))),
    ],
  );
  addTearDown(container.dispose);
  late bool clay;
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: CityBoardTimeRoot(
        child: Builder(
          builder: (context) {
            clay = RallyClayScope.of(context);
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  await tester.pump();
  return clay;
}

void main() {
  testWidgets('switch on: the board below gets clay', (tester) async {
    expect(await _clayBelow(tester, switchOn: true), isTrue);
  });

  testWidgets('switch off: the board below gets no clay', (tester) async {
    expect(await _clayBelow(tester, switchOn: false), isFalse);
  });
}
