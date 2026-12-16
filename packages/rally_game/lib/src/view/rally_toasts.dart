/// The Wind-Up Rally TV's toasts and start countdown: short pills that say what just happened (a double
/// drift boost, the last call, a car finishing), and the big 3-2-1 and Go! over the start.
///
/// Sizes come from the box's height, as in the HUD: toast text is at least 2.5% of the height, the
/// countdown digits at least 10%. Toasts take at most two lines.
library;

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../sim/rally_view.dart';
import 'rally_car_painter.dart' show RallyCarLook;
import 'rally_hud.dart' show RallyClearLayout;

/// What a toast is about. The order is its priority: a finish beats the last call, which beats a boost.
enum RallyToastKind { boost, lastCall, finish }

/// One line of news over the race. [ttl] is the seconds it has left on screen.
class RallyToast {
  const RallyToast({required this.text, required this.color, required this.ttl, this.kind = RallyToastKind.boost});

  final String text;

  final RallyToastKind kind;

  /// The colour of the swatch at the pill's left edge.
  final Color color;

  final double ttl;
}

/// At most this many toasts come out of one call.
const _maxToasts = 3;

/// How long a new toast stays on screen, in seconds.
const _toastTtl = 2.5;

/// The swatch for news that is not about one car.
const _neutral = Color(0xFF8A8A8A);

/// The toasts for the change from [prev] to [next]. Cars are matched by ID; [names] gives each car's
/// name and [looks] its colour. Fires a toast for each car whose double drift boost just ended
/// (tier 2 to 0 with more boost left than before), for the last call starting, and for each car that
/// just finished. At most three, in that order.
List<RallyToast> rallyToastsBetween(
  RallyView prev,
  RallyView next,
  Map<String, String> names,
  Map<String, RallyCarLook> looks,
) {
  final before = {for (final c in prev.cars) c.id: c};
  final boosts = <RallyToast>[];
  final finishes = <RallyToast>[];
  for (final car in next.cars) {
    final was = before[car.id];
    if (was == null) continue;
    final name = names[car.id] ?? car.id;
    final color = looks[car.id]?.body ?? _neutral;
    if (was.driftTier == 2 && car.driftTier == 0 && car.boostRemaining > was.boostRemaining) {
      boosts.add(RallyToast(text: '$name: double drift boost!', color: color, ttl: _toastTtl));
    }
    if (!was.finished && car.finished) {
      finishes.add(RallyToast(text: '$name finished!', color: color, ttl: _toastTtl, kind: RallyToastKind.finish));
    }
  }
  final lastCall = prev.lastCallRemaining == 0 && next.lastCallRemaining > 0
      ? const [RallyToast(text: 'Last call!', color: _neutral, ttl: _toastTtl, kind: RallyToastKind.lastCall)]
      : const <RallyToast>[];
  return [...boosts, ...lastCall, ...finishes].take(_maxToasts).toList();
}

/// One message at a time. A finish shows at once and drops anything waiting; a last call or boost waits for
/// the shown message to have been up [minShown] seconds. A newer boost replaces a waiting boost, and a
/// boost never interrupts a shown last call or finish. Pure logic: the caller feeds it frames and clock ticks.
class RallyToastQueue {
  /// The least time, in seconds, a shown message stays before the next one replaces it.
  static const minShown = 1.2;

  RallyToast? _shown;
  double _age = 0;
  final _waiting = <RallyToast>[];

  /// What to draw: nothing, or the one shown message.
  List<RallyToast> get visible => [?_shown];

  /// Whether nothing is shown or waiting, so no clock needs to run.
  bool get isIdle => _shown == null && _waiting.isEmpty;

  /// Takes the news from one frame.
  void add(Iterable<RallyToast> fresh) {
    for (final t in fresh.where((t) => t.kind == RallyToastKind.finish)) {
      if (_shown == null || _shown!.kind != RallyToastKind.finish) {
        _show(t);
        _waiting.clear();
      } else {
        _waiting.removeWhere((w) => w.kind != RallyToastKind.finish);
        _waiting.add(t);
      }
    }
    for (final t in fresh.where((t) => t.kind != RallyToastKind.finish)) {
      if (t.kind == RallyToastKind.boost || t.kind == RallyToastKind.lastCall) {
        _waiting.removeWhere((w) => w.kind == t.kind);
      }
      _waiting.add(t);
    }
    if (_shown == null) _promote();
  }

  /// Moves the clock on by [dt] seconds.
  void tick(double dt) {
    final shown = _shown;
    if (shown != null) {
      _age += dt;
      final left = shown.ttl - dt;
      _shown = left > 0 ? RallyToast(text: shown.text, color: shown.color, ttl: left, kind: shown.kind) : null;
    }
    if (_waiting.isEmpty) return;
    final now = _shown;
    // Lower news never cuts a shown message short: it waits until that one has run its time.
    if (now == null || (_age >= minShown && _best().kind.index >= now.kind.index)) _promote();
  }

  RallyToast _best() {
    var best = _waiting.first;
    for (final w in _waiting) {
      if (w.kind.index > best.kind.index) best = w;
    }
    return best;
  }

  void _show(RallyToast t) {
    _shown = t;
    _age = 0;
  }

  /// Shows the best waiting message: highest priority, oldest first.
  void _promote() {
    if (_waiting.isEmpty) return;
    final best = _best();
    _waiting.remove(best);
    _show(best);
  }
}

/// The toasts on screen, stacked at the bottom centre. The caller owns the timers: each toast's
/// [RallyToast.ttl] is the seconds left, and it fades over the last 0.3 s.
class RallyToastLayer extends StatelessWidget {
  const RallyToastLayer({super.key, required this.toasts, this.hudRects = const []});

  final List<RallyToast> toasts;

  /// The app's own readouts drawn over the game: the toasts stack above them, not over them.
  final List<Rect> hudRects;

  /// Font size as a share of the box height.
  static const _textShare = 0.03;

  /// A pill's width at most, as a share of the box width.
  static const _widthShare = 0.6;

  /// The seconds over which a toast fades out.
  static const _fadeSeconds = 0.3;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final h = box.maxHeight;
        final pad = h * 0.02;
        final font = h * _textShare;
        return Stack(
          children: [
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: RallyClearLayout(
                  horizontal: 0,
                  sideInset: pad,
                  edgeInset: pad,
                  gap: pad,
                  hudRects: hudRects,
                  fromBottom: true,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < toasts.length; i++)
                      Padding(
                        padding: EdgeInsets.only(top: pad * 0.5),
                        child: Opacity(
                          key: ValueKey('toast-$i'),
                          opacity: (toasts[i].ttl / _fadeSeconds).clamp(0.0, 1.0),
                          child: _pill(look, font, toasts[i], box.maxWidth * _widthShare),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _pill(ToyLook look, double font, RallyToast toast, double maxWidth) =>
      rallyToastPill(look, font, toast, maxWidth);
}

/// A paper pill with an ink edge, a coloured swatch, and ink text of at most two lines. [paperOpacity] fades only the
/// pill's paper; the edge, the swatch and the text stay opaque.
Widget rallyToastPill(ToyLook look, double font, RallyToast toast, double maxWidth, {double paperOpacity = 1.0}) {
  final ink = look.colors.ink;
  final paper = look.colors.paper;
  return ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: Container(
      padding: EdgeInsets.symmetric(horizontal: font * 0.6, vertical: font * 0.3),
      decoration: BoxDecoration(
        color: paperOpacity >= 1.0 ? paper : paper.withValues(alpha: paper.a * paperOpacity.clamp(0.0, 1.0)),
        borderRadius: BorderRadius.circular(font * 2),
        border: Border.all(color: ink, width: look.sizes.outlineWidth),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: font * 0.8,
            height: font * 0.8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: toast.color,
              border: Border.all(color: ink, width: look.sizes.outlineWidth),
            ),
          ),
          SizedBox(width: font * 0.5),
          Flexible(
            child: Text(
              toast.text,
              style: look.type.button.copyWith(fontSize: font, color: ink),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    ),
  );
}

/// The start countdown: while the race is in its countdown, the whole second left (3, 2, 1) huge in
/// the middle; while [goRemaining] is given (the caller shows it for the first 0.8 s of the race),
/// "Go!". Nothing otherwise.
class RallyCountdownBanner extends StatelessWidget {
  const RallyCountdownBanner({super.key, required this.view, this.goRemaining});

  final RallyView view;

  /// Seconds left of the "Go!" word, or null when it is not showing.
  final double? goRemaining;

  /// Font size as a share of the box height.
  static const _textShare = 0.3;

  @override
  Widget build(BuildContext context) {
    final go = goRemaining != null;
    final counting = view.phase == RallyPhase.countdown && view.countdownRemaining > 0;
    if (!go && !counting) return const SizedBox.shrink();
    final look = ToyLookScope.of(context);
    final ink = look.colors.ink;
    final label = go ? 'Go!' : '${view.countdownRemaining.ceil()}';
    return LayoutBuilder(
      builder: (context, box) {
        final font = box.maxHeight * _textShare;
        return Center(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: font * 0.4, vertical: font * 0.1),
            decoration: BoxDecoration(
              color: look.colors.paper,
              borderRadius: BorderRadius.circular(font),
              border: Border.all(color: ink, width: look.sizes.outlineWidth),
            ),
            child: Text(
              label,
              key: ValueKey(go ? 'go' : 'count'),
              style: look.type.button.copyWith(fontSize: font, color: ink),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        );
      },
    );
  }
}
