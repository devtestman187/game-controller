import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:rally_game/rally_game.dart' show RallyArt, RallyClayScope;

import 'support/fake_prefs.dart';

/// The clay look follows the New look switch alone: it does not wait for the sprite art to load, and a failed art load
/// does not turn it off.

final class _FixedLook extends LookSettingsNotifier {
  _FixedLook(this._settings);

  final LookSettings _settings;

  @override
  LookSettings build() => _settings;
}

enum _Art { loading, failed }

/// Pumps the TV route root over a probe child and returns what the probe reads from [RallyClayScope].
Future<bool> _clayBelow(WidgetTester tester, {required bool switchOn, required _Art art}) async {
  final never = Completer<RallyArt>();
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      lookSettingsProvider.overrideWith(() => _FixedLook(LookSettings(newLook: switchOn))),
      rallyArtLoaderProvider.overrideWithValue(
        art == _Art.loading ? () => never.future : () async => throw StateError('no art'),
      ),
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
  for (final art in _Art.values) {
    testWidgets('switch on, art ${art.name}: the board below gets clay', (tester) async {
      expect(await _clayBelow(tester, switchOn: true, art: art), isTrue);
    });

    testWidgets('switch off, art ${art.name}: the board below gets no clay', (tester) async {
      expect(await _clayBelow(tester, switchOn: false, art: art), isFalse);
    });
  }
}
