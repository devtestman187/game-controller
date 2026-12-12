import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_scene.dart';
import '../city/art/city_slot_map.dart' show CitySlotOf;
import '../city/art/city_token_glide.dart';
import '../host_presence.dart';
import '../night/city_night_provider.dart' show comingGameIsDay;
import '../night/opening_clock.dart';
import '../night/opening_plan.dart';
import '../providers.dart';
import '../text/opening_text.dart';
import 'host_button.dart';
import 'night_footer_buttons.dart' show nightFooterButtonWidthFor;
import 'opening_beats.dart';
import 'opening_bolts_map.dart';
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

/// The opening of a City Rush night (opening1a, "Meet the city"): cards 1 to 3 over the whole map, then card 4's
/// body from [boltsBeat]; the short opening is one recap card. It is a route's whole screen: push it, and it pops once
/// with an [OpeningResult] when it ends. It owns an [OpeningClock] on the night's own away signal, so a hidden host
/// freezes it. No timer moves a card on: each one loops its city demo until the host presses Next.
///
/// Next is a [HostButton] that has the focus, so Enter, Space and Select press it; a tap on it or on the card does too,
/// and Next on the last card ends the opening as seen. Skip sits beside it (Escape and a system back are Skip as
/// well) and ends it as not seen, so the route never pops with null. A pill beside the title counts the cards
/// ("2 of 4") when there is more than one. The TV names the host's button ("Host: Skip", top right); a touch-first
/// host just says "Skip", bottom right.
class OpeningScreen extends ConsumerStatefulWidget {
  const OpeningScreen({
    super.key,
    required this.plan,
    required this.snapshot,
    required this.nameOf,
    this.colorOf,
    this.slotOf,
    this.boltsBeat = openingBoltsMap,
    this.glideFrom = const {},
    this.nexts = const Stream<String>.empty(),
    this.skips = const Stream<String>.empty(),
    this.spotlight = true,
  });

  /// Whether cards 1 to 3 dim the map but what they describe. On by default; the recap never dims. A test switch.
  final bool spotlight;

  /// A Skip from a joined phone (the sending controller's id): each ends the opening as the host's Skip does, so it
  /// does not count as seen. Ignored while the host app is hidden. Default: none.
  final Stream<String> skips;

  /// A Next from a joined phone (the sending controller's id): each event steps one card, as a host Next press does.
  /// Ignored while the host app is hidden. Default: none.
  final Stream<String> nexts;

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

  /// The colour slot (1 to 6) each player chose, for the roads; null when none is chosen.
  final CitySlotOf? slotOf;

  /// Draws beat 4's body.
  final OpeningBeatBuilder boltsBeat;

  @override
  ConsumerState<OpeningScreen> createState() => _OpeningScreenState();
}

class _OpeningScreenState extends ConsumerState<OpeningScreen> {
  late final OpeningClock _clock;
  late final StreamSubscription<String> _phoneNexts;
  late final StreamSubscription<String> _phoneSkips;
  late final ValueListenable<bool> _away;
  bool _popped = false;

  @override
  void initState() {
    super.initState();
    _away = ref.read(hostAwayProvider);
    _clock = OpeningClock(plan: widget.plan, away: _away, onDone: _onDone);
    _phoneNexts = widget.nexts.listen((_) {
      if (!_away.value) _clock.next();
    });
    _phoneSkips = widget.skips.listen((_) {
      if (!_away.value) _clock.skip();
    });
  }

  @override
  void dispose() {
    unawaited(_phoneNexts.cancel());
    unawaited(_phoneSkips.cancel());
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
    final beatMs = _clock.beatMs;
    final skipLabel = phone ? OpeningText.skipPhone : OpeningText.skipTv;
    final skip = SizedBox(
      width: nightFooterButtonWidthFor(context, skipLabel),
      height: look.sizes.buttonHeight,
      child: HostButton(
        key: const Key('openingSkip'),
        label: skipLabel,
        icon: Icons.skip_next_rounded,
        onPressed: _clock.skip,
      ),
    );
    final next = SizedBox(
      width: nightFooterButtonWidthFor(context, OpeningText.next),
      height: look.sizes.buttonHeight,
      child: HostButton(
        key: const Key('openingNext'),
        label: OpeningText.next,
        icon: Icons.arrow_forward_rounded,
        autofocus: true,
        onPressed: _clock.next,
      ),
    );
    final cards = plan.beats.length;
    // The opening shows the coming game's time: game 0 at night start.
    final daylight = comingGameIsDay(ref);
    return Stack(
      children: [
        // A tap anywhere on the card steps to the next one; the buttons above it take their own taps.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _clock.next,
            child: beat == OpeningBeat.howBolts
                ? widget.boltsBeat(
                    context,
                    plan,
                    phone: phone,
                    snapshot: widget.snapshot,
                    daylight: daylight,
                    colorOf: widget.colorOf,
                    slotOf: widget.slotOf,
                  )
                : beat == OpeningBeat.shortFrame
                ? OpeningShort(
                    plan: plan,
                    snapshot: widget.snapshot,
                    beatMs: beatMs,
                    phone: phone,
                    nameOf: widget.nameOf,
                    colorOf: widget.colorOf,
                    slotOf: widget.slotOf,
                    glideFrom: widget.glideFrom,
                    daylight: daylight,
                  )
                : OpeningMapBeat(
                    plan: plan,
                    snapshot: widget.snapshot,
                    beat: math.min(index, 2),
                    beatMs: beatMs,
                    phone: phone,
                    nameOf: widget.nameOf,
                    colorOf: widget.colorOf,
                    slotOf: widget.slotOf,
                    glideFrom: widget.glideFrom,
                    glideMs: _clock.elapsedMs,
                    spotlight: widget.spotlight,
                    daylight: daylight,
                  ),
          ),
        ),
        Positioned(
          left: openingEdgePx,
          top: ToySizes.space16,
          child: Row(
            key: const Key('openingTitleRow'),
            mainAxisSize: MainAxisSize.min,
            children: [
              _TitlePill(title: _title(beat)),
              if (cards > 1) ...[
                const SizedBox(width: ToySizes.space8),
                _CounterPill(text: OpeningText.cardCounter(index + 1, cards)),
              ],
            ],
          ),
        ),
        Positioned(
          right: openingEdgePx,
          top: phone ? null : ToySizes.space16,
          bottom: phone ? ToySizes.space16 : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              next,
              const SizedBox(width: ToySizes.space16),
              skip,
            ],
          ),
        ),
      ],
    );
  }
}

/// The card counter, "2 of 4", a small pill beside the title.
class _CounterPill extends StatelessWidget {
  const _CounterPill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    return DecoratedBox(
      key: const Key('openingCounter'),
      decoration: BoxDecoration(
        color: look.colors.paper,
        borderRadius: BorderRadius.circular(ToySizes.cardCorner * 2),
        border: Border.all(color: look.colors.ink, width: look.sizes.outlineWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: ToySizes.space16, vertical: ToySizes.space4),
        child: Text(text, style: look.type.button.copyWith(color: look.colors.ink)),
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
