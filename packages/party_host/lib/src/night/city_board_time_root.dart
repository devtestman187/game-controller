import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../rally_art_provider.dart' show RallyArtScopeRoot, RallyClayScopeRoot;
import 'city_night_provider.dart';

/// Puts [ToyBoardTime] above every TV route, from the coming game's time. This is the one place the City family
/// reads the coming game's time (see [comingGameIsDay]); the screens below read [ToyBoardTime] and nothing else.
///
/// With no night running the clock decides the first game, so the root looks at the clock once a minute and
/// rebuilds only when the answer flips: a TV left on one screen across the day/night switch follows the clock.
class CityBoardTimeRoot extends ConsumerStatefulWidget {
  const CityBoardTimeRoot({super.key, required this.child});

  /// The route or app whose boards draw the coming game's time.
  final Widget child;

  @override
  ConsumerState<CityBoardTimeRoot> createState() => _CityBoardTimeRootState();
}

class _CityBoardTimeRootState extends ConsumerState<CityBoardTimeRoot> {
  Timer? _timer;
  late bool _isDay;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (comingGameIsDayNow(ref) != _isDay) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _isDay = comingGameIsDay(ref);
    return ToyBoardTime(
      time: _isDay ? ToyTime.day : ToyTime.night,
      child: RallyClayScopeRoot(child: RallyArtScopeRoot(child: widget.child)),
    );
  }
}
