import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/night/night_pick.dart';
import 'package:party_host/src/night/night_setup_options.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/text/night_setup_text.dart';
import 'package:party_host/src/text/variant_text.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

void main() {
  group('Wind-Up Rally variant (slice 4d-1, not playable yet)', () {
    test('its texts compile and name the game', () {
      expect(NightSetupText.gameName(VariantGame.windUpRally), 'Wind-Up Rally');
      const rally = Variant(game: VariantGame.windUpRally, tier: Level.easy, mapId: windUpRallyMapId);
      expect(variantDetail(rally), 'Wind-Up Rally');
      expect(variantLabel(rally), startsWith('Wind-Up'));
      expect(variantLabel(rally).length, lessThanOrEqualTo(maxVariantLabelLength));
    });

    test('it is not in the playable games, the offered games or the launch list', () {
      expect(nightPlayableGames, isNot(contains(VariantGame.windUpRally)));
      expect(NightSetupOptions.offeredGames, isNot(contains(VariantGame.windUpRally)));
      final launch = launchVariants((_) => Level.easy);
      expect(launch.where((v) => v.game == VariantGame.windUpRally), isEmpty);
    });
  });
}
