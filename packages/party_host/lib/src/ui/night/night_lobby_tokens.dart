import 'dart:math' as math;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:toy_look/toy_look.dart';

import '../../city/art/city_grid.dart';
import '../../city/art/city_map_view.dart';
import '../../city/art/map_drift.dart';
import '../../city/city_demo_snapshot.dart';
import '../../providers.dart' show cityLifeProvider;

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

/// Screen pixels per stage unit: a cover fit of the screen [size] at the title's zoom.
double _lobbyUnit(Size size) => math.max(size.width / cityStageWidth, size.height / cityStageHeight) * mapCoverZoom;

/// The part of the screen the map's stage fills at rest, for a screen of [size] whose overlays cover [keep]: the stage
/// is centered on the room the overlays leave.
@visibleForTesting
Rect lobbyStageRect(Size size, EdgeInsets keep) {
  final room = Rect.fromLTRB(keep.left, keep.top, size.width - keep.right, size.height - keep.bottom);
  final unit = _lobbyUnit(size);
  final stage = Size(cityStageWidth * unit, cityStageHeight * unit);
  return Rect.fromCenter(center: room.center, width: stage.width, height: stage.height);
}

/// Where seat [seat]'s token stands on the screen at rest (no drift), for a screen of [size] whose overlays cover [keep].
@visibleForTesting
Offset lobbyTokenFoot(Size size, EdgeInsets keep, int seat) {
  final cell = cityRoadCells[cityRoadIds[seat]]!.last;
  final stage = lobbyStageRect(size, keep);
  return stage.topLeft + cityCellCentreUnits(cell) * _lobbyUnit(size);
}

/// The City Rush map with a token on the Plaza for each of [players], in seat order. A token that joins falls onto its
/// spot with a small bounce, and one that leaves lifts away and is gone, each in [lobbyTokenSeconds]; under reduced
/// motion they appear and vanish at once. It needs no night: the map is [cityDemoSnapshot], and the fall is the map's
/// `tokenRise`.
class LobbyMap extends StatefulWidget {
  const LobbyMap({super.key, required this.players, this.keepClear = EdgeInsets.zero, this.daylight = false});

  /// Whether the map is a day board: the time of the coming game, which the lobby's screen reads from the Map setting.
  final bool daylight;

  /// The edges of the map's room that the lobby's overlays (header, code card, chips, footer) cover: the board is fitted
  /// into what is left, but the map itself is drawn over the whole room.
  final EdgeInsets keepClear;

  /// The players waiting in the lobby, in their numbers' order. A player past the eighth has no seat and is not shown.
  final List<GamePlayer> players;

  @override
  State<LobbyMap> createState() => _LobbyMapState();
}

class _LobbyMapState extends State<LobbyMap> with TickerProviderStateMixin {
  /// The camera drift's time in seconds (the title's slow drift, [mapDriftOffset]). It runs only while the map's life
  /// switch is on and the system does not ask for less motion, so a test's pumpAndSettle never sees a forever ticker.
  final ValueNotifier<double> _drift = ValueNotifier<double>(0);
  Ticker? _driftTicker;
  bool get _drifting => _driftTicker != null;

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
    // MediaQuery only, on purpose: the seat rise is a seating cue, not a light effect, so Effects off stops the drift but not the rise.
    _calm = MediaQuery.disableAnimationsOf(context);
    final drift = !toyLightFrozen(context) && _lifeSwitchOn(context);
    if (drift && _driftTicker == null) {
      _driftTicker = createTicker((elapsed) => _drift.value = elapsed.inMicroseconds / 1e6)..start();
    } else if (!drift && _driftTicker != null) {
      _driftTicker!.dispose();
      _driftTicker = null;
      _drift.value = 0;
    }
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
    _shown = [for (final player in _shown) nowById[player.id] ?? player, ...joined];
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

  /// The map's life switch, read as [CityMapView] reads it; a map outside any scope has none.
  static bool _lifeSwitchOn(BuildContext context) {
    try {
      return ProviderScope.containerOf(context, listen: false).read(cityLifeProvider);
    } on StateError {
      return false;
    }
  }

  @override
  void dispose() {
    _driftTicker?.dispose();
    _drift.dispose();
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

    // The colour slot (1 to 6) a player chose, for the roads' colours; null when no character is chosen.
    int? slotOf(String id) {
      final player = byId[id];
      final chosen = player?.character;
      return chosen == null ? null : ToyCharacter.of(chosen, player?.number ?? 0).colourSlot;
    }

    final snapshot = cityDemoSnapshot(lobbyPlayerIds: [for (final player in _shown) player.id]);
    final keep = widget.keepClear + MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        // The canvas is a little larger than the screen so the drift never shows its edge. The map covers the whole screen
        // at the title's zoom, and its middle (the Plaza and the tokens) stands in the room the overlays leave, so no token
        // lies under the code card, the chips or the footer.
        final big = size * mapCanvasOversize;
        final room = Rect.fromLTRB(keep.left, keep.top, size.width - keep.right, size.height - keep.bottom);
        final camera = CityCamera(
          tileWidth: _lobbyUnit(size) * cityTileUnits,
          focus: const Offset(cityStageWidth / 2, cityStageHeight / 2),
          at: room.center + Offset((big.width - size.width) / 2, (big.height - size.height) / 2),
        );
        final map = AnimatedBuilder(
          animation: _clock,
          builder: (context, _) => OverflowBox(
            minWidth: big.width,
            maxWidth: big.width,
            minHeight: big.height,
            maxHeight: big.height,
            child: CityMapView(
              key: const Key('lobbyMap'),
              snapshot: snapshot,
              daylight: widget.daylight,
              dusk: !widget.daylight,
              camera: camera,
              colorOf: colorOf,
              slotOf: slotOf,
              tokenRise: _calm ? const {} : _rises(),
            ),
          ),
        );
        return ClipRect(
          child: ValueListenableBuilder<double>(
            valueListenable: _drift,
            child: map,
            builder: (context, seconds, child) => Transform.translate(
              offset: mapDriftOffset(seconds: seconds, size: size, calm: !_drifting),
              child: child,
            ),
          ),
        );
      },
    );
  }
}
