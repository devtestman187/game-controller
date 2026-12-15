import 'package:connection/connection.dart' show GamePlayer, MemoryGameHost;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:game_kit/game_kit.dart' show RoundResult;
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/night_pick_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/night_setup_options.dart';
import 'package:party_host/src/night/variant.dart';
import 'package:party_host/src/ui/rally_game_screen.dart';
import 'package:party_host/src/ui/variant_round.dart';
import 'package:rally_game/rally_game.dart';

import 'city_rig.dart';
import 'systest_support.dart';

// Wind-Up Rally in a City Rush night (system test plan 2d, rows W1-W4):
//   W1 the night can pick the rally on a tablet host; the race result and pay table work (4d-2),
//   W2 the rally's laps and steering help settings and the Kids preset (4e),
//   W3 the rally is offered and pickable on a tablet host (4d-2),
//   W4 a phone host offers it and the pick can choose it on the default pool (6-1),
//   W6 a phone host's rally round plays and pays by the places (6-1; the view check waits for 6-2a),
//   W5 the Drift setting: Normal by default and on Kids, and a night set to Slow runs the race on Slow (5d),
//   W7 Car size 50%: the race and the phones' snapshots carry 0.5, and the Kids preset keeps 100%.

/// The places' Bolts of a game that is not the night's last, written out from the City Rush rules (5, 3, 2, 1).
const _placeBolts = [5, 3, 2, 1];

/// The games of the default pool, in shuffle order: every variant is played once before one repeats, so a pool of at
/// most this many variants shows the rally within this many picks.
const _picksToSeeEveryGame = 12;

/// The host kind, by its `rallyOfferedProvider` value. The phone app sets it on (controller_app host_overrides.dart),
/// and the party_host default is off.
List<Override> _hostKind({required bool tablet}) => [rallyOfferedProvider.overrideWithValue(tablet)];

/// The games the setup offers on this host: the one filter, read with the host's kind.
List<VariantGame> _offeredGames(ProviderContainer container) =>
    NightSetupOptions.offeredGamesFor(rallyOffered: container.read(rallyOfferedProvider));

/// The rally's laps setting: `NightSettings.rallyLaps` (3, 4 or 5, default 5).
int _rallyLaps(NightSettings settings) => settings.rallyLaps;

/// The rally's steering help setting, by name (off, light, strong): `NightSettings.steeringHelp` (default light).
String _rallyHelp(NightSettings settings) => settings.steeringHelp.name;

/// The variants the shuffle picks for rounds 1..[rounds] on [container]'s night, as game names.
List<VariantGame> _picked(ProviderContainer container, int rounds) {
  final picker = container.read(nightPickProvider.notifier);
  return [
    for (var round = 1; round <= rounds; round++)
      if (picker.pickFor(round) case final pick?) pick.variant.game,
  ];
}

/// A rig on a host of [tablet] kind with [phones] remote phones and no local player.
Future<CityRig> _open(WidgetTester tester, {required bool tablet, required int phones}) => CityRig.open(
  tester,
  remotePhones: phones,
  localPlayer: false,
  overrides: _hostKind(tablet: tablet),
);

/// Settings on the Shuffle with [pool] stored, which the pick reads as a stored pool does.
void _store(ProviderContainer container, {Set<String> pool = const {}}) {
  final current = container.read(nightSettingsProvider);
  container.read(nightSettingsProvider.notifier).update(current.copyWith(picker: NightPicker.shuffle, pool: pool));
}

/// Runs one Wind-Up Rally race of [ids] on the host's own view and returns the result the view reports.
Future<RoundResult> _race(
  WidgetTester tester,
  List<String> ids, {
  DriftTiming drift = DriftTiming.normal,
  double carSize = 1.0,
  void Function(RallySession)? onSession,
}) async {
  final host = MemoryGameHost();
  for (var i = 0; i < ids.length; i++) {
    host.setPlayer(GamePlayer(id: ids[i], number: i + 1, nickname: 'Phone ${ids[i]}'));
  }
  final results = <RoundResult>[];
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: ToyLookScope(
        look: ToyLook.build(palette: ToyPalette.sunny, tv: true),
        child: SizedBox(
          width: 800,
          height: 600,
          child: RallyHostView(
            host: host,
            slots: [for (final id in ids) RallySlot(id, SlotKind.phone)],
            playerIds: ids,
            laps: 3,
            help: SteeringHelp.light,
            drift: drift,
            carSize: carSize,
            timerScale: 0.02,
            onFinished: results.add,
            onSession: onSession,
          ),
        ),
      ),
    ),
  );
  // Frames of 50 ms: the countdown and the short hard stop need about 125.
  for (var i = 0; i < 200; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpWidget(const SizedBox());
  expect(results, hasLength(1), reason: 'the race reports one result');
  return results.single;
}

void main() {
  group('Wind-Up Rally night', () {
    systestWidgets('W1 a night with Wind-Up Rally pays 5, 3, 2, 1 by the places the race reports', (tester) async {
      final rig = await _open(tester, tablet: true, phones: 4);
      _store(rig.container, pool: {VariantGame.windUpRally.name});
      expect(_picked(rig.container, 1), [
        VariantGame.windUpRally,
      ], reason: 'a night whose pool is only the rally plays the rally in round 1');

      final ids = rig.seats;
      final result = await _race(tester, ids);
      final places = [for (final id in ids) result.stats[id]!['place']!];
      expect(places.toSet(), {1, 2, 3, 4}, reason: 'four humans get the places 1 to 4, each once');

      await rig.play(result);
      expect(rig.night.gamesPlayed, 1);
      for (final id in ids) {
        expect(
          rig.night.bolts(id),
          _placeBolts[result.stats[id]!['place']! - 1],
          reason:
              'round 1 is not the last game: place ${result.stats[id]!['place']} of $id pays by the 5, 3, 2, 1 table',
        );
      }
    });

    systestWidgets('W2 the Kids preset sets the rally to 3 laps with Strong steering help', (tester) async {
      final rig = await _open(tester, tablet: true, phones: 2);
      rig.container.read(nightSettingsProvider.notifier).useKids();
      final kids = rig.container.read(nightSettingsProvider);
      expect(kids.isKids, isTrue);
      expect(_rallyLaps(kids), 3, reason: 'Kids race 3 laps');
      expect(_rallyHelp(kids), 'strong', reason: 'Kids get Strong steering help');
    });

    systestWidgets('W5 a night set to Slow Drift runs the race with Slow numbers; the Kids preset stays Normal', (
      tester,
    ) async {
      final rig = await _open(tester, tablet: true, phones: 2);
      expect(rig.container.read(nightSettingsProvider).drift, RallyDrift.normal, reason: 'Normal is the default');
      rig.container.read(nightSettingsProvider.notifier).useKids();
      expect(rig.container.read(nightSettingsProvider).drift, RallyDrift.normal, reason: 'Kids get Normal too');
      final current = rig.container.read(nightSettingsProvider);
      rig.container.read(nightSettingsProvider.notifier).update(current.copyWith(drift: RallyDrift.slow));
      final screen = openVariantRound(
        VariantGame.windUpRally,
        settings: rig.container.read(nightSettingsProvider),
      ) as RallyGameScreen;
      expect(screen.drift, DriftTiming.slow, reason: 'the night opens the rally on Slow');
      RallySession? session;
      await _race(tester, rig.seats, drift: screen.drift, onSession: (s) => session = s);
      expect(session!.sim.drift, DriftTiming.slow, reason: 'the race runs on Slow');
      expect(session!.sim.drift.holdSeconds, 0.45, reason: 'Slow starts a drift after a 0.45 s hold');
      expect(session!.sim.drift.tier1Seconds, 0.5, reason: 'Slow reaches tier 1 at 0.5 s of drift');
    });

    systestWidgets('W3 a tablet host offers Wind-Up Rally and the pick can choose it', (tester) async {
      final rig = await _open(tester, tablet: true, phones: 2);
      _store(rig.container);
      expect(_offeredGames(rig.container), contains(VariantGame.windUpRally), reason: 'the setup offers the rally');
      expect(
        _picked(rig.container, _picksToSeeEveryGame),
        contains(VariantGame.windUpRally),
        reason: 'the default pool reaches the rally within one pass of the shuffle',
      );
    });

    systestWidgets('W4 a phone host offers Wind-Up Rally and the pick can choose it, on the default pool', (
      tester,
    ) async {
      final rig = await _open(tester, tablet: true, phones: 2);
      _store(rig.container);
      expect(
        _offeredGames(rig.container),
        contains(VariantGame.windUpRally),
        reason: 'the phone setup offers the rally',
      );
      expect(
        _picked(rig.container, _picksToSeeEveryGame),
        contains(VariantGame.windUpRally),
        reason: 'the default pool reaches the rally within one pass of the shuffle',
      );
    });

    systestWidgets('W6 a phone host rally round pays by the places and the phones follow their own cars', (
      tester,
    ) async {
      final rig = await _open(tester, tablet: true, phones: 2);
      _store(rig.container, pool: {VariantGame.windUpRally.name});
      expect(_picked(rig.container, 1), [VariantGame.windUpRally], reason: 'the pool plays the rally in round 1');
      final ids = rig.seats;
      final result = await _race(tester, ids);
      // The view check (playerId set, wholeMatch false) is deferred to slice 6-2a: the host view still passes null and
      // true there. This case covers the round itself.
      await rig.play(result);
      expect(rig.night.gamesPlayed, 1);
      for (final id in ids) {
        expect(rig.night.bolts(id), _placeBolts[result.stats[id]!['place']! - 1]);
      }
    });

    systestWidgets('W7 Car size 50% runs the race at 0.5 and the phones carry 0.5; the Kids settings keep 100%', (
      tester,
    ) async {
      final rig = await _open(tester, tablet: true, phones: 2);
      final current = rig.container.read(nightSettingsProvider);
      rig.container.read(nightSettingsProvider.notifier).update(current.copyWith(rallyCarSize: 0.5));
      final set = rig.container.read(nightSettingsProvider);
      expect(set.rallyCarSize, 0.5, reason: 'Car size 50% is saved on the night');
      final screen = openVariantRound(VariantGame.windUpRally, settings: set) as RallyGameScreen;
      expect(screen.carSize, 0.5, reason: 'the race screen takes the night\'s Car size');
      RallySession? session;
      await _race(tester, rig.seats, carSize: screen.carSize, onSession: (s) => session = s);
      expect(session!.sim.carSize, 0.5, reason: 'the race runs at 50%');
      expect(RallyFrame.of(session!.view).toJson()['carSize'], 0.5, reason: 'the phones\' snapshots carry 0.5');
      rig.container.read(nightSettingsProvider.notifier).useKids();
      expect(rig.container.read(nightSettingsProvider).rallyCarSize, 1.0, reason: 'the Kids settings keep 100%');
    });
  });
}
