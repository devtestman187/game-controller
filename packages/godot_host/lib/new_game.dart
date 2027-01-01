import 'package:flutter/services.dart';

/// What a call to start the game came to.
enum GameStart {
  /// The engine runs.
  started,

  /// The app has no window yet: the same call may work in a moment.
  noWindow,

  /// The engine did not start, and will not in this run of the app.
  failed,
}

/// The phone's own side of opening the new game (GodotHostController.swift), one method per call. No call throws: a
/// call that fails, or a build with no native side, answers as if the thing had not happened.
class NewGameSurface {
  NewGameSurface({MethodChannel? channel, this.record, this.test})
    : _channel = channel ?? const MethodChannel('thumbparty/godot_host');

  /// The run record's folder, where the engine writes its log; null for none.
  final String? record;

  /// A problem the phone's side makes on purpose at the start (`noready`: the engine is not started); null for none.
  final String? test;

  final MethodChannel _channel;

  /// Whether this run of the app is for the old game: it was asked for at the app's icon, or this is no iPhone.
  Future<bool> opensOldGame() async => await _ask('opensOld') == 'yes';

  /// Puts the cover with the four faces up, and answers once it is on screen. False: there is no window for it yet.
  Future<bool> cover() async => await _ask('faces', _withRecord) == 'ok';

  /// Starts the engine behind the app. This can hold the whole app up for seconds.
  Future<GameStart> open() async => switch (await _ask('open', {..._withRecord, 'test': ?test})) {
    'ok' => GameStart.started,
    'no_window' => GameStart.noWindow,
    _ => GameStart.failed,
  };

  /// Answers true once the engine has drawn its first pictures. It may never answer.
  Future<bool> drawn() async => await _ask('drawn') == 'ok';

  /// Brings the game over the app.
  Future<void> front() => _ask('front');

  /// Hides the game again. Nothing when it does not run.
  Future<void> back() => _ask('back');

  /// Takes the cover off. Nothing when none is up.
  Future<void> uncover() => _ask('uncover');

  Map<String, Object?> get _withRecord => {'record': ?record};

  /// The call's answer, the code of its error, or null with no native side.
  Future<String?> _ask(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<String>(method, arguments);
    } on PlatformException catch (error) {
      return error.code;
    } on MissingPluginException {
      return null;
    }
  }
}
