import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:party_host/party_host.dart' show ToyWipeRoute;

import '../providers.dart';
import 'host_screen.dart';
import 'host_start_sheet.dart';
import 'hosting.dart';
import 'phone_godot.dart';

/// True while a prepare runs: a second call then starts nothing (a second tap on the sheet's button).
bool _preparing = false;

/// Starts this phone's host with the choice the sheet returned, then opens the host screen on it.
///
/// When the 3D map has a prepare to run ([phoneGodotPrepareProvider]), the host starts only after it has ended, and
/// its failure does not stop hosting. The launch button's panel is swapped whenever the TV client's status changes, so
/// only the app's navigator counts after the prepare: if it is still there, the host starts and the route opens, even
/// when [context] is gone. The one exception is a TV that connected during the prepare (not connected before, connected
/// after): then nothing starts, and the pad for that TV shows. If the app itself is gone, nothing starts and nothing
/// opens.
///
/// The caller checks that [context] is still mounted after the sheet. This reads [context] and [ref] only before the
/// prepare; after it, only the navigator and the client read before it are used.
Future<void> launchHosting(BuildContext context, WidgetRef ref, HostChoice choice) async {
  if (_preparing) return;
  final hosting = ref.read(hostingProvider.notifier);
  final navigator = Navigator.of(context);
  final prepare = ref.read(phoneGodotPrepareProvider);
  if (prepare == null) {
    await _startAndOpen(hosting, navigator, choice);
    return;
  }
  final client = ref.read(clientProvider);
  final connectedBefore = client.snapshot.isConnected;
  _preparing = true;
  try {
    await prepare();
  } on Object catch (_) {
    // The prepare never throws out; hosting goes on either way.
  } finally {
    _preparing = false;
  }
  if (!navigator.mounted) return;
  if (!connectedBefore && client.snapshot.isConnected) return;
  await _startAndOpen(hosting, navigator, choice);
}

/// Starts the host, then opens the host screen on it and waits until that route closes.
Future<void> _startAndOpen(HostingNotifier hosting, NavigatorState navigator, HostChoice choice) async {
  // Phones that join see it only when this phone plays it itself:
  // the host is told which before it starts (m12 bug 1108a rule D).
  final host = hosting.start(playsHere: choice == HostChoice.onPhone);
  // The route opens at once, and asks its own consent prompt on its
  // first frame (B-023, host_screen.dart). Nothing here may wait on
  // an answer: the start points this phone's client at its own
  // player, and the panel is rebuilt away under the prompt.
  await navigator.push(
    ToyWipeRoute<void>(
      builder: (_) => HostScreen(host: host, choice: choice),
    ),
  );
}
