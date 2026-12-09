import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_scene.dart';
import '../city/art/city_token_glide.dart';
import '../host_presence.dart';
import '../night/opening_clock.dart';
import '../night/opening_plan.dart';
import '../providers.dart';
import '../text/opening_text.dart';
import 'host_button.dart';
import 'night_footer_buttons.dart' show nightFooterButtonWidthFor;
import 'opening_beats.dart';
import 'opening_bolts_card.dart';
import 'opening_short.dart';

/// How the opening ended: what its route pops with. A null pop never happens, so the night is never dropped by it.
enum OpeningResult {
  /// The clock ran through every beat. Only this sets the "seen" flag.
  ranToEnd,

  /// The host skipped it: Skip, Enter, Escape or a system back.
  skipped,
}

/// The map's night: a dark blue the tokens, roads and tags stand out from, as the mockups draw it.
const _nightSky = Color(0xFF211A55);

/// The time bar's height, in frame px.
const _barPx = 6.0;

/// The opening of a City Rush night (opening1a, "Meet the city"): beats 1 to 3 over the whole map, then beat 4's
/// body from [boltsBeat]. It is a route's whole screen: push it, and it pops once with an [OpeningResult] when it
/// ends. It owns an [OpeningClock] on the night's own away signal, so a hidden host freezes it.
///
/// Skip is the only control: a [HostButton] that has the focus, so Enter and Select press it; a tap does too, and so
/// do Escape and a system back, so nothing but Skip ever leaves the opening early and the route never pops with null.
/// The TV names the host's button ("Host: Skip", top right); a touch-first host just says "Skip", bottom right.
class OpeningScreen extends ConsumerStatefulWidget {
  const OpeningScreen({
    super.key,
    required this.plan,
    required this.snapshot,
    required this.nameOf,
    this.colorOf,
    this.boltsBeat = openingBoltsCard,
    this.glideFrom = const {},
  });

  /// The tiles the tokens stood on before the opening, by player id (the map lobby's Plaza spots): the tokens glide
  /// from there to their start roads over the opening's first half second. Empty leaves them on their start roads.
  final Map<String, CityTokenSpot> glideFrom;

  /// What to show and for how long, frozen when the night started.
  final OpeningPlan plan;

  /// The city to draw.
  final CitySnapshot snapshot;

  /// The display name of a player id.
  final String Function(String playerId) nameOf;

  /// The color each player chose, or null for the seat's color.
  final CityColorOf? colorOf;

  /// Draws beat 4's body.
  final OpeningBeatBuilder boltsBeat;

  @override
  ConsumerState<OpeningScreen> createState() => _OpeningScreenState();
}

class _OpeningScreenState extends ConsumerState<OpeningScreen> {
  late final OpeningClock _clock;
  bool _popped = false;

  @override
  void initState() {
    super.initState();
    _clock = OpeningClock(plan: widget.plan, away: ref.read(hostAwayProvider), onDone: _onDone);
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  void _onDone({required bool ranToEnd}) {
    if (_popped || !mounted) return;
    _popped = true;
    Navigator.of(context).pop(ranToEnd ? OpeningResult.ranToEnd : OpeningResult.skipped);
  }

  String _title(OpeningBeat beat) => switch (beat) {
    OpeningBeat.meetTheCity => OpeningText.meetTheCity,
    OpeningBeat.findYourSpot => OpeningText.findYourSpot,
    OpeningBeat.theGoal => OpeningText.theGoal,
    OpeningBeat.howBolts => OpeningText.howBoltsWork,
    OpeningBeat.shortFrame => OpeningText.shortTitle,
  };

  /// The milliseconds the beats before [index] last.
  int _beatStartMs(int index) =>
      [for (final beat in widget.plan.beats.take(index)) beat.seconds * 1000].fold(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(hostTouchFirstProvider);
    return PopScope(
      canPop: false,
      // A system back (the remote's Back) is Skip; the pop it asked for never happens on its own.
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _clock.skip();
      },
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _clock.skip},
        child: ColoredBox(
          key: const Key('openingScreen'),
          color: _nightSky,
          // A route has no Material of its own, and a Text with none above it draws in the fallback style with a
          // yellow underline: the picture showed it.
          child: Material(
            type: MaterialType.transparency,
            child: SafeArea(
              child: ListenableBuilder(
                listenable: _clock,
                builder: (context, _) => _frame(context, phone: phone),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _frame(BuildContext context, {required bool phone}) {
    final look = ToyLookScope.of(context);
    final plan = widget.plan;
    final index = _clock.beat;
    final beat = plan.beats[index];
    final beatMs = _clock.elapsedMs - _beatStartMs(index);
    final skipLabel = phone ? OpeningText.skipPhone : OpeningText.skipTv;
    final skip = SizedBox(
      width: nightFooterButtonWidthFor(context, skipLabel),
      height: look.sizes.buttonHeight,
      child: HostButton(
        key: const Key('openingSkip'),
        label: skipLabel,
        icon: Icons.skip_next_rounded,
        autofocus: true,
        onPressed: _clock.skip,
      ),
    );
    return Stack(
      children: [
        Positioned.fill(
          child: beat == OpeningBeat.howBolts
              ? Padding(
                  padding: EdgeInsets.fromLTRB(
                    openingEdgePx,
                    look.sizes.buttonHeight + 2 * ToySizes.space16,
                    openingEdgePx,
                    phone ? look.sizes.buttonHeight + 2 * ToySizes.space16 : openingEdgePx,
                  ),
                  child: widget.boltsBeat(context, plan, phone: phone),
                )
              : beat == OpeningBeat.shortFrame
              ? OpeningShort(
                  plan: plan,
                  snapshot: widget.snapshot,
                  beatMs: beatMs,
                  phone: phone,
                  nameOf: widget.nameOf,
                  colorOf: widget.colorOf,
                  glideFrom: widget.glideFrom,
                )
              : OpeningMapBeat(
                  plan: plan,
                  snapshot: widget.snapshot,
                  beat: math.min(index, 2),
                  beatMs: beatMs,
                  phone: phone,
                  nameOf: widget.nameOf,
                  colorOf: widget.colorOf,
                  glideFrom: widget.glideFrom,
                  glideMs: _clock.elapsedMs,
                ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: _barPx,
          child: _TimeBar(progress: _clock.elapsedMs / _clock.totalMs),
        ),
        Positioned(
          left: openingEdgePx,
          top: ToySizes.space16,
          child: _TitlePill(title: _title(beat)),
        ),
        Positioned(
          right: openingEdgePx,
          top: phone ? null : ToySizes.space16,
          bottom: phone ? ToySizes.space16 : null,
          child: skip,
        ),
      ],
    );
  }
}

/// The thin bar along the top: how much of the whole opening has played.
class _TimeBar extends StatelessWidget {
  const _TimeBar({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return ColoredBox(
      key: const Key('openingTimeBar'),
      color: look.colors.paper.withValues(alpha: 0.25),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          key: const Key('openingTimeFill'),
          widthFactor: progress.clamp(0.0, 1.0),
          heightFactor: 1,
          child: ColoredBox(color: look.colors.focus),
        ),
      ),
    );
  }
}

/// The beat's title, top left, on the look's focus yellow.
class _TitlePill extends StatelessWidget {
  const _TitlePill({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: look.colors.focus,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner * 2),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space16, vertical: ToySizes.space4),
        child: Text(title, style: look.type.button.copyWith(color: look.colors.ink)),
      ),
    );
  }
}
