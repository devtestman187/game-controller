import 'dart:math' as math;

import 'package:game_kit/game_kit.dart';

import '../sim/rally_ranking.dart';
import '../sim/rally_track.dart';
import '../sim/rally_view.dart';

/// One frame of the race as the host sends it (Wind-Up Rally): a [RallyView]
/// with its numbers rounded to 3 decimals, so the frame a phone decodes is
/// exactly the one the host sent. Versioned JSON with plain data only.
final class RallyFrame implements GameSnapshot {
  RallyFrame._(this.view);

  /// The frame of [view]. Its numbers are rounded to 3 decimals, as the JSON
  /// carries them.
  factory RallyFrame.of(RallyView view) => RallyFrame._(_rounded(view));

  static const version = 1;

  /// The race as a viewer draws it.
  final RallyView view;

  @override
  Map<String, Object?> toJson() => {
    'v': version,
    'track': view.track.id,
    'time': view.time,
    'phase': view.phase.name,
    'countdownRemaining': view.countdownRemaining,
    'laps': view.laps,
    'carSize': view.carSize,
    'lastCallRemaining': view.lastCallRemaining,
    'rabbitWarningRemaining': view.rabbitWarningRemaining,
    'rabbitActive': view.rabbitActive,
    'cars': [for (final c in view.cars) _carJson(c)],
  };

  @override
  int? get timeLeftMs => null;

  @override
  int? coinsOf(String playerId) => null;

  @override
  int? placeOf(String playerId) => _car(playerId)?.place;

  RallyCarView? _car(String id) {
    for (final c in view.cars) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// The race at [t] between this frame (0) and [next] (1). Cars in both
  /// frames move: positions lerp, the heading takes the short arc, and the
  /// progress takes the short way round the loop. Cars only in [next] are not
  /// drawn yet. Everything else is this frame's, except the time.
  @override
  RallyFrame lerpTo(GameSnapshot next, double t) {
    if (next is! RallyFrame) {
      throw ArgumentError.value(next, 'next', 'A rally frame lerps with another rally frame');
    }
    // A time before or after the two frames holds at the nearer one: a lerp past either end would run
    // speed and boost below zero.
    t = t.clamp(0.0, 1.0);
    final length = view.track.length;
    final nextCars = {for (final c in next.view.cars) c.id: c};
    final cars = [
      for (final c in view.cars)
        if (nextCars[c.id] case final n?) _lerpCar(c, n, t, length) else c,
    ];
    return RallyFrame._(
      RallyView(
        track: view.track,
        time: _lerp(view.time, next.view.time, t),
        cars: cars,
        rabbitWarningRemaining: view.rabbitWarningRemaining,
        rabbitActive: view.rabbitActive,
        phase: view.phase,
        countdownRemaining: view.countdownRemaining,
        laps: view.laps,
        carSize: view.carSize,
        lastCallRemaining: view.lastCallRemaining,
      ),
    );
  }

  /// Reads a frame from its JSON. Throws [FormatException] naming the field
  /// that is missing, mistyped or unknown.
  static RallyFrame fromJson(Map<String, Object?> j) {
    final v = _int(j, 'v');
    if (v != version) throw FormatException('Rally frame version $v, expected $version (field "v")');
    final trackId = _string(j, 'track');
    final track = RallyTrack.byId(trackId);
    if (track == null) throw FormatException('Rally frame field "track" names no track: $trackId');
    final cars = <RallyCarView>[];
    for (final (i, raw) in _list(j, 'cars').indexed) {
      if (raw is! Map<String, Object?>) throw FormatException('Rally frame field "cars[$i]" is not an object');
      cars.add(_carFromJson(raw, i));
    }
    return RallyFrame._(
      RallyView(
        track: track,
        time: _number(j, 'time'),
        cars: cars,
        rabbitWarningRemaining: _number(j, 'rabbitWarningRemaining'),
        rabbitActive: _bool(j, 'rabbitActive'),
        phase: _named(RallyPhase.values, j, 'phase'),
        countdownRemaining: _number(j, 'countdownRemaining'),
        laps: _int(j, 'laps'),
        // A frame from before this field (no key) is a race at the usual size.
        carSize: j.containsKey('carSize') ? _number(j, 'carSize') : 1.0,
        lastCallRemaining: _number(j, 'lastCallRemaining'),
      ),
    );
  }

  @override
  bool operator ==(Object other) => other is RallyFrame && other.view == view;

  @override
  int get hashCode => view.hashCode;
}

Map<String, Object?> _carJson(RallyCarView c) => {
  'id': c.id,
  'x': c.x,
  'y': c.y,
  'heading': c.heading,
  'speed': c.speed,
  'driftTier': c.driftTier,
  'drifting': c.drifting,
  'boostRemaining': c.boostRemaining,
  'progress': c.progress,
  'lap': c.lap,
  'bolts': c.bolts,
  'boltsThisLap': c.boltsThisLap,
  'hasShield': c.hasShield,
  'slowFactor': c.slowFactor,
  'slowRemaining': c.slowRemaining,
  'takenItems': c.takenItems,
  'finished': c.finished,
  'place': c.place,
  'dropped': c.dropped,
  'kind': c.kind.name,
};

RallyCarView _carFromJson(Map<String, Object?> j, int i) {
  String at(String key) => 'cars[$i].$key';
  return RallyCarView(
    id: _string(j, 'id', at),
    x: _number(j, 'x', at),
    y: _number(j, 'y', at),
    heading: _number(j, 'heading', at),
    speed: _number(j, 'speed', at),
    driftTier: _int(j, 'driftTier', at),
    // A frame from before this field (no key) is a car that is not drifting.
    drifting: j.containsKey('drifting') && _bool(j, 'drifting', at),
    boostRemaining: _number(j, 'boostRemaining', at),
    progress: _number(j, 'progress', at),
    lap: _int(j, 'lap', at),
    bolts: _int(j, 'bolts', at),
    boltsThisLap: _int(j, 'boltsThisLap', at),
    hasShield: _bool(j, 'hasShield', at),
    slowFactor: _number(j, 'slowFactor', at),
    slowRemaining: _number(j, 'slowRemaining', at),
    takenItems: [for (final item in _list(j, 'takenItems', at)) _intOf(item, 'takenItems', at)],
    finished: _bool(j, 'finished', at),
    place: _int(j, 'place', at),
    dropped: _bool(j, 'dropped', at),
    kind: _named(SlotKind.values, j, 'kind', at),
  );
}

RallyCarView _lerpCar(RallyCarView a, RallyCarView b, double t, double length) => RallyCarView(
  id: a.id,
  x: _lerp(a.x, b.x, t),
  y: _lerp(a.y, b.y, t),
  heading: a.heading + _angleDelta(a.heading, b.heading) * t,
  speed: _lerp(a.speed, b.speed, t),
  driftTier: a.driftTier,
  drifting: a.drifting,
  boostRemaining: _lerp(a.boostRemaining, b.boostRemaining, t),
  progress: _lerpProgress(a.progress, b.progress, t, length),
  lap: a.lap,
  bolts: a.bolts,
  boltsThisLap: a.boltsThisLap,
  hasShield: a.hasShield,
  slowFactor: a.slowFactor,
  slowRemaining: a.slowRemaining,
  takenItems: a.takenItems,
  finished: a.finished,
  place: a.place,
  dropped: a.dropped,
  kind: a.kind,
);

/// Written so that t=0 gives [a] and t=1 gives [b] exactly.
double _lerp(double a, double b, double t) => a * (1 - t) + b * t;

/// The signed shortest turn from [from] to [to], in -pi..pi.
double _angleDelta(double from, double to) {
  var d = (to - from) % (2 * math.pi);
  if (d > math.pi) d -= 2 * math.pi;
  if (d < -math.pi) d += 2 * math.pi;
  return d;
}

/// Progress lerps the short way round the loop, then wraps into 0..length.
double _lerpProgress(double a, double b, double t, double length) {
  var delta = b - a;
  if (delta.abs() > length / 2) delta -= length * delta.sign;
  var p = a + delta * t;
  if (p < 0 || p >= length) p = ((p % length) + length) % length;
  return p >= length ? 0 : p;
}

RallyView _rounded(RallyView v) => RallyView(
  track: v.track,
  time: _r(v.time),
  cars: [
    for (final c in v.cars)
      RallyCarView(
        id: c.id,
        x: _r(c.x),
        y: _r(c.y),
        heading: _r(c.heading),
        speed: _r(c.speed),
        driftTier: c.driftTier,
        drifting: c.drifting,
        boostRemaining: _r(c.boostRemaining),
        progress: _r(c.progress),
        lap: c.lap,
        bolts: c.bolts,
        boltsThisLap: c.boltsThisLap,
        hasShield: c.hasShield,
        slowFactor: _r(c.slowFactor),
        slowRemaining: _r(c.slowRemaining),
        takenItems: c.takenItems,
        finished: c.finished,
        place: c.place,
        dropped: c.dropped,
        kind: c.kind,
      ),
  ],
  rabbitWarningRemaining: _r(v.rabbitWarningRemaining),
  rabbitActive: v.rabbitActive,
  phase: v.phase,
  countdownRemaining: _r(v.countdownRemaining),
  laps: v.laps,
  carSize: _r(v.carSize),
  lastCallRemaining: _r(v.lastCallRemaining),
);

double _r(double v) => (v * 1000).round() / 1000;

typedef _Path = String Function(String key);

String _plain(String key) => key;

Never _missing(String name) => throw FormatException('Rally frame field "$name" is missing or has the wrong type');

Object? _field(Map<String, Object?> j, String key, String Function(String) at) {
  if (!j.containsKey(key)) _missing(at(key));
  return j[key];
}

double _number(Map<String, Object?> j, String key, [_Path at = _plain]) {
  final v = _field(j, key, at);
  if (v is! num) _missing(at(key));
  return v.toDouble();
}

int _int(Map<String, Object?> j, String key, [_Path at = _plain]) => _intOf(_field(j, key, at), key, at);

int _intOf(Object? v, String key, _Path at) {
  if (v is! int) _missing(at(key));
  return v;
}

bool _bool(Map<String, Object?> j, String key, [_Path at = _plain]) {
  final v = _field(j, key, at);
  if (v is! bool) _missing(at(key));
  return v;
}

String _string(Map<String, Object?> j, String key, [_Path at = _plain]) {
  final v = _field(j, key, at);
  if (v is! String) _missing(at(key));
  return v;
}

List<Object?> _list(Map<String, Object?> j, String key, [_Path at = _plain]) {
  final v = _field(j, key, at);
  if (v is! List) _missing(at(key));
  return v.cast<Object?>();
}

T _named<T extends Enum>(List<T> values, Map<String, Object?> j, String key, [_Path at = _plain]) {
  final name = _string(j, key, at);
  for (final v in values) {
    if (v.name == name) return v;
  }
  throw FormatException('Rally frame field "${at(key)}" has an unknown value: $name');
}
