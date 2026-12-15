import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show NightScoreboardScreen;
import 'package:party_host/src/city/art/city_house_sprites_provider.dart' show cityHouseSpriteLoaderProvider;
import 'package:party_host/src/look_providers.dart' show LookSettingsNotifier, lookSettingsProvider;
import 'package:party_host/src/look_settings.dart' show LookSettings;

import '../city/art/house_sprites_test.dart' show fixtureSprites;
import 'city_rig.dart';
import 'systest_support.dart';

/// The New look (test) switch on, with everything else as the defaults are.
final class _NewLookOn extends LookSettingsNotifier {
  @override
  LookSettings build() => super.build().copyWith(newLook: true);
}

void main() {
  systestWidgets('a City Rush night with the New look switch on and fixture sprites plays to its end screen', (
    tester,
  ) async {
    await playWholeNight(
      tester,
      5,
      mount: true,
      overrides: [
        lookSettingsProvider.overrideWith(_NewLookOn.new),
        cityHouseSpriteLoaderProvider.overrideWithValue(fixtureSprites),
      ],
    );
    expect(find.byType(NightScoreboardScreen), findsOneWidget, reason: 'the end screen is up');
  });
}
