import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import 'city_night_provider.dart';

/// Puts [ToyBoardTime] above every TV route, from the coming game's time. This is the one place the City family
/// reads the coming game's time (see [comingGameIsDay]); the screens below read [ToyBoardTime] and nothing else.
class CityBoardTimeRoot extends ConsumerWidget {
  const CityBoardTimeRoot({super.key, required this.child});

  /// The route or app whose boards draw the coming game's time.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      ToyBoardTime(time: comingGameIsDay(ref) ? ToyTime.day : ToyTime.night, child: child);
}
