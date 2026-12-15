import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rally_game/rally_game.dart';
import 'package:toy_look/toy_look.dart';

/// Support for rally_light_record_test.dart, rally_light_calm_test.dart and rally_light_bob_test.dart: a canvas that
/// writes every call as one text line, the fixed demo view, the byte digest of a rasterized board, and the fixture
/// compare. Everything the fixtures hold is text.

/// The board size every record and every raster uses.
const recordSize = Size(960, 540);

/// A canvas that writes one line per call: the method name, then each positional argument. Every image a call
/// draws is also kept, in order, so [imageLines] can hash it afterwards.
class LightRecordCanvas implements ui.Canvas {
  final List<String> lines = [];
  final List<ui.Image> images = [];

  /// Writes a section heading line.
  void mark(String text) => lines.add('-- $text');

  /// The identity transform: this canvas is never turned (the painters only read it to size accessories).
  @override
  Float64List getTransform() => Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final name = invocation.memberName.toString().replaceAll(RegExp(r'^Symbol\("|"\)$'), '');
    for (final a in invocation.positionalArguments) {
      if (a is ui.Image) images.add(a);
    }
    final args = invocation.positionalArguments.map(describeArg).join(' ');
    lines.add('$name $args'.trimRight());
    return null;
  }

  /// The byte hash of each image drawn so far, one line each. Call inside `tester.runAsync`.
  Future<List<String>> imageLines() async => [
    for (var i = 0; i < images.length; i++)
      'image#$i ${images[i].width}x${images[i].height} fnv=${fnv1a((await images[i].toByteData())!.buffer.asUint8List())}',
  ];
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

const _fixtureDir = 'test/fixtures';

/// The path of the fixture [name].
String fixturePath(String name) => '$_fixtureDir/rally_light_record_$name.txt';

/// Compares [lines] with the fixture [name], writing it first when it is missing (the test then fails once).
///
/// When the environment variable RALLY_UPDATE_FIXTURES is `1` and the fixture text differs, the fixture file is
/// overwritten with [lines] and the test fails once, so the new text can be checked before the rerun. Without the
/// variable a difference simply fails the test and the file is left alone.
void expectFixture(String name, List<String> lines) {
  final path = fixturePath(name);
  final text = '${lines.join('\n')}\n';
  final file = File(path);
  if (!file.existsSync()) {
    file.createSync(recursive: true);
    file.writeAsStringSync(text);
    fail('fixture written: $path (check it, then rerun)');
  }
  final want = file.readAsStringSync();
  if (firstDifferentLine(text, want) != null && Platform.environment['RALLY_UPDATE_FIXTURES'] == '1') {
    file.writeAsStringSync(text);
    fail('fixture updated: $path (check it, then rerun)');
  }
  expect(firstDifferentLine(text, want), isNull, reason: 'record $name differs from $path');
}

// ---------------------------------------------------------------------------------------------------------------
// The fixed demo view.

const _speeds = [3.0, 2.0, 0.2, 1.5, 0.5, 4.0, 0.0, 2.5];
const _tiers = [0, 1, 2, 0, 1, 2, 0, 1];
const _cpuSlots = {2, 5, 7};
const _bodies = [
  Color(0xFFE53935),
  Color(0xFF1E88E5),
  Color(0xFF43A047),
  Color(0xFFFDD835),
  Color(0xFF8E24AA),
  Color(0xFFFB8C00),
  Color(0xFF00ACC1),
  Color(0xFFEC407A),
];

/// Eight cars at set spots along loop A, in slot order: one with speed 4 (bobbing), one resting, three computer cars,
/// and all three drift tiers. Their speeds and heads do not depend on [time].
/// With [drifting] false every tier is 0, so no track sparks fly (they keep sim time).
List<RallyCarView> demoCars({double shift = 0, bool drifting = true}) {
  final track = RallyTrack.loopA;
  return [
    for (var i = 0; i < 8; i++)
      () {
        final progress = (i * track.length / 8 + 1.0 + shift) % track.length;
        final p = track.pointAt(progress);
        final t = track.tangentAt(progress);
        return RallyCarView(
          id: 'c$i',
          x: p.dx,
          y: p.dy,
          heading: math.atan2(t.dy, t.dx),
          speed: _speeds[i],
          driftTier: drifting ? _tiers[i] : 0,
          // A car past tier 0 is always drifting in the sim; the tier-0 cars stand for cars not drifting.
          drifting: drifting && _tiers[i] > 0,
          boostRemaining: 0,
          progress: progress,
          lap: 0,
          place: i + 1,
          kind: _cpuSlots.contains(i) ? SlotKind.cpu : SlotKind.phone,
        );
      }(),
  ];
}

/// The body, accessory and face of each demo car.
Map<String, RallyCarLook> demoLooks() => {
  for (var i = 0; i < 8; i++)
    'c$i': RallyCarLook(
      body: _bodies[i],
      accessory: ToyAccessory.values[i % ToyAccessory.values.length],
      face: ToyFace.values[i % ToyFace.values.length],
      cpu: _cpuSlots.contains(i),
    ),
};

/// The demo view at sim time [time]: loop A (every item kind, two critters on its verge), the cars, a rabbit warning
/// and the rabbit.
RallyView demoView(double time, {List<RallyCarView>? cars}) => RallyView(
  track: RallyTrack.loopA,
  time: time,
  cars: cars ?? demoCars(),
  rabbitWarningRemaining: 0.8,
  rabbitActive: true,
);

/// The draw calls of the layers in the viewer's order (tree shadows, items, each car, scenery with each glow right after its sprite), the ground
/// pools first at normal detail, then one hash line per image drawn. Call inside `tester.runAsync`.
Future<List<String>> recordLayers(RallyView view, {required RallyDetail detail, bool daylight = false}) async {
  final stage = rallyFitTrack(recordSize, view.track);
  final scenery = rallyScenery(view.track);
  final looks = demoLooks();
  final canvas = LightRecordCanvas();
  final pools = RallyLightPools();
  if (detail == RallyDetail.normal && !daylight) {
    canvas.mark('pools');
    // The pool image is a decoded field: wait for it so the record holds the draw.
    await pools.update(scenery);
    pools.paint(canvas, stage, scenery);
  }
  canvas.mark('treeShadows');
  paintRallyTreeShadows(canvas, stage, scenery, detail: detail, daylight: daylight);
  canvas.mark('items');
  paintRallyItems(canvas, stage, view, detail: detail, time: view.time, daylight: daylight);
  final cars = [...view.cars]..sort((a, b) => (a.x + a.y).compareTo(b.x + b.y));
  for (final car in cars) {
    canvas.mark('car ${car.id}');
    paintRallyCar(canvas, stage, car, looks[car.id]!, detail: detail, time: view.time, daylight: daylight);
  }
  canvas.mark('scenery');
  paintRallyScenery(canvas, stage, scenery, time: view.time, detail: detail, withGlow: true, daylight: daylight);
  canvas.mark('images');
  final hashes = await canvas.imageLines();
  pools.dispose();
  return [...canvas.lines, ...hashes];
}

/// The text line of a rasterized board: the FNV-1a hash of its rawRgba bytes. Call inside `tester.runAsync`.
Future<String> rasterLine(CustomPainter painter) async {
  final recorder = ui.PictureRecorder();
  painter.paint(ui.Canvas(recorder), recordSize);
  final picture = recorder.endRecording();
  final image = await picture.toImage(recordSize.width.toInt(), recordSize.height.toInt());
  final data = await image.toByteData();
  final bytes = data!.buffer.asUint8List();
  image.dispose();
  picture.dispose();
  return 'raster ${recordSize.width.toInt()}x${recordSize.height.toInt()} bytes=${bytes.length} fnv=${fnv1a(bytes)}';
}

/// The whole board painter for [view], as the viewer builds it with no calm.
RallyBoardPainter demoPainter(
  RallyView view, {
  required RallyDetail detail,
  RallyLightPools? pools,
  bool daylight = false,
}) => RallyBoardPainter(view: view, looks: demoLooks(), detail: detail, pools: pools, daylight: daylight);

/// The whole board painted on a [LightRecordCanvas], with its image hashes. Call inside `tester.runAsync`.
Future<List<String>> recordBoard(CustomPainter painter) async {
  final canvas = LightRecordCanvas();
  painter.paint(canvas, recordSize);
  return [...canvas.lines, ...await canvas.imageLines()];
}

/// How the viewer is told to stand still: not at all, the system setting, or Effects off.
enum CalmMode { none, system, effectsOff }

/// Mounts the viewer's board for [view] under [mode] and returns the painter the viewer built.
///
/// With [time] the board stands under a [ToyBoardTime] that follows it (a null value means no scope).
Future<RallyBoardPainter> mountBoard(
  WidgetTester tester,
  RallyView view,
  CalmMode mode, {
  ValueNotifier<ToyTime?>? time,
}) async {
  tester.view.physicalSize = recordSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final look = ToyLook.build(palette: ToyPalette.sunny, tv: true, effects: mode != CalmMode.effectsOff);
  final board = SizedBox.fromSize(
    size: recordSize,
    child: RallyBoard(
      frame: RallyFrame.of(view),
      context: (
        roster: const {},
        playerId: null,
        wholeMatch: true,
        padRects: const <Rect>[],
        hudRects: const <Rect>[],
        pxPerMm: 1.0,
        characters: const {},
      ),
    ),
  );
  await tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(size: recordSize, disableAnimations: mode == CalmMode.system),
        child: ToyLookScope(
          look: look,
          child: time == null
              ? board
              : ValueListenableBuilder<ToyTime?>(
                  valueListenable: time,
                  // The board is the builder's child, so a flip rebuilds only the scope, never the board itself.
                  child: board,
                  builder: (context, value, child) => value == null ? child! : ToyBoardTime(time: value, child: child!),
                ),
        ),
      ),
    ),
  );
  RallyBoardPainter painter() => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((c) => c.painter)
      .whereType<RallyBoardPainter>()
      .single;
  // The night pools are a decoded image that arrives a moment after the first paint: wait for it (at most 100 x 20 ms)
  // so every record holds the pools draw. The board repaints itself when the image is in.
  for (var i = 0; i < 100 && !painter().daylight && painter().pools?.image == null; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump();
  }
  // The repaint the image's arrival asked for is built by the next frame: take it now, so no rebuild is left pending.
  await tester.pump();
  return painter();
}

/// A loop A copy with no items: only the road and the scenery stand on it.
final RallyTrack bareTrack = RallyTrack(
  id: 'bare',
  waypoints: RallyTrack.loopA.waypoints,
  items: const [],
  corners: const [],
  rabbitProgress: 0,
);
