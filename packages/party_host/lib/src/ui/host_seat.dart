import 'package:connection/connection.dart';

/// Whether [p] sits at the host's own screen: a TV host's keyboard player (`local`) and the host phone's own player
/// (`ownPlayer`) both do, so both get the shop on the map and the Bolts in the rail.
bool isOnHostScreen(GamePlayer? p) => p != null && (p.local || p.ownPlayer);
