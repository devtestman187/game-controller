import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/night_pick.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_setup_options.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/text/night_setup_text.dart';
import 'package:party_host/src/text/variant_text.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

void main() {
  group('Wind-Up Rally variant (slices 4d-1 and 4d-2)', () {
    test('its texts compile and name the game', () {
      expect(NightSetupText.gameName(VariantGame.windUpRally), 'Wind-Up Rally');
      const rally = Variant(game: VariantGame.windUpRally, tier: Level.easy, mapId: windUpRallyMapId);
      expect(variantDetail(rally), 'Wind-Up Rally');
      expect(variantLabel(rally), startsWith('Wind-Up'));
      expect(variantLabel(rally).length, lessThanOrEqualTo(maxVariantLabelLength));
    });

    test('it is in the playable games, the offered games and the launch list (slice 4d-2)', () {
      expect(nightPlayableGames, contains(VariantGame.windUpRally));
      expect(NightSetupOptions.offeredGames, contains(VariantGame.windUpRally));
      final launch = launchVariants((_) => Level.easy);
      expect(launch.where((v) => v.game == VariantGame.windUpRally), hasLength(1));
    });

    test('the owner rated it Easy (Dec 13), whatever the map library says', () {
      expect(windUpRallyTier, Level.easy);
      for (final rated in [Level.easy, Level.medium, Level.hard]) {
        final rally = launchVariants((_) => rated).singleWhere((v) => v.game == VariantGame.windUpRally);
        expect(rally.tier, Level.easy, reason: 'the map library rated $rated; the rally ignores it');
        expect(rally.isKind, isTrue);
      }
    });

    test('a Kids night can pick it', () {
      final kept = variantPool(launchVariants((_) => Level.medium), NightSettings.kids);
      expect([for (final v in kept) v.id], contains('windUpRally:loop_a'));
    });
  });
}
