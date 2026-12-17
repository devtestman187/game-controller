import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart';

/// Whether this build runs the Godot map home. Set with `--dart-define=GODOT_HOST=true`, together with the Gradle
/// property that adds the Godot module to the APK. Off: no Godot code path runs.
const bool godotHostEnabled = bool.fromEnvironment('GODOT_HOST');

/// The flag as a provider, so a test can switch it on (the const is fixed at compile time).
final godotHostEnabledProvider = Provider<bool>((ref) => godotHostEnabled);

/// The Godot activity, driven over the platform channel to MainActivity. `launch` carries the feed's port and token
/// as intent extras; `front` and `back` swap the two activities with REORDER_TO_FRONT; `finish` ends Godot.
/// A build without the Godot module answers nothing useful: every call is then a quiet no-op, and the night falls
/// back to the 2D map home when Godot never says `ready`.
class ChannelGodotSurface implements GodotSurface {
  ChannelGodotSurface([MethodChannel? channel]) : _channel = channel ?? const MethodChannel('thumbparty/godot_host');

  final MethodChannel _channel;

  Future<void> _call(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<String>(method, arguments);
    } on MissingPluginException {
      // No native side: nothing to do.
    } on PlatformException {
      // The native call failed: the ready timeout gives up on Godot.
    }
  }

  @override
  Future<void> launch(int port, String token) => _call('launch', {'port': port, 'token': token});

  @override
  Future<void> front() => _call('front');

  @override
  Future<void> back() => _call('back');

  @override
  Future<void> finish() => _call('finish');
}

/// The real surface. Only read when [godotHostEnabledProvider] is on.
final godotSurfaceProvider = Provider<GodotSurface>((ref) => ChannelGodotSurface());

/// The TV's one Godot map home controller, or null when the build has the gate off.
final godotMapHomeProvider = Provider<GodotMapHome?>((ref) {
  if (!ref.watch(godotHostEnabledProvider)) return null;
  final home = GodotMapHome(surface: ref.watch(godotSurfaceProvider), container: ref.container);
  ref.onDispose(home.dispose);
  return home;
});
