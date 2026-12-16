import 'dart:async';

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:protocol/protocol.dart';

import '../controls.dart';
import '../providers.dart';
import '../text/host_text.dart';

/// The buttons while a menu is showing: A "OK" and B "Back".
final menuLayout = GameLayoutMessage(
  labels: {ControllerButton.a: HostText.ok, ControllerButton.b: HostText.back},
  hidden: {
    ControllerButton.x,
    ControllerButton.y,
    ControllerButton.lb,
    ControllerButton.rb,
    ControllerButton.select,
    ControllerButton.start,
  },
);

/// Says what the controllers do while this widget is on screen: a game
/// screen claims them while it plays, the pause menu limits the menus to
/// the players who may resume. The newest claim wins; it ends with the
/// widget.
class ControlsClaim extends ConsumerStatefulWidget {
  const ControlsClaim({super.key, required this.controls, required this.child});

  final Controls controls;
  final Widget child;

  @override
  ConsumerState<ControlsClaim> createState() => _ControlsClaimState();
}

class _ControlsClaimState extends ConsumerState<ControlsClaim> {
  late final ClaimHandle _claim;

  @override
  void initState() {
    super.initState();
    _claim = ref.read(controlsClaimsProvider).claim(widget.controls);
  }

  @override
  void didUpdateWidget(ControlsClaim oldWidget) {
    super.didUpdateWidget(oldWidget);
    _claim.controls = widget.controls;
  }

  @override
  void dispose() {
    _claim.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Marks controls only the host's own remote, keyboard or touch may use.
/// The players' pads ([ControllerMenus]) never press, focus or leave the
/// focus on anything below it; the remote's OK still works there.
class HostOnly extends InheritedWidget {
  const HostOnly({super.key, required super.child});

  /// Whether [context] sits below a [HostOnly].
  static bool of(BuildContext? context) => context?.getInheritedWidgetOfExactType<HostOnly>() != null;

  @override
  bool updateShouldNotify(HostOnly oldWidget) => false;
}

enum _Key { up, down, left, right, a, b }

/// Lets the players' phones work every screen of the host like the remote
/// (PRD v2 T21): the D-pad or the left stick moves the focus (held, it
/// repeats), A presses the focused button, B goes back. The phones show A
/// "OK" and B "Back". It pauses while a game claims the controllers
/// ([ControlsClaim]), ignores simulated controllers, and never leaves the
/// focus somewhere A can't press. A button already held when the menus come
/// back (the A that placed the last piece) has to be let go and pressed
/// again.
class ControllerMenus extends ConsumerStatefulWidget {
  const ControllerMenus({super.key, required this.child});

  final Widget child;

  /// How far the left stick must be pushed to count as a direction.
  static const stickPush = 0.6;

  /// How often the controllers are read.
  static const step = Duration(milliseconds: 16);

  /// A held direction repeats after this, then every [repeatEvery].
  static const repeatAfter = Duration(milliseconds: 450);
  static const repeatEvery = Duration(milliseconds: 150);

  /// The key a phone's A stands for: the remote's OK, which
  /// [hostActivateShortcuts] maps to [ActivateIntent] like the gamepad's A.
  static const okKey = LogicalKeyboardKey.gameButtonA;

  @override
  ConsumerState<ControllerMenus> createState() => _ControllerMenusState();
}

class _ControllerMenusState extends ConsumerState<ControllerMenus> {
  late final Timer _timer = Timer.periodic(ControllerMenus.step, (_) => _tick());

  /// What each player held last time. A player seen for the first time
  /// counts as holding what they hold now, so nothing fires at once.
  final _before = <String, Set<_Key>>{};

  /// A held direction: which, and when it repeats next (in ms of [_clockMs]).
  final _repeat = <String, ({_Key key, int atMs})>{};

  /// The buttons each phone was given.
  final _labelled = <String, GameLayoutMessage>{};
  bool _active = false;
  int _clockMs = 0;

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  static Set<_Key> _keysOf(GamepadState g) => {
    if (g.dpadY < 0 || g.leftY < -ControllerMenus.stickPush) _Key.up,
    if (g.dpadY > 0 || g.leftY > ControllerMenus.stickPush) _Key.down,
    if (g.dpadX < 0 || g.leftX < -ControllerMenus.stickPush) _Key.left,
    if (g.dpadX > 0 || g.leftX > ControllerMenus.stickPush) _Key.right,
    if (g.pressed(GamepadButton.a)) _Key.a,
    if (g.pressed(GamepadButton.b)) _Key.b,
  };

  void _tick() {
    if (!mounted) return;
    _clockMs += ControllerMenus.step.inMilliseconds;
    final controls = ref.read(controlsClaimsProvider).current;
    if (!controls.menus) {
      _active = false;
      return;
    }
    if (!_active) {
      // Back from a game: start afresh, and give every phone the menu's
      // buttons again.
      _active = true;
      _before.clear();
      _repeat.clear();
      _labelled.clear();
    }
    final host = ref.read(gameHostProvider);
    // A phone that is away keeps no menu layout (m12 bug 1107d): it would be
    // sent again on rejoin, over the game's own.
    final players = [
      for (final p in host.players)
        if (!p.simulated && !p.local && !p.away) p,
    ];
    _showLayout(host, players, controls);
    for (final p in players) {
      // A or B may change the screen: nothing more this time.
      if (_read(host, p, controls.only)) return;
    }
  }

  /// Each phone gets the menu's buttons, or gets them back after a game.
  void _showLayout(GameHost host, List<GamePlayer> players, Controls controls) {
    for (final p in players) {
      final layout = _layoutFor(p, controls);
      if (!identical(_labelled[p.id], layout)) {
        _labelled[p.id] = layout;
        host.setLayout(p.id, layout);
      }
    }
    _forget(players);
  }

  /// The buttons one phone gets: [Controls.otherLayout] when the claim limits
  /// the menus to other players, else [Controls.layout], else the menu's.
  static GameLayoutMessage _layoutFor(GamePlayer p, Controls controls) {
    final only = controls.only;
    final outside = only != null && !only.contains(p.id);
    if (outside) return controls.otherLayout ?? controls.layout ?? menuLayout;
    return controls.layout ?? menuLayout;
  }

  /// Drops what the menus remembered about the phones that left.
  void _forget(List<GamePlayer> players) {
    bool gone(String id) => !players.any((p) => p.id == id);
    _labelled.removeWhere((id, _) => gone(id));
    _before.removeWhere((id, _) => gone(id));
    _repeat.removeWhere((id, _) => gone(id));
  }

  /// Reads one phone's buttons: a new press, and a held direction repeating.
  /// True when A or B was pressed, which may have changed the screen.
  bool _read(GameHost host, GamePlayer p, Set<String>? only) {
    final now = _keysOf(host.gamepad(p.id));
    final before = _before[p.id];
    _before[p.id] = now;
    if (before == null) return false;
    if (only != null && !only.contains(p.id)) return false;
    final pressed = now.difference(before);
    for (final key in pressed) {
      if (key == _Key.a || key == _Key.b) {
        _repeat.remove(p.id);
        _press(key);
        return true;
      }
      _repeat[p.id] = (key: key, atMs: _clockMs + ControllerMenus.repeatAfter.inMilliseconds);
      _press(key);
    }
    _repeatHeld(p.id, now, pressed);
    return false;
  }

  /// A direction still held, with nothing new pressed, repeats once it's due.
  void _repeatHeld(String id, Set<_Key> now, Set<_Key> pressed) {
    final held = _repeat[id];
    if (held == null || pressed.isNotEmpty) return;
    if (!now.contains(held.key)) {
      _repeat.remove(id);
    } else if (_clockMs >= held.atMs) {
      _repeat[id] = (key: held.key, atMs: _clockMs + ControllerMenus.repeatEvery.inMilliseconds);
      _press(held.key);
    }
  }

  /// Whether A would press something where the focus is.
  static bool _pressable(FocusNode? node) {
    final context = node?.context;
    return context != null && !HostOnly.of(context) && Actions.maybeFind<ActivateIntent>(context) != null;
  }

  /// Whether the top screen has something only the host may press, and
  /// nothing a pad may: there the pad's B does nothing either.
  static bool _onlyHostControls(FocusNode? focus) {
    final scope = focus?.nearestScope ?? FocusManager.instance.rootScope;
    var hostOnly = false;
    for (final node in scope.traversalDescendants) {
      final context = node.context;
      if (context == null || Actions.maybeFind<ActivateIntent>(context) == null) continue;
      if (!HostOnly.of(context)) return false;
      hostOnly = true;
    }
    return hostOnly;
  }

  /// A direction landed on a [HostOnly] node: keep going the same way until
  /// the focus is on something a pad may press, else go back to [from].
  ///
  /// The focus manager applies a focus change in a microtask, so this runs
  /// one step per microtask, after it.
  static void _leaveHostOnly(FocusNode from, TraversalDirection direction, [int step = 0]) {
    scheduleMicrotask(() {
      final here = FocusManager.instance.primaryFocus;
      if (here == null || !HostOnly.of(here.context)) return;
      if (step >= 32 || !here.focusInDirection(direction)) {
        if (from.context != null) from.requestFocus();
        return;
      }
      _leaveHostOnly(from, direction, step + 1);
    });
  }

  /// Puts the focus on the first thing A can press on the top screen, if it
  /// isn't on one already.
  bool _focusSomethingPressable() {
    final focus = FocusManager.instance.primaryFocus;
    if (_pressable(focus)) return true;
    final scope = focus?.nearestScope ?? FocusManager.instance.rootScope;
    for (final node in scope.traversalDescendants) {
      if (_pressable(node)) {
        node.requestFocus();
        return true;
      }
    }
    return false;
  }

  void _press(_Key key) {
    // A pad is working the menus, so this host shows the focus look until a
    // thumb touches it (m12 bug 1107f rule A).
    ref.read(hostFocusLookProvider.notifier).padUsed();
    final focus = FocusManager.instance.primaryFocus;
    switch (key) {
      case _Key.up || _Key.down || _Key.left || _Key.right:
        if (!_pressable(focus)) {
          _focusSomethingPressable();
          return;
        }
        final direction = switch (key) {
          _Key.up => TraversalDirection.up,
          _Key.down => TraversalDirection.down,
          _Key.left => TraversalDirection.left,
          _ => TraversalDirection.right,
        };
        focus!.focusInDirection(direction);
        // Never on a host-only control: step past it, or back where it was.
        _leaveHostOnly(focus, direction);
        // A direction never leaves the focus where A can't press.
        _focusSomethingPressable();
      case _Key.a:
        if (!_pressable(focus)) {
          _focusSomethingPressable();
          return;
        }
        // The key goes up before it goes down again, like a remote's, and again
        // after the press: the button the press reached holds the OK until it
        // comes up, so a press that changes the screen leaves it latched (M14
        // bugs B-008: the next remote OK on it was swallowed).
        _liftOk(focus!);
        try {
          Actions.maybeInvoke(focus.context!, const ActivateIntent());
        } finally {
          _liftOk(focus);
        }
      case _Key.b:
        // The navigator of whatever has the focus: the screen or a dialog.
        final context = focus?.context;
        // A screen of host-only controls is the host's alone.
        if (HostOnly.of(context) || _onlyHostControls(focus)) return;
        if (context != null) Navigator.maybeOf(context)?.maybePop();
    }
  }

  /// Lets the OK go up around [focus], the way the remote's key does after a
  /// press, so the next press starts from nothing held.
  ///
  /// A host button presses once and then waits for its key to come back up, so
  /// a held key's auto-repeat doesn't press it again; a phone's A brings no key
  /// events of its own, so without this a button worked on the first press only
  /// while the remote's kept working (M14 bugs B-008 and B-013). It is sent
  /// before the press and again after it: nothing a press path does leaves a
  /// button holding the OK.
  static void _liftOk(FocusNode focus) {
    const up = KeyUpEvent(
      timeStamp: Duration.zero,
      physicalKey: PhysicalKeyboardKey.gameButtonA,
      logicalKey: ControllerMenus.okKey,
    );
    for (final node in [focus, ...focus.ancestors]) {
      if (node.onKeyEvent?.call(node, up) == KeyEventResult.handled) return;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
