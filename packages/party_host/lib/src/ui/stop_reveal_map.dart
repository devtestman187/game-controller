/// The TV's stop reveal as a widget (M17 flow4b): the map before the stop, then each built tile in turn, with a
/// callout pill when a tile takes the lead over a rival.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:toy_look/toy_look.dart';

import '../city/art/city_map_view.dart';
import '../city/art/city_scene.dart';
import '../city/art/city_slot_map.dart' show CitySlotOf;
import '../city/stop_reveal_steps.dart';
import '../text/shop_text.dart';
import 'city_sentence.dart';
import 'floored_style.dart';

/// Plays [steps] on the city map: [before] first, the first step's frame after [revealStartMs], then each next frame
/// when the step before it has held [revealStepMs] (plus [revealOvertakeExtraMs] for an overtake). It uses Timers, so a
/// test drives it with pumps, and it cancels them when it leaves the tree.
class StopRevealMap extends StatefulWidget {
  /// Creates the reveal. [nameOf] and [colorOf] turn a player id into the name and color the callout shows.
  /// [onDone] is called once, when the last step has held its time (at once for an empty [steps]).
  const StopRevealMap({
    super.key = const Key('stopRevealMap'),
    required this.steps,
    required this.before,
    required this.nameOf,
    required this.colorOf,
    this.onDone,
    this.onStep,
    this.showCallout = true,
    this.seatOf,
    this.slotOf,
    this.daylight = false,
  });

  /// Whether the map is a day board: the time of the game just played, which the caller reads from the night's board time.
  final bool daylight;

  /// The seat a player's face is drawn for in the callout; null (or a null seat) keeps the name as words.
  final int? Function(String id)? seatOf;

  /// The character colour slot (1 to 6) of a player id, for the map's roads; null keeps each road's seat colour.
  final CitySlotOf? slotOf;

  /// Whether the map draws its own overtake callout at the top; false where the caller places an [OvertakeCallout] itself
  /// (the map home).
  final bool showCallout;

  /// The tiles to reveal, in order.
  final List<RevealStep> steps;

  /// The board before the stop, shown until the first step.
  final CitySnapshot before;

  /// The display name of a player id.
  final String Function(String id) nameOf;

  /// The color of a player id.
  final Color Function(String id) colorOf;

  /// Called when the reveal is over, or null for no call.
  final VoidCallback? onDone;

  /// Called as each step reaches the map, for its sound (audio6a), or null for no call.
  final void Function(RevealStep step)? onStep;

  @override
  State<StopRevealMap> createState() => _StopRevealMapState();
}

class _StopRevealMapState extends State<StopRevealMap> {
  Timer? _timer;

  /// The step on the map, or -1 while the board before the stop is shown.
  int _index = -1;

  /// True once the last step's hold is over; the map keeps its last frame but no pill is shown then.
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    if (widget.steps.isEmpty) {
      // The parent is still building, so it hears about the end after this frame.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDone?.call();
      });
    } else {
      _timer = Timer(const Duration(milliseconds: revealStartMs), _advance);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Shows the next step and waits out its hold; after the last step's hold the reveal is done.
  void _advance() {
    final steps = widget.steps;
    if (_index == steps.length - 1) {
      setState(() => _ended = true);
      widget.onDone?.call();
      return;
    }
    setState(() => _index++);
    widget.onStep?.call(steps[_index]);
    final holdMs = revealStepMs + (steps[_index].passedId == null ? 0 : revealOvertakeExtraMs);
    _timer = Timer(Duration(milliseconds: holdMs), _advance);
  }

  @override
  Widget build(BuildContext context) {
    final step = _index < 0 ? null : widget.steps[_index];
    final passedId = step?.passedId;
    return Stack(
      children: [
        Positioned.fill(
          child: CityMapView(
            snapshot: step?.frame ?? widget.before,
            colorOf: widget.colorOf,
            slotOf: widget.slotOf,
            daylight: widget.daylight,
            dusk: !widget.daylight,
          ),
        ),
        if (widget.showCallout && step != null && passedId != null && !_ended)
          Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.only(top: ToySizes.space16),
              child: OvertakeCallout(
                parts: overtakeParts(widget.nameOf, widget.seatOf, step.playerId, passedId),
                dotColor: widget.colorOf(step.playerId),
              ),
            ),
          ),
      ],
    );
  }
}

/// The parts of "Ann passes Bo!" for the passer [passerId] and the player [passedId]: the words of [ShopText.passes] with
/// each name as a face. [seatOf] gives the seat a face is drawn for; with none (or a null seat) the name stays as words.
List<SentencePart> overtakeParts(
  String Function(String id) nameOf,
  int? Function(String id)? seatOf,
  String passerId,
  String passedId,
) => sentenceParts([
  SentenceName(nameOf(passerId), seatOf?.call(passerId)),
  SentenceName(nameOf(passedId), seatOf?.call(passedId)),
], (n) => ShopText.passes(n[0], n[1]));

/// The pill that says who passes whom: the passer's color dot and the line, on paper with an ink outline.
class OvertakeCallout extends StatelessWidget {
  /// Creates the pill: the sentence [parts] after the passer's [dotColor] dot.
  const OvertakeCallout({super.key, required this.parts, required this.dotColor, this.fontPx, this.faceSize});

  final List<SentencePart> parts;
  final Color dotColor;

  /// The faces' side in the parent's px when the caller sets it; null keeps the face floor.
  final double? faceSize;

  /// The text's size in the parent's px when the caller sets it in its own units (the map home's stage); null keeps the
  /// frame's button size, raised to the floor.
  final double? fontPx;

  @override
  Widget build(BuildContext context) {
    final look = ToyLookScope.of(context);
    final colors = look.colors;
    final floored = flooredStyle(context, ToyType.frame.button, colors.ink);
    // A caller that sets the size has floored it already.
    final style = fontPx == null ? floored : floored.copyWith(fontSize: fontPx);
    // The dot is as wide as the text is high, so it scales and floors with the text beside it.
    final dotSizePx = style.fontSize ?? 0;
    return Semantics(
      container: true,
      child: DecoratedBox(
        key: const Key('stopOvertake'),
        decoration: BoxDecoration(
          color: colors.paper,
          border: Border.all(color: colors.ink, width: look.sizes.outlineWidth),
          borderRadius: BorderRadius.circular(ToySizes.cardCorner),
        ),
        child: Padding(
          padding: const EdgeInsets.all(ToySizes.space8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                child: SizedBox(width: dotSizePx, height: dotSizePx),
              ),
              const SizedBox(width: ToySizes.space8),
              Flexible(
                child: CitySentence(parts: parts, style: style, faceSize: faceSize),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
