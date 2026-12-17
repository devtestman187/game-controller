import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether this build carries the Godot test entry. Set with
/// `--dart-define=GODOT_TEST=true`, together with the Gradle property that adds
/// the Godot module to the APK. A normal build has neither.
const bool godotTestEnabled = bool.fromEnvironment('GODOT_TEST');

/// The flag as a provider, so a test can switch the entry on (the const is
/// fixed at compile time).
final godotTestEnabledProvider = Provider<bool>((ref) => godotTestEnabled);

/// The native side's answer when the Godot module is not in the APK.
const godotNotAvailable = 'not available';

/// The channel to MainActivity: `launch(renderer)` starts the Godot pack in its
/// own process; the native side calls back `returned(elapsedMs)` when that
/// process ends, however it ended.
class GodotTestChannel {
  GodotTestChannel([MethodChannel? channel]) : _channel = channel ?? const MethodChannel('thumbparty/godot_test');

  final MethodChannel _channel;

  /// Starts Godot with `compatibility` or `mobile`. Returns [godotNotAvailable]
  /// when the build has no Godot module, else `started`.
  Future<String> launch(String renderer) async {
    try {
      return await _channel.invokeMethod<String>('launch', renderer) ?? godotNotAvailable;
    } on MissingPluginException {
      return godotNotAvailable;
    } on PlatformException {
      return godotNotAvailable;
    }
  }

  /// Listens for the end of a Godot run; [onReturned] gets the elapsed ms.
  void listen(void Function(int elapsedMs) onReturned) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'returned') onReturned((call.arguments as num?)?.toInt() ?? 0);
      return null;
    });
  }

  void stopListening() => _channel.setMethodCallHandler(null);
}

final godotTestChannelProvider = Provider<GodotTestChannel>((ref) => GodotTestChannel());
