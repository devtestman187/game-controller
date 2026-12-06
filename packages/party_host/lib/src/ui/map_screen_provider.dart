import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How many map screens are mounted now (a counter, so one screen going as another arrives never reads "none").
final class _MapScreens extends Notifier<int> {
  @override
  int build() => 0;

  void enter() => state++;

  void leave() {
    if (ref.mounted) state = state > 0 ? state - 1 : 0;
  }
}

final _mapScreensProvider = NotifierProvider<_MapScreens, int>(_MapScreens.new);

/// Whether a map screen is mounted (map-home): the host phone's stop and, later, its home between games. The phone app
/// reads it to hide its top bar and the strip over the host's frame, because a map screen is full-bleed and carries its
/// own menu behind the dots.
final mapScreenProvider = Provider<bool>((ref) => ref.watch(_mapScreensProvider) > 0);

/// Marks [child] as a map screen: [mapScreenProvider] is true from the frame after it mounts until it is gone.
class MapScreenMark extends ConsumerStatefulWidget {
  const MapScreenMark({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<MapScreenMark> createState() => _MapScreenMarkState();
}

class _MapScreenMarkState extends ConsumerState<MapScreenMark> {
  late final _MapScreens _screens = ref.read(_mapScreensProvider.notifier);
  bool _entered = false;

  @override
  void initState() {
    super.initState();
    // A provider is not changed while the tree builds.
    scheduleMicrotask(() {
      if (!mounted) return;
      _entered = true;
      _screens.enter();
    });
  }

  @override
  void dispose() {
    if (_entered) {
      final screens = _screens;
      // The tree is locked while it is disposed; the container may be gone by the next turn.
      scheduleMicrotask(() {
        try {
          screens.leave();
        } on StateError {
          // The app went first: nothing is left to tell.
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
