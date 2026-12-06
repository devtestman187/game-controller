import 'package:protocol/protocol.dart';

import 'host_connection.dart';

/// The capability a host message needs, or null for the v1 messages every controller takes (PRD v2 P2). One place
/// for the table, so a new message type adds one line here.
String? hostCapabilityFor(Message message) => switch (message) {
  MetricsAckMessage() => Capability.metrics,
  RatingAskMessage() => Capability.rating,
  PlayersMessage() => Capability.identity,
  NightEndMessage() => Capability.night,
  ChoicesMessage() || ChoicesEndMessage() => Capability.choices,
  GameLayoutMessage() => Capability.layout,
  OpeningMessage() => Capability.opening,
  CityStateMessage() => Capability.city,
  StatusMessage() => Capability.status,
  ViewStartMessage() ||
  FrameMessage() ||
  ViewEndMessage() ||
  HostAwayMessage() ||
  HostBackMessage() ||
  PlayerAwayMessage() ||
  PlayerBackMessage() => Capability.view,
  _ => null,
};

/// Whether the controller on [session] listed what [message] needs, so the host may send it (a host never sends a
/// message the controller didn't list).
bool hostAccepts(HostConnection session, Message message) {
  final needed = hostCapabilityFor(message);
  return needed == null || (session.hello?.supports(needed) ?? false);
}
