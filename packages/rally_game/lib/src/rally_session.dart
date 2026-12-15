import 'dart:convert';

import 'package:connection/connection.dart';
import 'package:game_kit/game_kit.dart';
import 'package:protocol/protocol.dart';
import 'package:toy_look/toy_look.dart';

import 'rally_input_source.dart';
import 'sim/rally_car.dart';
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

/// Sends each phone's status only when it changes, and at most once every 100 ms
/// of sim time per phone (the host's own limit is per second of wall time).
final class StatusSender {
  StatusSender(this.host);

  final GameHost host;

  static const int minIntervalMs = 1000 ~/ StatusMessage.maxPerSecond;

  // Per player: the last payload sent (as a key) and when, in sim milliseconds.
  final _last = <String, (String, int)>{};

  // Per player: the latest status offered, sent or not.
  final _latest = <String, StatusMessage>{};

  /// Sends [status] to [playerId] unless it is the one already sent, or a
  /// change that comes less than [minIntervalMs] after the last send. A
  /// deferred change goes out on the next offer that is due, or on [flush].
  void offer(String playerId, StatusMessage status, int nowMs) {
    _latest[playerId] = status;
    final key = jsonEncode(status.toPayload());
    final last = _last[playerId];
    if (last != null) {
      if (last.$1 == key) return;
      if (nowMs - last.$2 < minIntervalMs) return;
    }
    _last[playerId] = (key, nowMs);
    host.setStatus(playerId, status);
  }

  /// Sends the latest status offered to [playerId] if it differs from the one
  /// sent last, ignoring the interval. Used when no later offer will come (the
  /// race is over and sim time has stopped).
  void flush(String playerId) {
    final status = _latest[playerId];
    if (status == null) return;
    final key = jsonEncode(status.toPayload());
    final last = _last[playerId];
    if (last != null && last.$1 == key) return;
    _last[playerId] = (key, last?.$2 ?? 0);
    host.setStatus(playerId, status);
  }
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
    DriftTiming drift = DriftTiming.normal,
    double timerScale = 1.0,
    double speed = 1.0,
    double carSize = 1.0,
    this.sources = const {},
    super.settings,
  }) : sim = RallySim(
         track: track ?? RallyTrack.loopA,
         slots: slots,
         round: round,
         laps: laps,
         help: help,
         drift: drift,
         timerScale: timerScale,
         speed: speed,
         carSize: carSize,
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

  // The phone cars that were against a wall on the last step (for wall haptics).
  final _wallContact = <String>{};

  /// What players can see of the race.
  RallyView get view => sim.view;

  @override
  void resumed() => _withLayout.clear();

  @override
  GameSnapshot snapshot() => RallyFrame.of(sim.view);

  late final StatusSender _status = StatusSender(host);

  /// The phone readout for one car: place and lap; the drift charge
  /// with its tier-1 tick; a sky circle while shielded; and the last-call warning.
  static StatusMessage statusFor(RallyView view, RallyCarView car, {DriftTiming drift = DriftTiming.normal}) {
    final lapNow = car.lap + 1 > view.laps ? view.laps : car.lap + 1;
    return StatusMessage(
      text: readoutText(car.place, lapNow, view.laps),
      shape: car.hasShield ? StatusShape.circle(color: CityPalette.sky.toARGB32()) : null,
      progress: car.driftCharge,
      ticks: [drift.tier1Seconds / RallyRules.driftTier2Seconds],
      warning: view.lastCallRemaining > 0,
    );
  }

  /// The haptic a phone plays for each car event of the race.
  static HapticEvent hapticFor(RallyCarEvent event) => switch (event) {
    RallyCarEvent.driftTier1 => HapticEvent.tick,
    RallyCarEvent.driftTier2 => HapticEvent.snap,
    RallyCarEvent.releaseBoost => HapticEvent.success,
    RallyCarEvent.wallBump => HapticEvent.hit,
    RallyCarEvent.padBoost => HapticEvent.rumble,
  };

  /// The words of the phone readout, in one place: "8th Lap 5/5".
  static String readoutText(int place, int lap, int laps) => '${_ordinal(place)} Lap $lap/$laps';

  static String _ordinal(int n) {
    final teen = n % 100 >= 11 && n % 100 <= 13;
    final suffix = teen
        ? 'th'
        : switch (n % 10) {
            1 => 'st',
            2 => 'nd',
            3 => 'rd',
            _ => 'th',
          };
    return '$n$suffix';
  }

  @override
  void step(double dt) {
    final ids = {for (final p in players) p.id};
    for (final id in ids) {
      if (_withLayout.add(id)) host.setLayout(id, rallyLayout);
    }
    _withLayout.removeWhere((id) => !ids.contains(id));
    _steerBuffers.removeWhere((id, buffer) => !ids.contains(id));

    // A phone that left mid-race: its car races on, dropped (no undrop on rejoin).
    for (final car in sim.view.cars) {
      if (car.kind != SlotKind.phone || car.finished || sources.containsKey(car.id)) continue;
      if (!ids.contains(car.id)) sim.markDropped(car.id);
    }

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

    // Each event of the step, once, to the phone that drove the car (not a
    // CPU slot or a scripted source). A wall bump is sent once per contact:
    // the sim repeats it every step a car stays against the wall.
    final touching = <String>{};
    for (final MapEntry(key: id, value: events) in sim.lastEvents.entries) {
      if (sim.kindOf(id) != SlotKind.phone || sources.containsKey(id)) continue;
      for (final event in events) {
        if (event == RallyCarEvent.wallBump) {
          touching.add(id);
          if (_wallContact.contains(id)) continue;
        }
        host.haptic(id, HapticEventMessage(event: hapticFor(event)));
      }
    }
    _wallContact
      ..clear()
      ..addAll(touching);

    final after = sim.view;
    _playSounds(after);
    final nowMs = (after.time * 1000).round();
    for (final car in after.cars) {
      if (car.kind != SlotKind.phone) continue;
      _status.offer(car.id, statusFor(after, car, drift: sim.drift), nowMs);
    }

    // Once sim time stops at race over, no later offer comes: send each
    // phone's final readout now, even if it changed inside the throttle.
    if (!_raceOverFlushed && sim.raceOver) {
      _raceOverFlushed = true;
      for (final car in after.cars) {
        if (car.kind != SlotKind.phone) continue;
        _status.flush(car.id);
      }
    }
  }

  // Whether the race-over flush has gone out (once per race).
  var _raceOverFlushed = false;

  // Whether the race start sound has played, and the laps each phone car had
  // last step (a lap sound is for an increase of these).
  var _startPlayed = false;
  final _lapsSeen = <String, int>{};

  /// The race's sounds for this step, from the host's own list of names (all
  /// exist in the sound table): 'tick' when the countdown ends, 'success' when
  /// a phone car completes a lap (not the finishing lap of a race that ends
  /// this step), 'dash' when a phone car releases a drift boost, and
  /// 'celebration' once when the race is over. CPU cars play none.
  void _playSounds(RallyView after) {
    if (!_startPlayed && after.phase != RallyPhase.countdown) {
      _startPlayed = true;
      sound('tick');
    }
    var lapDone = false;
    for (final car in after.cars) {
      if (car.kind != SlotKind.phone) continue;
      final seen = _lapsSeen[car.id] ?? 0;
      if (car.lap > seen) lapDone = true;
      _lapsSeen[car.id] = car.lap;
    }
    if (lapDone && !after.raceOver) sound('success');
    for (final MapEntry(key: id, value: events) in sim.lastEvents.entries) {
      if (sim.kindOf(id) == SlotKind.phone && events.contains(RallyCarEvent.releaseBoost)) {
        sound('dash');
        break;
      }
    }
    if (after.raceOver && !_celebrated) {
      _celebrated = true;
      sound('celebration');
    }
  }

  var _celebrated = false;
}
