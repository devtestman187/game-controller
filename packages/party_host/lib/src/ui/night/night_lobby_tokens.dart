import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:toy_look/toy_look.dart';

import '../../city/art/city_map_view.dart';
import '../../city/city_demo_snapshot.dart';

/// How long a token takes to drop in or lift away, in seconds.
const lobbyTokenSeconds = 0.4;

/// How high a token starts its drop and ends its lift, in head radii.
const _lobbyTokenHeight = 6.0;

/// How much of the drop is the fall; the rest is the small bounce.
const _fallShare = 0.7;

/// How high the bounce goes, in head radii.
const _bounceHeight = 0.5;

/// How high above its Plaza spot a joining token is [t] (0 to 1) through its drop, in head radii: it falls with a
/// quadratic ease, touches down at 0.7 and bounces up half a head radius before it settles.
double lobbyDropRise(double t) {
  if (t >= 1) return 0;
  if (t < _fallShare) {
    final fall = t / _fallShare;
    return _lobbyTokenHeight * (1 - fall * fall);
  }
  return _bounceHeight * math.sin(math.pi * (t - _fallShare) / (1 - _fallShare));
}

/// How high above its Plaza spot a leaving token is [t] (0 to 1) through its lift, in head radii: it eases up and away.
double lobbyLiftRise(double t) => _lobbyTokenHeight * t * t;

/// The City Rush map with a token on the Plaza for each of [players], in seat order. A token that joins falls onto its
/// spot with a small bounce, and one that leaves lifts away and is gone, each in [lobbyTokenSeconds]; under reduced
/// motion they appear and vanish at once. It needs no night: the map is [cityDemoSnapshot], and the fall is the map's
/// `tokenRise`.
class LobbyMap extends StatefulWidget {
  const LobbyMap({super.key, required this.players});

  /// The players waiting in the lobby, in their numbers' order. A player past the eighth has no seat and is not shown.
  final List<GamePlayer> players;

  @override
  State<LobbyMap> createState() => _LobbyMapState();
}

class _LobbyMapState extends State<LobbyMap> with SingleTickerProviderStateMixin {
  /// The motion clock in seconds. It moves only while a token moves: each join or leave runs it on by 0.4 s, and a
  /// token's progress is the clock minus the second its motion began.
  late final AnimationController _clock = AnimationController.unbounded(vsync: this);

  /// The players the map shows, in seat order: the ones in the lobby, and the ones leaving until their lift ends.
  List<GamePlayer> _shown = const [];

  /// The clock second at which each joining or leaving player's motion began.
  final Map<String, double> _joinedAt = {};
  final Map<String, double> _leftAt = {};

  bool _calm = false;

  static List<GamePlayer> _seated(List<GamePlayer> players) => players.take(8).toList();

  @override
  void initState() {
    super.initState();
    _shown = _seated(widget.players);
    _clock.addStatusListener((status) {
      if (status == AnimationStatus.completed) _settle();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.disableAnimationsOf(context);
    if (_calm) {
      _joinedAt.clear();
      _leftAt.clear();
      _shown = _seated(widget.players);
    }
  }

  @override
  void didUpdateWidget(LobbyMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = _seated(widget.players);
    if (_calm) {
      _shown = now;
      return;
    }
    final nowById = {for (final player in now) player.id: player};
    final shownIds = {for (final player in _shown) player.id};
    final at = _clock.value;
    var moved = false;
    for (final player in _shown) {
      // A player who was on their way out and is back stands again.
      if (nowById.containsKey(player.id)) {
        _leftAt.remove(player.id);
      } else if (!_leftAt.containsKey(player.id)) {
        _leftAt[player.id] = at;
        moved = true;
      }
    }
    final joined = [
      for (final player in now)
        if (!shownIds.contains(player.id)) player,
    ];
    for (final player in joined) {
      _joinedAt[player.id] = at;
      moved = true;
    }
    // Everyone keeps their seat; the leaving stay in theirs until the lift ends, and the joined take the next seats.
    _shown = [
      for (final player in _shown) nowById[player.id] ?? player,
      ...joined,
    ];
    if (moved) {
      _clock.animateTo(at + lobbyTokenSeconds, duration: const Duration(milliseconds: 400));
    }
  }

  /// Ends every motion: the leaving players go from the map and the joined ones stand.
  void _settle() {
    _joinedAt.clear();
    _leftAt.clear();
    if (mounted) setState(() => _shown = _seated(widget.players));
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  Map<String, double> _rises() {
    final at = _clock.value;
    return {
      for (final entry in _joinedAt.entries)
        entry.key: lobbyDropRise(((at - entry.value) / lobbyTokenSeconds).clamp(0.0, 1.0)),
      for (final entry in _leftAt.entries)
        entry.key: lobbyLiftRise(((at - entry.value) / lobbyTokenSeconds).clamp(0.0, 1.0)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = ToyLookScope.of(context).colors;
    final byId = {for (final player in _shown) player.id: player};
    Color? colorOf(String id) {
      final player = byId[id];
      if (player == null) return null;
      final chosen = player.character;
      return (chosen == null ? null : ToyCharacter.of(chosen, player.number).colourIn(colors)) ??
          colors.player(player.number);
    }

    final snapshot = cityDemoSnapshot(lobbyPlayerIds: [for (final player in _shown) player.id]);
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) => CityMapView(
        key: const Key('lobbyMap'),
        snapshot: snapshot,
        colorOf: colorOf,
        tokenRise: _calm ? const {} : _rises(),
      ),
    );
  }
}
