import 'package:connection/connection.dart';

import 'sim/rally_view.dart';
import 'sim/steer.dart';

/// Where one car's steering comes from. The sim never knows which kind it is.
abstract class RallyInputSource {
  Steer steerFor(String playerId, RallyView view);
}

/// A player's phone: the D-pad's left and right (dx), read from the session's input for them.
class PhoneSource implements RallyInputSource {
  const PhoneSource(this._gamepadOf);

  final GamepadState Function(String playerId) _gamepadOf;

  @override
  Steer steerFor(String playerId, RallyView view) => Steer.fromDx(_gamepadOf(playerId).dpadX);
}

/// A script for tests and bots: a function of the player and the view, or a
/// list of steps that take over at a race time.
class ScriptedSource implements RallyInputSource {
  const ScriptedSource(this._steer);

  /// Steers [Steer.none] until the first step's time, then holds each step's
  /// steer until the next one starts. [steps] must be in time order; the time
  /// is [RallyView.time] in seconds.
  factory ScriptedSource.steps(List<(double, Steer)> steps) => ScriptedSource((id, view) {
    var steer = Steer.none;
    for (final (from, s) in steps) {
      if (view.time < from) break;
      steer = s;
    }
    return steer;
  });

  final Steer Function(String playerId, RallyView view) _steer;

  @override
  Steer steerFor(String playerId, RallyView view) => _steer(playerId, view);
}
