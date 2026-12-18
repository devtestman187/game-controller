import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the Start tap of the map-home screen that is mounted behind Godot. The screen registers
/// `() => startPicked(next)` while it is mounted and clears it on dispose, so a `start` input from Godot runs the 2D
/// button's own code (its rules and its navigation). Nothing registered: [run] does nothing.
///
/// Plain state, not a notifier: a screen registers in `initState` and clears in `dispose`, where a provider may not change.
final class GodotStartRegistry {
  void Function()? _start;

  /// Whether a screen has registered its Start.
  bool get isRegistered => _start != null;

  /// Registers [start] as the Start tap (a later screen replaces an earlier one).
  void register(void Function() start) => _start = start;

  /// Clears [start] if it is the registered one (a screen that was replaced does not clear its successor's).
  void clear(void Function() start) {
    if (_start == start) _start = null;
  }

  /// Runs the registered Start tap, or does nothing.
  void run() => _start?.call();
}

/// The one registry of this host.
final godotStartRegistryProvider = Provider<GodotStartRegistry>((ref) => GodotStartRegistry());
