import 'dart:async';

import 'package:flutter/widgets.dart';

import '../night/night_flow_controller.dart';
import 'last_round_beat.dart';

/// The last round's beat over the map home's frame (MUSTHAVES item 3). Where the night picks the game it stays until the
/// round starts, as the beat always did. Where the host picks ([timed]) the game buttons show at the same how-to card and
/// nothing starts by itself, so the beat shows for the card's wait and then lifts, or its tap-absorbing frame would cover
/// the only way to play the last game. [onUp] hears whether the beat covers the frame now (Escape waits for it).
class MapHomeBeat extends StatefulWidget {
  /// Draws the beat of [flow].
  const MapHomeBeat({super.key, required this.flow, required this.timed, required this.onUp});

  /// The night's flow, whose [NightFlowController.lastRoundBeat] says when the last how-to card waits.
  final NightFlowController flow;

  /// Whether the beat lifts after the how-to card's wait (the host picks) rather than stays until the round starts.
  final bool timed;

  /// Called, outside a build, with whether the beat covers the frame.
  final ValueChanged<bool> onUp;

  @override
  State<MapHomeBeat> createState() => _MapHomeBeatState();
}

class _MapHomeBeatState extends State<MapHomeBeat> {
  Timer? _lift;
  bool _lifted = false;

  int? get _round => widget.flow.lastRoundBeat.value;

  bool get _up => _round != null && !_lifted;

  @override
  void initState() {
    super.initState();
    widget.flow.lastRoundBeat.addListener(_changed);
    _arm();
  }

  @override
  void didUpdateWidget(MapHomeBeat old) {
    super.didUpdateWidget(old);
    if (old.flow != widget.flow) {
      old.flow.lastRoundBeat.removeListener(_changed);
      widget.flow.lastRoundBeat.addListener(_changed);
      _lifted = false;
      _arm();
    }
  }

  @override
  void dispose() {
    _lift?.cancel();
    widget.flow.lastRoundBeat.removeListener(_changed);
    widget.onUp(false);
    super.dispose();
  }

  /// Starts the lift timer when the beat is up and timed; clears it when the beat is gone.
  void _arm() {
    _lift?.cancel();
    _lift = null;
    if (_round == null) {
      _lifted = false;
    } else if (widget.timed && !_lifted) {
      _lift = Timer(widget.flow.pacing.howTo, () {
        if (!mounted) return;
        setState(() => _lifted = true);
        widget.onUp(false);
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onUp(_up);
    });
  }

  void _changed() {
    if (!mounted) return;
    setState(_arm);
  }

  @override
  Widget build(BuildContext context) {
    final round = _round;
    return round == null || _lifted ? const SizedBox.shrink() : LastRoundBeat(rounds: round, cityRush: true);
  }
}
