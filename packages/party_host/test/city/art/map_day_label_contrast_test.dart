import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:connection/connection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/party_host.dart';
import 'package:party_host/src/city/art/city_marks.dart' show cityDistrictInk, debugCityTextSink;
import 'package:party_host/src/city/art/city_overlay_painter.dart' show CityOverlayPainter;
import 'package:party_host/src/city/art/city_painter.dart' show CityPainter;
import 'package:party_host/src/city/city_demo_snapshot.dart';
import 'package:party_host/src/city/city_snapshot.dart';
import 'package:party_host/src/city/stop_cards.dart' show stopBuildId, stopCards;
import 'package:party_host/src/city/stubs.dart';
import 'package:party_host/src/night/city_night_provider.dart';
import 'package:party_host/src/night/night_settings.dart';
import 'package:party_host/src/night/opening_plan.dart';
import 'package:party_host/src/title/title_clock.dart';
import 'package:party_host/src/ui/map_home_stage.dart';
import 'package:party_host/src/ui/map_home_stop.dart';
import 'package:party_host/src/ui/opening_screen.dart';
import 'package:protocol/protocol.dart' show ChoiceShop;

import '../../support/all_looks.dart';
import '../../support/host_harness.dart';
import '../../support/night_harness.dart';
import 'city_art_support.dart';

/// Day-board label contrast guard (4f3b). Every on-map label must keep at least 4.5:1 (WCAG relative luminance)
/// between its text colour and its backing, at each of six sites, on the day board.
///
/// Method, per label:
/// - Text colour: from the span's style (inherited from DefaultTextStyle when the span has none); canvas pill names
///   and Bolts numbers come from the map painter's test seam (debugCityTextSink) and use the look's ink.
/// - Backing: the nearest painted fill under a text run, read from the widget tree (a DecoratedBox, ColoredBox,
///   Material or Physical widget colour, blended when translucent). With no such fill, the board pixel under the
///   glyph box, sampled with the text hidden. A canvas pill is one painted shape (fill with an outline), so its backing
///   is read from its own padding, just left and right of the glyph box, skipping ink-like (outline) pixels.
/// - The method is proved first: a known pair with literal colours, then the same sites on a night board.
/// - Every label is printed: site, label, text colour, backing colour, ratio.

/// The map's district pills: their text is drawn in the dark map ink, not the look's.
const _districtNames = {'Cog Hill', 'Candy Harbor', 'Lantern Ridge', 'Pepper Park'};

const _inkTol = 40;
const _minRatio = 4.5;
const _roster = [GamePlayer(id: 'p1', number: 1, nickname: 'Ann'), GamePlayer(id: 'p2', number: 2, nickname: 'Bo')];
final _boundaryKey = GlobalKey();

void _pick(String id) {}
void _step(String id, int delta) {}
void _noop() {}

typedef _Row = ({String text, Color ink, Color backing, double ratio, String src, bool dimmed});

final class _Label {
  _Label(this.text, this.ink, this.box, {this.node, this.fill, this.opacity = 1});
  final String text;
  final Color ink;
  final Rect box;
  final RenderParagraph? node;
  final Color? fill;

  /// The product of every Opacity, AnimatedOpacity and FadeTransition above the label.
  final double opacity;
}

/// Labels the opening's Bolts map dims on purpose, with the map, by day and by night (the real rail drawn as a picture:
/// only Bolts and Build lit). They are printed with their painted colour but not held to 4.5:1. The name is the label's
/// text; the test checks the dimmed set found on the board equals this list, so it cannot grow or drift unseen.
const _dimmedOnPurpose = {
  '30': 'the rail timer tile is dimmed with the map',
  'Time': 'the rail timer tile is dimmed with the map',
  'Less': 'the Less tile is dimmed with the map',
  '+2': 'the Save tile is dimmed with the map',
  'Save': 'the Save tile is dimmed with the map',
  'Ready': 'the Lock tile is dimmed with the map',
};

/// The dimming layers of the board, in boundary coordinates: the rail's per-tile scrims.
List<({Rect box, Color color})> _scrims(WidgetTester tester, RenderRepaintBoundary boundary) {
  final out = <({Rect box, Color color})>[];
  for (final e
      in find
          .byWidgetPredicate(
            (w) =>
                w is ClipRRect &&
                w.key is ValueKey<String> &&
                (w.key! as ValueKey<String>).value.startsWith('railScrim-'),
          )
          .evaluate()) {
    final child = (e.widget as ClipRRect).child;
    final box = e.renderObject;
    if (child is! ColoredBox || box is! RenderBox || !box.attached) continue;
    out.add((box: MatrixUtils.transformRect(box.getTransformTo(boundary), Offset.zero & box.size), color: child.color));
  }
  return out;
}

/// The opacity a fade above [e] applies: Opacity, AnimatedOpacity and FadeTransition multiplied together.
double _opacityAbove(Element e) {
  var o = 1.0;
  e.visitAncestorElements((a) {
    final w = a.widget;
    if (w is Opacity) o *= w.opacity;
    if (w is AnimatedOpacity) o *= w.opacity;
    if (w is FadeTransition) o *= w.opacity.value;
    return true;
  });
  return o;
}

double _lum(Color c) {
  double lin(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
}

double _ratio(Color a, Color b) {
  final x = _lum(a);
  final y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

int _gap(Color a, Color b) =>
    [((a.r - b.r) * 255).abs(), ((a.g - b.g) * 255).abs(), ((a.b - b.b) * 255).abs()].reduce(math.max).round();

String _hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Color? _spanInk(InlineSpan s, Color? inherited) {
  // An outline layer (the Title's stroked copy of its word) has a foreground paint, no ink: the fill layer above it is
  // read, and _labels fails when a foreground-only word has no fill copy.
  if (s.style?.foreground != null) return null;
  final c = s.style?.color ?? inherited;
  if (s is TextSpan && (s.text ?? '').trim().isNotEmpty && c != null) return c;
  if (s is TextSpan) {
    for (final child in s.children ?? const <InlineSpan>[]) {
      final found = _spanInk(child, c);
      if (found != null) return found;
    }
  }
  return null;
}

/// Whether [s] holds words drawn with a foreground paint (a stroke or gradient) and so has no ink colour to measure.
bool _hasForegroundWords(InlineSpan s) {
  if (s is! TextSpan) return false;
  if (s.style?.foreground != null && (s.text ?? '').trim().isNotEmpty) return true;
  return (s.children ?? const <InlineSpan>[]).any(_hasForegroundWords);
}

InlineSpan _hide(InlineSpan s) {
  if (s is TextSpan) {
    return TextSpan(
      text: s.text,
      style: (s.style ?? const TextStyle()).copyWith(color: const Color(0x00000000)),
      children: [for (final c in s.children ?? const <InlineSpan>[]) _hide(c)],
    );
  }
  return s;
}

/// The nearest painted fill above [e] in the widget tree: the first opaque colour found walking up, with any
/// translucent colours met on the way blended over it. Null when no opaque fill is found.
Color? _fillAbove(Element e) {
  final layers = <Color>[];
  var opaque = false;
  e.visitAncestorElements((a) {
    final w = a.widget;
    Color? c;
    if (w is DecoratedBox && w.position == DecorationPosition.background) {
      final d = w.decoration;
      if (d is BoxDecoration) c = d.color;
    } else if (w is ColoredBox) {
      c = w.color;
    } else if (w is Material) {
      c = w.color ?? (w.type == MaterialType.canvas ? Theme.of(a).canvasColor : null);
    } else if (w is PhysicalModel) {
      c = w.color;
    } else if (w is PhysicalShape) {
      c = w.color;
    }
    if (c != null) {
      layers.add(c);
      if (c.a >= 1) {
        opaque = true;
        return false;
      }
    }
    return true;
  });
  if (!opaque) return null;
  var base = layers.last;
  for (var i = layers.length - 2; i >= 0; i--) {
    base = Color.alphaBlend(layers[i], base);
  }
  return base;
}

/// An icon-font code point (private use area), drawn as a Text but not a word.
bool _isIconRune(int r) => (r >= 0xE000 && r <= 0xF8FF) || r >= 0xF0000;

/// The text labels a site draws: canvas pill names and numbers, then paragraphs, all inside [boundary].
List<_Label> _labels(WidgetTester tester, RenderRepaintBoundary boundary, Color canvasInk) {
  final found = <_Label>[];
  final foregroundOnly = <String>[];
  void walk(RenderObject node) {
    if (node is RenderCustomPaint && node.painter is CityOverlayPainter && node.attached && node.hasSize) {
      final toBoundary = node.getTransformTo(boundary);
      debugCityTextSink = (text, fontPx, box, {required isNumber}) {
        final ink = _districtNames.contains(text) ? cityDistrictInk : canvasInk;
        found.add(_Label(text, ink, MatrixUtils.transformRect(toBoundary, box)));
      };
      try {
        node.painter!.paint(ui.Canvas(ui.PictureRecorder()), node.size);
      } finally {
        debugCityTextSink = null;
      }
    }
    if (node is RenderParagraph && node.attached && node.hasSize) {
      final plain = node.text.toPlainText().trim();
      final creator = node.debugCreator;
      final element = creator is DebugCreator ? creator.element : null;
      final inherited = element?.getInheritedWidgetOfExactType<DefaultTextStyle>()?.style.color;
      final ink = _spanInk(node.text, inherited);
      if (plain.isNotEmpty && ink == null && _hasForegroundWords(node.text)) foregroundOnly.add(plain);
      if (plain.isNotEmpty && ink != null && !plain.runes.every(_isIconRune)) {
        final local = node.getBoxesForSelection(
          TextSelection(baseOffset: 0, extentOffset: node.text.toPlainText().length),
        );
        final rect = local.isEmpty
            ? Offset.zero & node.size
            : local.map((b) => b.toRect()).reduce((a, b) => a.expandToInclude(b));
        found.add(
          _Label(
            plain,
            ink,
            MatrixUtils.transformRect(node.getTransformTo(boundary), rect),
            node: node,
            fill: element == null ? null : _fillAbove(element),
            opacity: element == null ? 1 : _opacityAbove(element),
          ),
        );
      }
    }
    node.visitChildren(walk);
  }

  tester.binding.renderViews.first.visitChildren(walk);
  // A stroked outline copy of a word is skipped only when a fill copy of the same text is measured too.
  for (final text in foregroundOnly) {
    if (!found.any((l) => l.text == text)) {
      fail('span "$text" has only a foreground paint, so it is not measured');
    }
  }
  return found;
}

typedef _Shot = ({List<int> px, int w, int h});

Future<_Shot> _shot(WidgetTester tester, RenderRepaintBoundary boundary) async {
  final image = (await tester.runAsync(() => boundary.toImage()))!;
  final data = (await tester.runAsync(() => image.toByteData()))!;
  return (px: data.buffer.asUint8List(), w: image.width, h: image.height);
}

/// The dominant opaque colour inside [box] (16 levels per channel, averaged over its pixels), skipping pixels within
/// [_inkTol] of [skipInk] when given. Null when nothing is left to sample.
Color? _dominant(_Shot s, Rect box, {Color? skipInk}) {
  final inkR = skipInk == null ? -999 : (skipInk.r * 255).round();
  final inkG = skipInk == null ? -999 : (skipInk.g * 255).round();
  final inkB = skipInk == null ? -999 : (skipInk.b * 255).round();
  final buckets = <int, ({int n, int r, int g, int b})>{};
  for (var y = math.max(0, box.top.floor()); y < math.min(s.h, box.bottom.ceil()); y++) {
    for (var x = math.max(0, box.left.floor()); x < math.min(s.w, box.right.ceil()); x++) {
      if (!box.contains(Offset(x + 0.5, y + 0.5))) continue;
      final i = (y * s.w + x) * 4;
      if (s.px[i + 3] < 255) continue;
      if ((s.px[i] - inkR).abs() <= _inkTol &&
          (s.px[i + 1] - inkG).abs() <= _inkTol &&
          (s.px[i + 2] - inkB).abs() <= _inkTol) {
        continue;
      }
      final key = ((s.px[i] >> 4) << 8) | ((s.px[i + 1] >> 4) << 4) | (s.px[i + 2] >> 4);
      final cur = buckets[key];
      buckets[key] = (
        n: (cur?.n ?? 0) + 1,
        r: (cur?.r ?? 0) + s.px[i],
        g: (cur?.g ?? 0) + s.px[i + 1],
        b: (cur?.b ?? 0) + s.px[i + 2],
      );
    }
  }
  if (buckets.isEmpty) return null;
  final top = buckets.values.reduce((a, b) => a.n >= b.n ? a : b);
  return Color.from(alpha: 1, red: top.r / top.n / 255, green: top.g / top.n / 255, blue: top.b / top.n / 255);
}

/// The pill's own fill beside a canvas label: the pixels 2.5 px left, right, above and below the glyph box that are
/// opaque and not ink-like (so not the outline). The lowest-ratio one wins.
Color? _padBacking(_Shot s, _Label l) {
  Color? worst;
  var worstRatio = double.infinity;
  for (final at in [
    Offset(l.box.left - 2.5, l.box.center.dy),
    Offset(l.box.right + 2.5, l.box.center.dy),
    Offset(l.box.center.dx, l.box.top - 2.5),
    Offset(l.box.center.dx, l.box.bottom + 2.5),
  ]) {
    final x = at.dx.floor();
    final y = at.dy.floor();
    if (x < 0 || y < 0 || x >= s.w || y >= s.h) continue;
    final i = (y * s.w + x) * 4;
    if (s.px[i + 3] < 255) continue;
    final c = Color.from(alpha: 1, red: s.px[i] / 255, green: s.px[i + 1] / 255, blue: s.px[i + 2] / 255);
    if ((s.px[i] - (l.ink.r * 255).round()).abs() <= _inkTol &&
        (s.px[i + 1] - (l.ink.g * 255).round()).abs() <= _inkTol &&
        (s.px[i + 2] - (l.ink.b * 255).round()).abs() <= _inkTol) {
      continue;
    }
    final r = _ratio(l.ink, c);
    if (r < worstRatio) {
      worstRatio = r;
      worst = c;
    }
  }
  return worst;
}

/// Measures every label inside [_boundaryKey]'s boundary: one row per label.
Future<List<_Row>> _rows(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
  }
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final canvasInk = ToyLookScope.of(tester.element(find.byType(CityMapView))).colors.ink;
  final labels = _labels(tester, boundary, canvasInk);
  final shown = await _shot(tester, boundary);
  // The board with every text run hidden: the pixel behind each run, for runs with no fill above them and to check a
  // fill found in the widget tree against what is really painted under the run (a painter can sit between them).
  final needHidden = labels.where((l) => l.node != null).toList();
  _Shot? hidden;
  if (needHidden.isNotEmpty) {
    final saved = {for (final l in needHidden) l.node!: l.node!.text};
    for (final l in needHidden) {
      l.node!.text = _hide(saved[l.node!]!);
    }
    await tester.pump();
    hidden = await _shot(tester, boundary);
    for (final l in needHidden) {
      l.node!.text = saved[l.node!]!;
    }
    await tester.pump();
  }
  final scrims = _scrims(tester, boundary);
  final rows = <_Row>[];
  for (final l in labels) {
    Color? backing;
    var src = 'pill';
    if (l.node == null) {
      backing = _padBacking(shown, l);
    } else {
      final pixel = _dominant(hidden!, l.box);
      // A widget fill counts only when the board pixel under the run agrees with it (24 levels per channel);
      // otherwise a painter drew a nearer fill, and the pixel is the backing.
      if (l.fill != null && pixel != null && _gap(l.fill!, pixel) <= 24) {
        backing = l.fill;
        src = 'fill';
      } else {
        backing = pixel;
        src = l.fill == null ? 'pixel' : 'pixel, not fill ${_hex(l.fill!)}';
      }
    }
    if (backing == null) {
      rows.add((text: l.text, ink: l.ink, backing: const Color(0x00000000), ratio: 0, src: 'UNSAMPLED', dimmed: false));
    } else {
      // The painted ink: the text colour faded by every Opacity above it over the backing, then dimmed by every scrim
      // laid over the label's centre (the backing pixel already includes the scrim, as it is read from the board).
      var ink = l.opacity < 1 ? Color.alphaBlend(l.ink.withValues(alpha: l.opacity), backing) : l.ink;
      var dimmed = l.opacity < 1;
      for (final s in scrims) {
        if (s.box.contains(l.box.center)) {
          ink = Color.alphaBlend(s.color, ink);
          dimmed = true;
        }
      }
      rows.add((text: l.text, ink: ink, backing: backing, ratio: _ratio(ink, backing), src: src, dimmed: dimmed));
    }
  }
  return rows;
}

/// Prints every label of [site] and returns its lowest-ratio row.
_Row _report(String site, String board, List<_Row> rows) {
  for (final r in rows) {
    debugPrint(
      '4f3b $board $site: "${r.text}" painted text ${_hex(r.ink)} on ${_hex(r.backing)} (${r.src}) '
      'ratio ${r.ratio.toStringAsFixed(2)}${r.dimmed ? ' DIMMED ON PURPOSE (${_dimmedOnPurpose[r.text]})' : ''}',
    );
  }
  expect(rows, isNotEmpty, reason: '$site draws no labels, so nothing was measured');
  final dimmed = {
    for (final r in rows)
      if (r.dimmed) r.text,
  };
  final expected = site == 'opening_bolts_map' ? _dimmedOnPurpose.keys.toSet() : <String>{};
  expect(dimmed, expected, reason: '$board $site: the dimmed labels are not the ones listed on purpose');
  final held = rows.where((r) => !r.dimmed).toList();
  expect(held, isNotEmpty, reason: '$site: every label is dimmed, so nothing was held to 4.5:1');
  final worst = held.reduce((a, b) => a.ratio <= b.ratio ? a : b);
  debugPrint(
    '4f3b $board $site WORST "${worst.text}" text ${_hex(worst.ink)} on ${_hex(worst.backing)} '
    'ratio ${worst.ratio.toStringAsFixed(2)} of ${held.length} held labels (${rows.length} drawn)',
  );
  return worst;
}

Future<void> _check(WidgetTester tester, String site, String board) async {
  final worst = _report(site, board, await _rows(tester));
  expect(worst.src, isNot('UNSAMPLED'), reason: '$site: "${worst.text}" has no backing to sample');
  expect(worst.ratio, greaterThanOrEqualTo(_minRatio), reason: '$board $site: "${worst.text}" is below 4.5:1');
}

/// Pumps [screen] with a running City Rush night under a Look Night start and [time], after [rounds] rounds.
Future<void> _pumpNight(WidgetTester tester, Widget screen, MapTime time, {int rounds = 1}) async {
  await pumpHost(tester, screen: screen, overrides: [gamePlayersProvider.overrideWith(TestRoster.new)]);
  final container = appContainer(tester);
  (container.read(gamePlayersProvider.notifier) as TestRoster).put(_roster);
  container.read(lookSettingsProvider.notifier).setChoice(LookChoice.night);
  container.read(lookSettingsProvider.notifier).setMapTime(time);
  container.read(partyNightProvider.notifier).start(length: NightLength.five, awards: threeAwards);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  final night = container.read(cityNightProvider)!;
  for (var i = 0; i < rounds; i++) {
    night.applyRound(const StubRoundPlacing());
  }
  container.read(cityNightProvider.notifier).commit();
  await tester.pumpAndSettle();
}

MapHomeStage _stage({required bool reveal}) => MapHomeStage(
  stop: MapHomeStop(
    game: 1,
    secondsLeft: 30,
    totalSeconds: 40,
    lockedIds: const {},
    seatCount: 2,
    isReveal: reveal,
    before: cityDemoSnapshot(),
    revealSteps: const [],
  ),
);

Future<void> _opening(WidgetTester tester, MapTime time, {required int nexts}) async {
  await pumpHost(
    tester,
    screen: RepaintBoundary(
      key: _boundaryKey,
      child: Consumer(
        builder: (BuildContext context, WidgetRef ref, Widget? _) {
          final night = ref.watch(cityNightProvider);
          if (night == null) return const SizedBox();
          return OpeningScreen(
            plan: OpeningPlan.from(night: night, kids: false, long: true),
            snapshot: citySnapshot(night),
            nameOf: (id) => id,
          );
        },
      ),
    ),
  );
  final container = appContainer(tester);
  container.read(lookSettingsProvider.notifier).setChoice(LookChoice.night);
  container.read(lookSettingsProvider.notifier).setMapTime(time);
  container.read(cityNightProvider.notifier).start(
    const NightSettings(length: NightLength.five, cityRush: true),
    const ['p1', 'p2'],
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  for (var i = 0; i < nexts; i++) {
    await tester.tap(find.byKey(const Key('openingNext')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }
  // Let every fade-in finish, so a label is measured at full opacity.
  for (var i = 0; i < 4; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

/// A board-paint stand-in with no map: a solid colour, painted by a CustomPainter (so no widget fill sits under it).
final class _Solid extends CustomPainter {
  const _Solid(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(Offset.zero & size, Paint()..color = color);
  @override
  bool shouldRepaint(_Solid old) => old.color != color;
}

Future<_Row> _knownRow(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    RepaintBoundary(
      key: _boundaryKey,
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    ),
  );
  await tester.pump();
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
  final labels = _labels(tester, boundary, const Color(0xFF000000));
  expect(labels, hasLength(1));
  final l = labels.single;
  final hiddenSource = l.fill == null;
  Color? backing = l.fill;
  if (hiddenSource) {
    final saved = l.node!.text;
    l.node!.text = _hide(saved);
    await tester.pump();
    backing = _dominant(await _shot(tester, boundary), l.box);
    l.node!.text = saved;
  }
  final ink = l.opacity < 1 ? Color.alphaBlend(l.ink.withValues(alpha: l.opacity), backing!) : l.ink;
  return (
    text: l.text,
    ink: ink,
    backing: backing!,
    ratio: _ratio(ink, backing),
    src: hiddenSource ? 'pixel' : 'fill',
    dimmed: false,
  );
}

void main() {
  group('method proof 1: a known pair', () {
    // Expected values are published WCAG figures, not computed here: black on white is 21:1, and #767676 on white is
    // the 4.54:1 boundary pair.
    testWidgets('widget fill: black on white measures 21:1', (tester) async {
      final r = await _knownRow(
        tester,
        const ColoredBox(
          color: Color(0xFFFFFFFF),
          child: Center(
            child: Text('Known', style: TextStyle(color: Color(0xFF000000), fontSize: 40)),
          ),
        ),
      );
      debugPrint('4f3b known fill: ${_hex(r.ink)} on ${_hex(r.backing)} ratio ${r.ratio.toStringAsFixed(3)}');
      expect(r.src, 'fill');
      expect(r.backing, const Color(0xFFFFFFFF));
      expect(r.ratio, closeTo(21.0, 0.01));
    });

    testWidgets('widget fill: #767676 on white measures 4.54:1', (tester) async {
      final r = await _knownRow(
        tester,
        const DecoratedBox(
          decoration: BoxDecoration(color: Color(0xFFFFFFFF)),
          child: Center(
            child: Text('Known', style: TextStyle(color: Color(0xFF767676), fontSize: 40)),
          ),
        ),
      );
      debugPrint('4f3b known fill: ${_hex(r.ink)} on ${_hex(r.backing)} ratio ${r.ratio.toStringAsFixed(3)}');
      expect(r.ratio, closeTo(4.54, 0.01));
    });

    testWidgets('board pixel with the text hidden: #767676 on a painted white board measures 4.54:1', (tester) async {
      final r = await _knownRow(
        tester,
        const CustomPaint(
          painter: _Solid(Color(0xFFFFFFFF)),
          child: Center(
            child: Text('Known', style: TextStyle(color: Color(0xFF767676), fontSize: 40)),
          ),
        ),
      );
      debugPrint('4f3b known pixel: ${_hex(r.ink)} on ${_hex(r.backing)} ratio ${r.ratio.toStringAsFixed(3)}');
      expect(r.src, 'pixel');
      expect(r.backing, const Color(0xFFFFFFFF));
      expect(r.ratio, closeTo(4.54, 0.01));
    });

    testWidgets('a fade is counted: black at half opacity on white paints a mid grey, 3.98:1', (tester) async {
      // Half black over white is sRGB 0.5, relative luminance 0.2140, so its ratio against white is
      // 1.05 / 0.2640 = 3.98.
      final r = await _knownRow(
        tester,
        const ColoredBox(
          color: Color(0xFFFFFFFF),
          child: Opacity(
            opacity: 0.5,
            child: Center(
              child: Text('Known', style: TextStyle(color: Color(0xFF000000), fontSize: 40)),
            ),
          ),
        ),
      );
      expect((r.ink.toARGB32() & 0xFFFFFF) >> 16, closeTo(0x80, 1));
      expect(r.ratio, closeTo(3.98, 0.01));
    });

    testWidgets('a label whose only ink is a foreground paint fails with a clear reason', (tester) async {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF000000);
      String? failure;
      try {
        await _knownRow(
          tester,
          ColoredBox(
            color: const Color(0xFFFFFFFF),
            child: Center(
              child: Text('Known', style: TextStyle(foreground: stroke, fontSize: 40)),
            ),
          ),
        );
      } on TestFailure catch (e) {
        failure = e.message;
      }
      expect(failure, contains('span "Known" has only a foreground paint, so it is not measured'));
    });

    testWidgets('a stroked word with a fill copy of the same text is measured through the fill copy', (tester) async {
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF000000);
      await tester.pumpWidget(
        RepaintBoundary(
          key: _boundaryKey,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ColoredBox(
              color: const Color(0xFFFFFFFF),
              child: Stack(
                children: [
                  Text('Known', style: TextStyle(foreground: stroke, fontSize: 40)),
                  const Text('Known', style: TextStyle(color: Color(0xFF000000), fontSize: 40)),
                ],
              ),
            ),
          ),
        ),
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(_boundaryKey));
      final labels = _labels(tester, boundary, const Color(0xFF000000));
      expect(labels, hasLength(1));
      expect(labels.single.ink, const Color(0xFF000000));
    });

    testWidgets('a low pair is reported low: #aaaaaa on white measures 2.32:1', (tester) async {
      final r = await _knownRow(
        tester,
        const ColoredBox(
          color: Color(0xFFFFFFFF),
          child: Center(
            child: Text('Known', style: TextStyle(color: Color(0xFFAAAAAA), fontSize: 40)),
          ),
        ),
      );
      expect(r.ratio, closeTo(2.32, 0.01));
      expect(r.ratio, lessThan(_minRatio));
    });
  });

  for (final board in ['night', 'day']) {
    final time = board == 'night' ? MapTime.night : MapTime.day;
    final tag = board == 'night' ? 'method proof 2 (night board)' : 'day board';

    group(tag, () {
      testWidgets('stop_reveal_map: every label reaches 4.5:1', (tester) async {
        await _pumpNight(tester, RepaintBoundary(key: _boundaryKey, child: _stage(reveal: true)), time);
        await _check(tester, 'stop_reveal_map', board);
      });

      testWidgets('map_home_stage: every label reaches 4.5:1', (tester) async {
        await _pumpNight(tester, RepaintBoundary(key: _boundaryKey, child: _stage(reveal: false)), time);
        await _check(tester, 'map_home_stage', board);
      });

      testWidgets('map_shop_body: every label reaches 4.5:1', (tester) async {
        await tester.pumpWidget(
          RepaintBoundary(
            key: _boundaryKey,
            child: ToyLookScope(
              look: ToyLook.build(palette: board == 'night' ? ToyPalette.night : ToyPalette.sunny, tv: false),
              child: MaterialApp(
                home: Scaffold(
                  body: MapShopBody(
                    snapshot: cityDemoSnapshot(),
                    me: 'me',
                    ownColor: null,
                    pillText: 'Test',
                    daylight: board == 'day',
                    round: MapShopRound(
                      cards: stopCards(bolts: 3, tileCost: 3, buildCap: 1, tilesLeft: 1, nextTileGated: false),
                      pickedId: stopBuildId,
                      count: 1,
                      locked: false,
                      isPaused: false,
                      leftMs: () => 30000,
                    ),
                    shop: const ChoiceShop(bolts: 3, tilesBuilt: 0, roadLength: 4, tokenIndex: 0),
                    actions: const MapShopActions(onPick: _pick, onStep: _step, onLock: _noop, onUndo: _noop),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await _check(tester, 'map_shop_body', board);
      });

      testWidgets('opening_beats: every label reaches 4.5:1', (tester) async {
        await _opening(tester, time, nexts: 0);
        await _check(tester, 'opening_beats', board);
      });

      testWidgets('opening_bolts_map: every label reaches 4.5:1', (tester) async {
        await _opening(tester, time, nexts: 3);
        await _check(tester, 'opening_bolts_map', board);
      });

      testWidgets('night_lobby_tokens: every label reaches 4.5:1', (tester) async {
        await pumpHost(
          tester,
          screen: RepaintBoundary(key: _boundaryKey, child: const NightLobbyScreen()),
        );
        final container = appContainer(tester);
        container.read(lookSettingsProvider.notifier).setChoice(LookChoice.night);
        container.read(lookSettingsProvider.notifier).setMapTime(time);
        await tester.pump(const Duration(milliseconds: 300));
        await _check(tester, 'night_lobby_tokens', board);
      });

      testWidgets('title_scene: every label reaches 4.5:1', (tester) async {
        final origin = DateTime(2026, 12, 8, 12);
        await pumpHostLook(
          tester,
          HostLook.tv,
          clock: () => DateTime(2026, 12, 8, board == 'night' ? 23 : 12),
          screen: RepaintBoundary(
            key: _boundaryKey,
            child: const TitleScene(stage: TitleStage.home),
          ),
          stillSky: false,
          overrides: [
            titleClockProvider.overrideWithValue(() => origin.subtract(const Duration(milliseconds: 500))),
            titleClockOriginProvider.overrideWithValue(origin),
          ],
        );
        await tester.pump();
        final painter = tester
            .widgetList<CustomPaint>(find.descendant(of: find.byType(CityMapView), matching: find.byType(CustomPaint)))
            .map((paint) => paint.painter)
            .whereType<CityPainter>()
            .first;
        await untilBuilt(tester, painter.cache, tester.getSize(find.byType(CityMapView)), () {});
        await tester.pump(const Duration(seconds: 3));
        await _check(tester, 'title_scene', board);
      });
    });
  }
}
