import 'package:rally_game/rally_game.dart';

/// Who drives a seat: one of the bots of rally_bots.dart, a scripted driver of
/// rally_trace_driver.dart that goes for the hazards (with or without the
/// shield), or nobody.
enum Driver { expert, holder, beginner, idle, hazards, hazardsNoShield }

/// One race to record: its settings and the driver of each seat, in slot order.
class TraceCase {
  const TraceCase(
    this.name, {
    required this.drivers,
    this.round = 0,
    this.help = SteeringHelp.light,
    this.drift = DriftTiming.normal,
    this.laps = 3,
    this.timerScale = 1.0,
    this.speed = 1.0,
    this.carSize = 1.0,
    this.countdown = false,
    this.drops = const {},
  });

  final String name;
  final List<Driver> drivers;
  final int round;
  final SteeringHelp help;
  final DriftTiming drift;
  final int laps;
  final double timerScale;
  final double speed;
  final double carSize;
  final bool countdown;

  /// Seat ids whose phone drops, by the step before which it happens.
  final Map<int, String> drops;
}

const List<Driver> _eight = [
  Driver.expert,
  Driver.holder,
  Driver.beginner,
  Driver.expert,
  Driver.beginner,
  Driver.holder,
  Driver.expert,
  Driver.beginner,
];

/// Every recorded race. The car_* cases are short (every state is kept), for
/// checking one car step by step.
const List<TraceCase> traceCases = [
  // 0.1 of the 150 s hard stop is 15 s, 450 steps.
  TraceCase('car_off', drivers: [Driver.expert], help: SteeringHelp.off, timerScale: 0.1),
  TraceCase('car_light', drivers: [Driver.holder], timerScale: 0.1),
  TraceCase('car_strong', drivers: [Driver.idle], help: SteeringHelp.strong, timerScale: 0.1),
  TraceCase('solo', drivers: [Driver.expert], laps: 2, countdown: true),
  TraceCase('pack8', drivers: _eight, round: 1, countdown: true, drops: {600: 'p6'}),
  TraceCase(
    'pack8_settings',
    drivers: _eight,
    round: 2,
    help: SteeringHelp.strong,
    drift: DriftTiming.quick,
    laps: 2,
    speed: 1.3,
    carSize: 0.5,
  ),
  TraceCase(
    'drift_slow',
    drivers: [Driver.expert, Driver.expert, Driver.holder, Driver.beginner],
    round: 3,
    drift: DriftTiming.slow,
    laps: 2,
  ),
  TraceCase('last_call', drivers: [Driver.expert, Driver.idle], round: 4, help: SteeringHelp.off, laps: 1),
  // As last_call, but the idle seat's phone drops after the first finish
  // (step 656), so Strong help drives that car in the last call.
  TraceCase(
    'last_call_drop',
    drivers: [Driver.expert, Driver.idle],
    round: 4,
    help: SteeringHelp.off,
    laps: 1,
    drops: {700: 'p2'},
  ),
  // 600 steps at speed 1.3 reach the second puddle, after the first has popped
  // the shield.
  TraceCase('car_strong_hits', drivers: [Driver.hazards], help: SteeringHelp.strong, speed: 1.3, timerScale: 2 / 15),
  TraceCase('car_off_hits', drivers: [Driver.hazardsNoShield], help: SteeringHelp.off, speed: 1.3, timerScale: 2 / 15),
];
