/// Works out how each Wind-Up Rally car looks, and draws the little "CPU" badge on a computer car.
///
/// A phone car wears its player's character (the host's choice, or the number's default). A
/// computer car wears the antenna on the first colour slot no phone car uses, in slot order, and
/// is drawn a little paler by [RallyCarLook.cpu].
library;

import 'dart:math' as math;
import 'dart:ui' show Canvas, FontWeight, Offset, Paint, PaintingStyle, Path, Radius, Rect, RRect, TextDirection;

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;
import 'package:game_kit/game_kit.dart';
import 'package:protocol/protocol.dart';
import 'package:toy_look/toy_look.dart';

import '../sim/rally_ranking.dart';
import '../sim/rally_view.dart';
import 'rally_car_painter.dart';
import 'rally_detail.dart';
import 'rally_stage.dart';

/// The look of one car: a phone car's character, or a computer car's antenna on a free slot.
///
/// [choice] is the host's character for the player, when they sent one; [number] is the player's
/// number, whose default character a phone car wears without a choice. [usedSlots] are the colour
/// slots already taken: a computer car takes the first one not in it, and wraps to slot 1 when all
/// six are taken.
RallyCarLook rallyCarLookFor({
  required RallyCarView car,
  required int number,
  PlayerCharacter? choice,
  ToyColors colors = ToyColors.sunny,
  Set<int> usedSlots = const {},
}) {
  if (car.kind == SlotKind.cpu) {
    final character = ToyCharacter(colourSlot: _freeSlot(usedSlots), accessory: ToyAccessory.antenna);
    return RallyCarLook(
      body: character.colourIn(colors),
      accessory: character.accessory,
      cpu: true,
      colourSlot: character.colourSlot,
    );
  }
  final character = ToyCharacter.of(choice, number);
  return RallyCarLook(
    body: character.colourIn(colors),
    accessory: character.accessory,
    colourSlot: character.colourSlot,
  );
}

/// The look of every car in [view], by car ID. A car's number is its roster entry's, else its
/// place in the view (1 for the first). Phone cars take their slots first; computer cars then take
/// the free slots in slot order.
Map<String, RallyCarLook> rallyCarLooks(RallyView view, ViewContext ctx) {
  final numbers = <String, int>{
    for (var i = 0; i < view.cars.length; i++) view.cars[i].id: ctx.roster[view.cars[i].id]?.number ?? i + 1,
  };
  final usedSlots = <int>{
    for (final car in view.cars)
      if (car.kind == SlotKind.phone) ToyCharacter.of(ctx.characters[car.id], numbers[car.id]!).colourSlot,
  };
  final looks = <String, RallyCarLook>{};
  for (final car in view.cars) {
    looks[car.id] = rallyCarLookFor(
      car: car,
      number: numbers[car.id]!,
      choice: ctx.characters[car.id],
      usedSlots: usedSlots,
    );
    if (car.kind == SlotKind.cpu) usedSlots.add(_freeSlot(usedSlots));
  }
  return looks;
}

/// The first colour slot not in [usedSlots], or slot 1 again when every slot is taken.
int _freeSlot(Set<int> usedSlots) {
  for (var slot = ToyCharacter.firstSlot; slot <= ToyCharacter.lastSlot; slot++) {
    if (!usedSlots.contains(slot)) return slot;
  }
  return ToyCharacter.firstSlot;
}

/// The text a computer car's badge says.
const rallyCpuBadgeText = 'CPU';

/// The badge text's font size in design units: 24 of the stage's 1080 is 2.2% of its height.
const rallyCpuBadgeFontUnits = 24.0;

/// How far above the ground, in tiles, the badge's centre sits: just above a car's roof.
const _badgeHeightTiles = 0.9;

/// The chip's padding and outline as shares of the font size.
const _badgePadShare = 0.3;
const _badgeOutlineShare = 0.08;

/// The laid-out badge text, for [stage]'s scale.
TextPainter rallyCpuBadgePainter(RallyStage stage) => TextPainter(
  text: TextSpan(
    text: rallyCpuBadgeText,
    style: TextStyle(
      color: ToyColors.sunny.ink,
      fontSize: rallyCpuBadgeFontUnits * stage.unit,
      fontWeight: FontWeight.w700,
    ),
  ),
  textDirection: TextDirection.ltr,
)..layout();

/// Draws the "CPU" badge above a computer car: a paper chip with an ink outline and the text in
/// ink. Draws nothing for a phone car. The text is drawn at every [detail].
void paintRallyCpuBadge(Canvas canvas, RallyStage stage, RallyCarView car, {RallyDetail detail = RallyDetail.normal}) {
  if (car.kind != SlotKind.cpu) return;
  final colors = ToyColors.sunny;
  final text = rallyCpuBadgePainter(stage);
  final fontSize = rallyCpuBadgeFontUnits * stage.unit;
  final pad = fontSize * _badgePadShare;
  final centre = stage.project(car.x, car.y, _badgeHeightTiles);
  final box = Rect.fromCenter(center: centre, width: text.width + 2 * pad, height: text.height + 2 * pad);
  final chip = Path()..addRRect(RRect.fromRectAndRadius(box, Radius.circular(box.height / 2)));
  canvas.drawPath(chip, Paint()..color = colors.paper);
  canvas.drawPath(
    chip,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, fontSize * _badgeOutlineShare)
      ..color = colors.ink,
  );
  text.paint(canvas, box.topLeft + Offset(pad, pad));
}
