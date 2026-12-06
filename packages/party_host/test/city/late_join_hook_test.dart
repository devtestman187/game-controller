import 'package:connection/connection.dart' show GamePlayer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/late_join.dart';
import 'package:party_host/src/night/night_flow.dart' show NightStage;
import 'package:party_host/src/night/night_flow_controller.dart';
import 'package:party_host/src/night/night_flow_provider.dart';
import 'package:party_host/src/night/night_settings.dart';

import '../support/fake_prefs.dart';
import '../support/night_harness.dart';

/// Settings the test sets by hand, so the night starts as the test says.
final class _CitySettings extends NightSettingsNotifier {
  @override
  NightSettings build() => const NightSettings(length: NightLength.five, cityRush: true);
}

/// Calls [admitLatePlayers] with the provider's own ref, as the stop and the how-to cards do.
final _admit = Provider<List<String> Function()>(
  (ref) =>
      () => admitLatePlayers(ref),
);

/// What a round start sees: the ids seated in the City night when the host reads its seats.
final class _SeatReader implements NightRoundHooks {
  _SeatReader(this._container);

  final ProviderContainer _container;
  final List<List<String>> seatsRead = [];

  @override
  bool startRound(int round, bool lastRound) {
    seatsRead.add(List.of(_container.read(cityNightProvider)!.playerIds));
    return true;
  }

  @override
  void replaceRound(int round, {required bool sameGame}) {}
}

/// A City Rush night started on [first] players; the roster is the returned one.
({ProviderContainer container, TestRoster roster}) _night(List<GamePlayer> first, {bool cityRush = true}) {
  final container = ProviderContainer(
    overrides: [
      prefsProvider.overrideWithValue(FakePrefs()),
      gamePlayersProvider.overrideWith(TestRoster.new),
      nightSettingsProvider.overrideWith(cityRush ? _CitySettings.new : NightSettingsNotifier.new),
    ],
  );
  addTearDown(container.dispose);
  final roster = container.read(gamePlayersProvider.notifier) as TestRoster;
  roster.put(first);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  return (container: container, roster: roster);
}

GamePlayer _p(int n, {bool away = false}) => GamePlayer(id: 'p$n', number: n, away: away);

void main() {
  group('admitLatePlayers', () {
    test('adds each connected phone not in the night, in roster order, and returns their ids', () {
      final (:container, :roster) = _night([_p(1), _p(2), _p(3)]);
      roster.put([_p(1), _p(2), _p(3), _p(5), _p(4)]);
      final added = container.read(_admit)();
      expect(added, ['p5', 'p4'], reason: 'roster order, not id order');
      expect(container.read(cityNightProvider)!.playerIds, ['p1', 'p2', 'p3', 'p5', 'p4']);
      expect(container.read(_admit)(), isEmpty, reason: 'a second call finds nobody new');
    });

    test('skips a phone that is away', () {
      final (:container, :roster) = _night([_p(1), _p(2), _p(3)]);
      roster.put([_p(1), _p(2), _p(3), _p(4, away: true), _p(5)]);
      expect(container.read(_admit)(), ['p5']);
      expect(container.read(cityNightProvider)!.playerIds, isNot(contains('p4')));
    });

    test('a ninth phone watches: no error, no token', () {
      final (:container, :roster) = _night([_p(1), _p(2), _p(3)]);
      roster.put([for (var n = 1; n <= 9; n++) _p(n)]);
      final added = container.read(_admit)();
      expect(added, ['p4', 'p5', 'p6', 'p7', 'p8']);
      final night = container.read(cityNightProvider)!;
      expect(night.playerIds, hasLength(8));
      expect(night.tokenOf('p9'), isNull);
    });

    test('does nothing on a Quick night', () {
      final (:container, :roster) = _night([_p(1), _p(2), _p(3)], cityRush: false);
      roster.put([_p(1), _p(2), _p(3), _p(4)]);
      expect(container.read(cityNightProvider), isNull);
      expect(container.read(_admit)(), isEmpty);
    });
  });

  group('the how-to card admits before the round reads its seats', () {
    test('a phone that joined in the opening is seated when round 1 starts', () {
      final (:container, :roster) = _night([_p(1), _p(2), _p(3)]);
      final flow = container.read(nightFlowControllerProvider)!;
      final seats = _SeatReader(container);
      flow.hooks = seats;
      flow.begin();
      roster.put([_p(1), _p(2), _p(3), _p(4)]);
      expect(flow.flow.stage, NightStage.setup);
      expect(container.read(cityNightProvider)!.playerIds, hasLength(3), reason: 'the opening admits nobody');
      flow.next();
      expect(flow.flow.stage, NightStage.howTo);
      expect(container.read(cityNightProvider)!.playerIds, contains('p4'), reason: 'the card itself admits');
      flow.next();
      expect(seats.seatsRead.single, contains('p4'), reason: 'the joiner is in before seats are read');
    });

    test('a phone that joins while the card shows is admitted at once', () {
      final (:container, :roster) = _night([_p(1), _p(2), _p(3)]);
      final flow = container.read(nightFlowControllerProvider)!;
      final seats = _SeatReader(container);
      flow.hooks = seats;
      flow.begin();
      flow.next();
      roster.put([_p(1), _p(2), _p(3), _p(4)]);
      expect(container.read(cityNightProvider)!.playerIds, contains('p4'));
      flow.next();
      expect(seats.seatsRead.single, contains('p4'));
    });

    test('a phone that joins during a round waits for the next card', () {
      final (:container, :roster) = _night([_p(1), _p(2), _p(3)]);
      final flow = container.read(nightFlowControllerProvider)!;
      flow.begin();
      flow.next();
      flow.startNow();
      expect(flow.flow.stage, NightStage.round);
      roster.put([_p(1), _p(2), _p(3), _p(4)]);
      expect(container.read(cityNightProvider)!.playerIds, hasLength(3));
      flow.roundEnded();
      expect(
        container.read(cityNightProvider)!.playerIds,
        isNot(contains('p4')),
        reason: 'the results card is no entry',
      );
    });
  });
}
