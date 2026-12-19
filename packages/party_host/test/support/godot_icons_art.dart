import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:party_host/src/city/art/city_character.dart';
import 'package:party_host/src/city/art/city_marks.dart' show cityBoltPath;
import 'package:party_host/src/ui/city_face.dart' show cityCheckGreen;
import 'package:party_host/src/ui/night_widgets.dart' show crownPath;
import 'package:protocol/protocol.dart' show playerColors;
import 'package:toy_look/toy_look.dart';

/// The small pictures Godot draws on its overlays, painted from the same code the 2D map home uses, at 256 px, on
/// transparent ground. The face, star, check and bolt are the numbers of lib/src/ui/city_face.dart (their painters
/// are private, so the numbers are repeated here); the crown is crownPath with a thin ink outline.

/// A face, star, check or bolt cell is this many px on a side; the crown's is as wide and [crownCellHeight] high.
const iconCell = 256;

/// The picture itself is this many px across inside its cell, so at least 4 px of the cell stay empty all round.
const iconContent = 240;

/// The crown is 0.7 as high as wide (NightCrown), plus the same empty space above and below.
const crownCellHeight = 184;

/// A face is drawn as the 2D draws it at this many logical px, then scaled up as a vector, so its outline is as thick
/// in proportion as it is on the 2D screens at that size.
const faceReferencePx = 46.0;

/// The crown's ink outline, in px of the 26 px wide crown it is drawn as: thin, so the gold stays most of it.
const crownOutlinePx = 0.8;

/// The width the crown is drawn at in Godot, in px.
const crownUsedWidthPx = 26.0;

/// The atlas is this wide; the pictures are packed left to right in rows.
const atlasWidth = 2048;

const _ink = Color(0xFF1E1646);

/// One small picture: its name in the table and its pixels.
class GodotIcon {
  const GodotIcon(this.name, this.image);

  final String name;
  final ui.Image image;
}

/// The name of the face for [seat] (0 to 7) in the color of slot [slot] (0 to 5, the order of the protocol's colors).
String faceName(int seat, int slot) => 'face_s${seat}_c$slot';

const seatCount = 8;
final slotCount = playerColors.length;

/// Paints [draw] onto a transparent [width] x [height] picture.
Future<ui.Image> _paint(int width, int height, void Function(Canvas canvas) draw) {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final picture = recorder.endRecording();
  final image = picture.toImageSync(width, height);
  picture.dispose();
  return Future.value(image);
}

/// The face of [seat] wearing the color of [slot], with its number badge: the 2D face cannot be drawn without it
/// (paintCityCharacter always paints the badge).
Future<ui.Image> paintFace(int seat, int slot, ToyLook look) => _paint(iconCell, iconCell, (canvas) {
  const edge = (iconCell - iconContent) / 2;
  canvas.translate(edge, edge);
  canvas.scale(iconContent / faceReferencePx);
  canvas.clipRect(const Rect.fromLTWH(0, 0, faceReferencePx, faceReferencePx));
  // The same numbers as the 2D face: the head, ring and accessory fill 1 / 1.26 of the box.
  final radius = faceReferencePx / 2 / 1.26;
  const centre = Offset(faceReferencePx / 2, faceReferencePx / 2);
  paintCityCharacter(
    canvas,
    foot: centre.translate(0, radius * cityHeadRaiseShare),
    headRadius: radius,
    seat: seat,
    look: look,
    color: Color(playerColors[slot]),
    shadow: false,
  );
});

/// The star, with the same numbers as the 2D status star.
Future<ui.Image> paintStar(ToyLook look) => _paint(iconCell, iconCell, (canvas) {
  final s = iconContent.toDouble();
  canvas.translate((iconCell - iconContent) / 2, (iconCell - iconContent) / 2);
  final width = math.max(s * 0.08, 1.0);
  final centre = Offset(0.5 * s, 0.54 * s);
  final outer = s * 0.5 - width / 2;
  final path = Path();
  for (var i = 0; i < 10; i++) {
    final r = i.isEven ? outer : outer * 0.45;
    final angle = -math.pi / 2 + i * math.pi / 5;
    final p = centre + Offset(math.cos(angle), math.sin(angle)) * r;
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  path.close();
  canvas.drawPath(path, Paint()..color = CityPalette.gold);
  canvas.drawPath(path, _line(width));
});

/// The bolt, with the same numbers as the 2D status bolt.
Future<ui.Image> paintBolt(ToyLook look) => _paint(iconCell, iconCell, (canvas) {
  final s = iconContent.toDouble();
  canvas.translate((iconCell - iconContent) / 2, (iconCell - iconContent) / 2);
  final path = cityBoltPath(Offset(0.5 * s, 0.5 * s), s * 0.94);
  canvas.drawPath(path, Paint()..color = CityPalette.gold);
  canvas.drawPath(path, _line(math.max(s * 0.08, 1.0)));
});

/// The check (a green disc with a tick), with the same numbers as the 2D status check.
Future<ui.Image> paintCheck(ToyLook look) => _paint(iconCell, iconCell, (canvas) {
  final s = iconContent.toDouble();
  canvas.translate((iconCell - iconContent) / 2, (iconCell - iconContent) / 2);
  final width = math.max(s * 0.08, 1.0);
  Offset at(double x, double y) => Offset(x * s, y * s);
  final centre = at(0.5, 0.5);
  canvas.drawCircle(centre, s / 2 - width / 2, Paint()..color = cityCheckGreen);
  canvas.drawCircle(centre, s / 2 - width / 2, _line(width));
  final tick = Path()
    ..moveTo(at(0.28, 0.52).dx, at(0.28, 0.52).dy)
    ..lineTo(at(0.44, 0.68).dx, at(0.44, 0.68).dy)
    ..lineTo(at(0.74, 0.34).dx, at(0.74, 0.34).dy);
  canvas.drawPath(tick, _line(width * 1.4));
});

/// The crown: NightCrown's shape and its focus yellow, with the ink outline of [outlinePx] px at a crown
/// [crownUsedWidthPx] px wide (scaled up with the picture). No shadow.
Future<ui.Image> paintCrown(ToyLook look, {double outlinePx = crownOutlinePx}) =>
    _paint(iconCell, crownCellHeight, (canvas) {
      final stroke = outlinePx * iconContent / crownUsedWidthPx;
      // The outline is centered on the path, so the path is pulled in by half of it and the whole stays inside the box.
      final width = iconContent - stroke;
      final height = iconContent * 0.7 - stroke;
      canvas.translate((iconCell - width) / 2, (crownCellHeight - height) / 2);
      toyShape(
        canvas,
        crownPath(Size(width, height)),
        look.colors.focus,
        ToyShapeStyle(ink: look.colors.ink, outlineWidth: stroke, shadowAlpha: 0, shadowOffset: Offset.zero),
      );
    });

Paint _line(double width) => Paint()
  ..color = _ink
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// Every picture: all 48 faces (8 seats x 6 colors), then the crown, star, bolt and check.
Future<List<GodotIcon>> buildIcons({double crownOutline = crownOutlinePx}) async {
  final look = ToyLook.build(palette: ToyPalette.sunny, tv: false);
  return [
    for (var seat = 0; seat < seatCount; seat++)
      for (var slot = 0; slot < slotCount; slot++) GodotIcon(faceName(seat, slot), await paintFace(seat, slot, look)),
    GodotIcon('crown', await paintCrown(look, outlinePx: crownOutline)),
    GodotIcon('star', await paintStar(look)),
    GodotIcon('bolt', await paintBolt(look)),
    GodotIcon('check', await paintCheck(look)),
  ];
}

/// The packed atlas and its table (name to x, y, w, h in the atlas).
class GodotAtlas {
  const GodotAtlas(this.image, this.table);

  final ui.Image image;
  final Map<String, List<int>> table;

  String tableJson() => const JsonEncoder.withIndent(' ').convert({
    for (final e in table.entries) e.key: {'x': e.value[0], 'y': e.value[1], 'w': e.value[2], 'h': e.value[3]},
  });
}

/// Packs [icons] left to right in rows [atlasWidth] wide. Copies are exact (no scaling, source-over onto clear).
Future<GodotAtlas> packAtlas(List<GodotIcon> icons) async {
  final table = <String, List<int>>{};
  var x = 0;
  var y = 0;
  var rowHeight = 0;
  for (final icon in icons) {
    if (x + icon.image.width > atlasWidth) {
      x = 0;
      y += rowHeight;
      rowHeight = 0;
    }
    table[icon.name] = [x, y, icon.image.width, icon.image.height];
    x += icon.image.width;
    rowHeight = math.max(rowHeight, icon.image.height);
  }
  final height = y + rowHeight;
  final image = await _paint(atlasWidth, height, (canvas) {
    for (final icon in icons) {
      final r = table[icon.name]!;
      canvas.drawImage(icon.image, Offset(r[0].toDouble(), r[1].toDouble()), Paint());
    }
  });
  return GodotAtlas(image, table);
}

/// The picture's pixels, straight (not premultiplied) RGBA.
Future<Uint8List> straightRgba(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  return data!.buffer.asUint8List();
}

Future<Uint8List> pngBytes(ui.Image image) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

/// A contact sheet on a mid-green ground: every picture at 64 px, then 12 of them at the sizes they will be used at
/// (46, 34, 28, 26 and 20 px wide).
Future<ui.Image> contactSheet(List<GodotIcon> icons) async {
  const ground = Color(0xFF4F9A5B);
  const cell = 72.0;
  const columns = 12;
  final rows = (icons.length / columns).ceil();
  final sampleNames = [
    for (var s = 0; s < seatCount; s++) faceName(s, s % slotCount),
    'crown',
    'star',
    'bolt',
    'check',
  ];
  const sizes = [46.0, 34.0, 28.0, 26.0, 20.0];
  const sampleCell = 190.0;
  const sampleColumns = 6;
  final top = rows * cell + 12;
  final sampleRows = (sampleNames.length / sampleColumns).ceil();
  final width = (math.max(columns * cell, sampleColumns * sampleCell)).ceil();
  final height = (top + sampleRows * 70 + 8).ceil();
  Rect fit(GodotIcon icon, Offset at, double w) =>
      Rect.fromLTWH(at.dx, at.dy, w, w * icon.image.height / icon.image.width);
  return _paint(width, height, (canvas) {
    canvas.drawRect(Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()), Paint()..color = ground);
    void draw(GodotIcon icon, Rect to) => canvas.drawImageRect(
      icon.image,
      Rect.fromLTWH(0, 0, icon.image.width.toDouble(), icon.image.height.toDouble()),
      to,
      Paint()..filterQuality = FilterQuality.high,
    );
    for (var i = 0; i < icons.length; i++) {
      draw(icons[i], fit(icons[i], Offset((i % columns) * cell + 4, (i ~/ columns) * cell + 4), cell - 8));
    }
    final byName = {for (final i in icons) i.name: i};
    for (var i = 0; i < sampleNames.length; i++) {
      final icon = byName[sampleNames[i]]!;
      var x = (i % sampleColumns) * sampleCell + 4;
      final y = top + (i ~/ sampleColumns) * 70;
      for (final size in sizes) {
        draw(icon, fit(icon, Offset(x, y), size));
        x += size + 6;
      }
    }
  });
}
