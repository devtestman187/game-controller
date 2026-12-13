import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show PhoneText;
import 'package:protocol/protocol.dart';

import '../gyro.dart';

/// Whether the pad can switch to [mode] now: the game allows it (P5), and
/// gyro needs a gyro this phone can use. The one place the menu's mode row
/// decides it (the old bar's labels and its game menu are gone, topbar1).
bool canPickMode(PadMode mode, GameLayoutMessage game, GyroState gyro) => switch (mode) {
  PadMode.dpad => game.allows(PadMode.dpad.name),
  PadMode.gyro =>
    game.allows(PadMode.gyro.name) &&
        gyro.availability != GyroAvailability.unavailable &&
        gyro.availability != GyroAvailability.checking,
  PadMode.sticks => game.allows(PadMode.sticks.name),
  // allows() is true for every mode when a game lists none, but halves is only for a game that lists it.
  PadMode.halves => game.modes.contains(PadMode.halves.name),
};

/// Switches the pad to [mode], or says why it can't: the menu's mode row comes here.
Future<void> pickPadMode(BuildContext context, WidgetRef ref, PadMode mode) async {
  final ok = await ref.read(gyroProvider.notifier).setMode(mode);
  if (!ok && context.mounted) {
    final problem = ref.read(gyroProvider).problem ?? PhoneText.gyroUnavailable;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(problem)));
  }
}
