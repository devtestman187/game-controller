import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/night_pick.dart';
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
  });
}
