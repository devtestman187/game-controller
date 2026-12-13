import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart' show rallyOfferedProvider;
import 'package:party_host/src/night/night_pick.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_setup_options.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:puzzle_game/puzzle_game.dart' show Level;

// Slice 4d-2: Wind-Up Rally is playable, but only on a host that offers it (a tablet). The one filter is
// `playableGames`; the setup options and the pick both read it.
void main() {
  group('Wind-Up Rally offer filter', () {
    test('the provider says no by default', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(rallyOfferedProvider), isFalse);
    });

    test('a phone host removes the rally from the playable games; a tablet host keeps it', () {
      expect(playableGames(rallyOffered: false), {VariantGame.shapeRace, VariantGame.bumperRound});
      expect(playableGames(rallyOffered: true), {
        VariantGame.shapeRace,
        VariantGame.bumperRound,
        VariantGame.windUpRally,
      });
    });

    test('the setup offers the rally on a tablet only, in enum order', () {
      expect(NightSetupOptions.offeredGamesFor(rallyOffered: false), [VariantGame.shapeRace, VariantGame.bumperRound]);
      expect(NightSetupOptions.offeredGamesFor(rallyOffered: true), [
        VariantGame.shapeRace,
        VariantGame.bumperRound,
        VariantGame.windUpRally,
      ]);
    });

    test('an empty (default) pool turns the rally on for a tablet and not for a phone', () {
      const settings = NightSettings();
      expect(NightSetupOptions.gamesOn(settings, rallyOffered: true), contains(VariantGame.windUpRally));
      // No argument is the phone host: the rally is not offered unless a host says so.
      expect(NightSetupOptions.gamesOn(settings), isNot(contains(VariantGame.windUpRally)));
    });

    test('a stored pool naming the rally never turns it on for a phone', () {
      const settings = NightSettings(pool: {'windUpRally', 'bumperRound'});
      expect(NightSetupOptions.gamesOn(settings), {VariantGame.bumperRound});
      expect(NightSetupOptions.gamesOn(settings, rallyOffered: true), {
        VariantGame.bumperRound,
        VariantGame.windUpRally,
      });
    });

    test('the launch list holds the rally on its one track, at the Easy tier the owner rated it', () {
      final rally = launchVariants((_) => Level.medium).where((v) => v.game == VariantGame.windUpRally).toList();
      expect(rally, hasLength(1));
      expect(rally.single.id, 'windUpRally:$windUpRallyMapId');
      expect(rally.single.tier, Level.easy);
    });

    test('toggling the rally on a phone changes nothing; on a tablet it turns it off and on', () {
      const all = NightSettings();
      Level tier(String _) => Level.medium;
      expect(NightSetupOptions.togglePoolGame(all, VariantGame.windUpRally, tier), all);
      final off = NightSetupOptions.togglePoolGame(all, VariantGame.windUpRally, tier, rallyOffered: true);
      expect(NightSetupOptions.gamesOn(off, rallyOffered: true), {VariantGame.shapeRace, VariantGame.bumperRound});
      final on = NightSetupOptions.togglePoolGame(off, VariantGame.windUpRally, tier, rallyOffered: true);
      expect(NightSetupOptions.gamesOn(on, rallyOffered: true), contains(VariantGame.windUpRally));
    });
  });
}
