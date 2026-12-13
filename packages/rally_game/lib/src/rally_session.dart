import 'package:game_kit/game_kit.dart';
import 'package:protocol/protocol.dart';

import 'rally_input_source.dart';
import 'sim/rally_ranking.dart';
import 'sim/rally_rules.dart';
import 'sim/rally_sim.dart';
import 'sim/rally_track.dart';
import 'sim/rally_view.dart';
import 'sim/steer.dart';
import 'sim/steering_help.dart';

/// The race's buttons on the phone: only the D-pad steers, and every button
/// but Start is hidden.
final rallyLayout = GameLayoutMessage(
  modes: const ['dpad'],
  hidden: {
    for (final b in ControllerButton.values)
      if (b != ControllerButton.start) b,
  },
);

/// Placeholder module until the real viewer arrives with the snapshot (batch
/// 2): the session needs one to start a view.
final class RallyModule implements GameModule {
  const RallyModule();

  @override
  String get id => 'rally';

  @override
  int get snapshotVersion => 1;

  @override
  GameViewer createViewer(Map<String, Object?> setup) => throw UnsupportedError('The rally viewer comes in batch 2');
}

/// The smallest valid snapshot: nothing to draw yet (the real one is batch 2).
final class RallySnapshot implements GameSnapshot {
  const RallySnapshot();

  @override
  Map<String, Object?> toJson() => const {};

  @override
  int? get timeLeftMs => null;

  @override
  int? coinsOf(String playerId) => null;

  @override
  int? placeOf(String playerId) => null;

  @override
  GameSnapshot lerpTo(GameSnapshot next, double t) => this;
}

/// A race on the host: reads each car's source every step and runs [RallySim].
class RallySession extends GameSession {
  RallySession({
    required super.host,
    required List<RallySlot> slots,
    RallyTrack? track,
    int round = 0,
    int laps = RallyRules.lapsNormal,
    SteeringHelp help = SteeringHelp.light,
    double timerScale = 1.0,
    this.sources = const {},
    super.settings,
  }) : sim = RallySim(
         track: track ?? RallyTrack.loopA,
         slots: slots,
         round: round,
         laps: laps,
         help: help,
         timerScale: timerScale,
         countdown: true,
       ),
       super(module: const RallyModule(), setup: const {}) {
    _phone = PhoneSource(input);
  }

  /// The race world. Tests look at it directly.
  final RallySim sim;

  /// Per-player sources that replace the phone, for tests and bots.
  final Map<String, RallyInputSource> sources;

  late final RallyInputSource _phone;
  final _withLayout = <String>{};

  /// What players can see of the race.
  RallyView get view => sim.view;

  @override
  void resumed() => _withLayout.clear();

  @override
  GameSnapshot snapshot() => const RallySnapshot();

  @override
  void step(double dt) {
    final ids = {for (final p in players) p.id};
    for (final id in ids) {
      if (_withLayout.add(id)) host.setLayout(id, rallyLayout);
    }
    _withLayout.removeWhere((id) => !ids.contains(id));

    final now = sim.view;
    final steering = <String, Steer>{};
    for (final car in now.cars) {
      if (car.kind != SlotKind.phone) continue;
      steering[car.id] = (sources[car.id] ?? _phone).steerFor(car.id, now);
    }
    sim.step(dt, steering);
  }
}
