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
import 'view/rally_module.dart';
import 'view/rally_snapshot.dart';

/// The race's buttons on the phone: the two halves (the default) or the D-pad
/// steer, and every button but Start is hidden.
final rallyLayout = GameLayoutMessage(
  modes: const ['halves', 'dpad'],
  defaultMode: 'halves',
  hidden: {
    for (final b in ControllerButton.values)
      if (b != ControllerButton.start) b,
  },
);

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

  // One steering buffer per phone car (scripted sources skip it).
  final _steerBuffers = <String, SteerBuffer>{};

  /// What players can see of the race.
  RallyView get view => sim.view;

  @override
  void resumed() => _withLayout.clear();

  @override
  GameSnapshot snapshot() => RallyFrame.of(sim.view);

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
      final scripted = sources[car.id];
      steering[car.id] = scripted != null
          ? scripted.steerFor(car.id, now)
          : _steerBuffers.putIfAbsent(car.id, SteerBuffer.new).apply(_phone.steerFor(car.id, now), dt);
    }
    sim.step(dt, steering);
  }
}
