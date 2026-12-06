import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../night/party_night.dart';
import 'leave_round.dart';
import 'night_widgets.dart';

/// "End the party night?" (design section 4): Yes clears the night and goes back to the games, No (or a tap outside) leaves
/// it running. The scoreboard asks it on Back and Escape; the host phone's menu asks it from End night.
Future<void> askToEndNight(BuildContext context, WidgetRef ref) async {
  final end = await showDialog<bool>(context: context, builder: (_) => const NightLeaveDialog());
  if (end != true || !context.mounted) return;
  ref.read(partyNightProvider.notifier).end();
  leaveForGamePicker(context);
}
