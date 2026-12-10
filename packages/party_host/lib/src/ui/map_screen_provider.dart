import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// How many marked screens are mounted now (a counter, so one screen going as another arrives never reads "none").
final class _MapScreens extends Notifier<int> {
  @override
  int build() => 0;

  void enter() => state++;

  void leave() {
    if (ref.mounted) state = state > 0 ? state - 1 : 0;
  }
}

final _mapScreensProvider = NotifierProvider<_MapScreens, int>(_MapScreens.new);

/// The same count for the map lobby only.
final _lobbyScreensProvider = NotifierProvider<_MapScreens, int>(_MapScreens.new);

/// Whether a map screen is mounted (map-home): the host phone's stop and, later, its home between games. The phone app
/// reads it to hide its top bar and the strip over the host's frame, because a map screen is full-bleed and carries its
/// own menu behind the dots.
final mapScreenProvider = Provider<bool>((ref) => ref.watch(_mapScreensProvider) > 0);

/// Whether the night's map lobby is on screen (mounted and the route on top). The phone app reads it to hide its status
/// pill there, because the lobby's own chip next to the join code shows the same player with the name.
final lobbyScreenProvider = Provider<bool>((ref) => ref.watch(_lobbyScreensProvider) > 0);

/// Marks [child] as a map screen: [mapScreenProvider] is true from the frame after it mounts until it is gone.
class MapScreenMark extends StatelessWidget {
  const MapScreenMark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _ScreenMark(counter: _mapScreensProvider, onlyOnTop: false, child: child);
}

/// Marks [child] as the map lobby: [lobbyScreenProvider] is true from the frame after it mounts until it is gone, and
/// while another route stands over it (the game list, Settings) it is false.
class LobbyScreenMark extends StatelessWidget {
  const LobbyScreenMark({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => _ScreenMark(counter: _lobbyScreensProvider, onlyOnTop: true, child: child);
}

class _ScreenMark extends ConsumerStatefulWidget {
  const _ScreenMark({required this.counter, required this.onlyOnTop, required this.child});

  final NotifierProvider<_MapScreens, int> counter;

  /// Whether the mark counts only while its route is the one on top.
  final bool onlyOnTop;
  final Widget child;

  @override
  ConsumerState<_ScreenMark> createState() => _ScreenMarkState();
}

class _ScreenMarkState extends ConsumerState<_ScreenMark> {
  late final _MapScreens _screens = ref.read(widget.counter.notifier);
  bool _entered = false;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    _reconcileLater();
  }

  /// A provider is not changed while the tree builds: the count is brought in line with [_active] a turn later.
  void _reconcileLater() => scheduleMicrotask(() {
    if (!mounted) return;
    _reconcile(_active);
  });

  void _reconcile(bool want) {
    if (want == _entered) return;
    _entered = want;
    if (want) {
      _screens.enter();
    } else {
      _screens.leave();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.onlyOnTop) return;
    final active = ModalRoute.of(context)?.isCurrent ?? true;
    if (active == _active) return;
    _active = active;
    _reconcileLater();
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
