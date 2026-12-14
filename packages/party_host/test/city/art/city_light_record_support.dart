import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:party_host/src/city/art/city_glow_field.dart';
import 'package:party_host/src/city/art/city_grid.dart';
import 'package:party_host/src/city/art/city_layout.dart';
import 'package:party_host/src/city/art/city_life_lamps.dart';
import 'package:party_host/src/city/art/city_life_painter.dart';
import 'package:party_host/src/city/rules.dart';

import 'city_art_support.dart';

/// Support for city_light_record_test.dart: a canvas that writes every draw call as one text line, the same frame
/// the life layer paints, and the night glow's byte hash. Everything here is text, so a fixture can hold it.

/// Seated roads in the record: each has this many tiles built, so its lamps are lit.
const _recordBuiltTiles = 3;

/// The lamp hue of the glow record: a fixed literal, so the record does not depend on road themes.
const _recordLampHue = ui.Color(0xFFFFC857);

/// A canvas that writes one line per call: the method name, then each positional argument.
class LightRecordCanvas implements ui.Canvas {
  final List<String> lines = [];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString().replaceAll(RegExp(r'^Symbol\("|"\)$'), '');
    final args = invocation.positionalArguments.map(describeArg).join(' ');
    lines.add('$name $args'.trimRight());
    return null;
  }
}

/// A number to two decimals: a logical pixel to 0.01.
String fixed(double v) => v.toStringAsFixed(2);

String _rect(ui.Rect r) => '${fixed(r.left)},${fixed(r.top)},${fixed(r.right)},${fixed(r.bottom)}';

/// One draw-call argument as text, in a form that does not depend on object identity.
String describeArg(Object? arg) => switch (arg) {
  null => 'null',
  final ui.Paint paint => describePaint(paint),
  final ui.Offset o => '(${fixed(o.dx)},${fixed(o.dy)})',
  final ui.Rect r => 'rect(${_rect(r)})',
  final ui.RRect r => 'rrect(${_rect(r.outerRect)})',
  final ui.Path p => 'path(${_rect(p.getBounds())})',
  final ui.Image image => 'image(${image.width}x${image.height})',
  final ui.Color c => 'color(0x${c.toARGB32().toRadixString(16).padLeft(8, '0')})',
  final List<Object?> list => '[${list.map(describeArg).join(',')}]',
  final Enum e => e.name,
  final double d => fixed(d),
  final num n => '$n',
  final bool b => '$b',
  _ => arg.runtimeType.toString(),
};

/// A paint as text: exact ARGB, blend mode, style, stroke width, the shader's type (dart:ui does not expose a
/// gradient's colors, so only the type is recorded) and whether a mask filter is set.
String describePaint(ui.Paint p) {
  final argb = p.color.toARGB32().toRadixString(16).padLeft(8, '0');
  final shader = p.shader;
  final shaderText = shader == null ? 'none' : shader.runtimeType.toString();
  final mask = p.maskFilter == null ? 'none' : 'set';
  return 'paint(argb=0x$argb blend=${p.blendMode.name} style=${p.style.name} stroke=${fixed(p.strokeWidth)} '
      'shader=$shaderText mask=$mask)';
}

/// The 32-bit FNV-1a hash of [bytes], as eight hex digits.
String fnv1a(Uint8List bytes) {
  var hash = 0x811c9dc5;
  for (final b in bytes) {
    hash = ((hash ^ b) * 0x01000193) & 0xffffffff;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}

CityLayout lightLayout() => CityLayout.compute(size: tvSize, board: standardBoard(), rules: CityRules.standard);

Map<String, int> _built() => {for (final id in cityRoadIds.take(standardDistricts)) id: _recordBuiltTiles};

/// The life layer's draw calls for one frame at [seconds], by day or by night.
List<String> lifeFrameLines({required bool day, required double seconds, bool lights = true}) {
  final micros = (seconds * Duration.microsecondsPerSecond).round();
  final clock = CityLifeClock()..tick(Duration(microseconds: micros));
  final canvas = LightRecordCanvas();
  CityLifePainter(
    layout: lightLayout(),
    clock: clock,
    built: _built(),
    daylight: day,
    lights: lights,
  ).paint(canvas, tvSize);
  return canvas.lines;
}

/// The night glow line: the hash and length of the field the lit lamps bake to. By day there are no pools.
String glowLine({required bool day}) {
  if (day) return 'glow: none (day)';
  final built = _built();
  final lit = [
    for (final spot in cityLampSpots())
      if (spot.tileIndex < (built[spot.roadId] ?? 0))
        GlowLamp(
          gx: spot.gx,
          gy: spot.gy,
          hue: _recordLampHue,
          seat: cityRoadIds.indexOf(spot.roadId),
          tileIndex: spot.tileIndex,
        ),
  ];
  final bytes = buildGlowField(lit: lit, isPale: (tx, ty) => isCityPlazaCell((gx: tx, gy: ty)), caps: cityGlowCaps);
  return 'glow: ${fnv1a(bytes)} bytes=${bytes.length} lit=${lit.length}';
}

/// One step of the record: a heading, the life layer's draw calls, then the glow line.
List<String> stepLines(String label, {required bool day, required double seconds}) => [
  '## $label day=$day t=${fixed(seconds)}',
  ...lifeFrameLines(day: day, seconds: seconds),
  glowLine(day: day),
];

/// The first line where [got] and [want] differ, or null when they are equal. CRLF is read as LF: Windows checkouts
/// turn the LF fixtures into CRLF.
String? firstDifferentLine(String got, String want) {
  final a = got.replaceAll('\r\n', '\n').split('\n');
  final b = want.replaceAll('\r\n', '\n').split('\n');
  for (var i = 0; i < a.length || i < b.length; i++) {
    final x = i < a.length ? a[i] : '<end>';
    final y = i < b.length ? b[i] : '<end>';
    if (x != y) {
      String clip(String s) => s.length > 160 ? '${s.substring(0, 160)}...' : s;
      return 'line ${i + 1}: got "${clip(x)}" want "${clip(y)}"';
    }
  }
  return null;
}
