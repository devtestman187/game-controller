import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Canvas, PictureRecorder;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:party_host/src/city/art/city_marks.dart' show debugCityTextSink;
import 'package:party_host/src/city/art/city_overlay_painter.dart' show CityOverlayPainter;

/// The readability probe (City Rush readability for age 6, slice 2): walks the render tree of a pumped screen and records,
/// for every drawn text (every [RenderParagraph]), what a child's eye gets: the size it is drawn at in logical screen px
/// (font size x the paragraph's own text scaler x the whole transform to the screen, so a FittedBox, a Transform or the
/// host frame's scale all count), the lines, whether any of it is cut off, and whether it overlaps another text.
///
/// Canvas text: the map's place pills ("Cog Hill", "Center Plaza") and Bolts strip numbers are no RenderParagraph. The
/// probe repaints each CityOverlayPainter once on a throwaway canvas with the seam `debugCityTextSink` (city_marks.dart)
/// set, and measures what it reports like any text: pills are place labels (the smaller floor), numbers player text.
///
/// Place label or player text, the rule: a text with a `*Badge*` widget (PlayerBadge, ToyBadge, RoboBadge, a reveal
/// badge) among its ancestors is a "seat badge" and gets the smaller floor; every other text is "player text". Nothing
/// else decides, so a pill that holds a player's words is player text.
///
/// The floors come from the standard in the plan: phone (width up to 852) 14 px player text and 12 px badges; TV (width
/// 1280 and up) 2.5 percent of the screen's height for player text and 2 percent for badges.

/// The widest screen that counts as a phone; from [tvMinWidth] up it is a TV.
const phoneMaxWidth = 852.0;
const tvMinWidth = 1280.0;

/// Two texts overlap when their ink boxes share more than this many square px, and both sides of the shared box are over 1 px.
const _overlapMinArea = 6.0;

/// How far a text's ink box may stick out of a clip or the screen before it counts as cut off, in px.
const _clipTolerance = 1.0;

/// The most lines a child is asked to read.
const maxLines = 2;

/// Why a screen's floor is what it is: the floor for [badge] texts or player texts on a screen of [screen].
double readabilityFloor(Size screen, {required bool badge}) {
  if (screen.width >= tvMinWidth) return screen.height * (badge ? 0.02 : 0.025);
  return badge ? 12 : 14;
}

/// One distinct text on one screen at one size.
final class ReadabilityRow {
  ReadabilityRow({
    required this.screen,
    required this.size,
    required this.text,
    required this.px,
    required this.floor,
    required this.lines,
    required this.clipped,
    required this.overlaps,
    required this.isBadge,
    this.occurrence = 1,
    this.fontUnknown = false,
  });

  /// Which copy of this text on its screen and size this row is (1 = the first; the key of copy n >= 2 ends in `|#n`).
  final int occurrence;

  /// True when no size could be found for the text (no span, no inherited style says): the row fails.
  final bool fontUnknown;

  /// The screen's name and the size's label ("640x360").
  final String screen;
  final String size;

  /// The text, whitespace folded, at most 60 characters.
  final String text;

  /// The smallest drawn size of the text, in logical px.
  double px;

  /// The floor this text has to reach.
  final double floor;

  /// The most lines any copy of the text takes.
  int lines;

  /// Why a copy is cut off, or empty.
  String clipped;

  /// The other texts it overlaps (at most three, comma separated), or empty.
  String overlaps;

  /// Whether it sits in a badge (the smaller floor).
  final bool isBadge;

  /// The row's identity: what `knownFailures` lists.
  String get key => occurrence > 1 ? '$screen|$size|$text|#$occurrence' : '$screen|$size|$text';

  /// Why the row fails, or empty when it passes.
  String get failure {
    final why = <String>[
      if (fontUnknown) 'font' else if (px < floor - 0.01) 'size',
      if (lines > maxLines) 'lines',
      if (clipped.isNotEmpty) 'clipped',
      if (overlaps.isNotEmpty) 'overlap',
    ];
    return why.join('+');
  }

  bool get passes => failure.isEmpty;
}

final class _Seen {
  _Seen(this.paragraph, this.text, this.px, this.rect, this.lines, this.clipped, this.isBadge, this.fontUnknown);

  final RenderObject paragraph;
  final String text;
  final double px;
  final bool fontUnknown;

  /// The ink box in screen px.
  final Rect rect;
  final int lines;
  final String clipped;
  final bool isBadge;

  /// Where the text stands in the paint order of the walk (later paints over earlier).
  int order = 0;
}

/// Whether [node] is a solid-colored [ColoredBox] (what a full-frame beat or card is made of): nothing shows through it.
bool _isOpaqueCover(RenderBox node) {
  final creator = node.debugCreator;
  if (creator is! DebugCreator) return false;
  final widget = creator.element.widget;
  return widget is ColoredBox && widget.color.a >= 1.0 && node.size.width > 1 && node.size.height > 1;
}

/// Whether [inner] lies inside [outer], give or take the clip tolerance.
bool _within(Rect inner, Rect outer) =>
    inner.left >= outer.left - _clipTolerance &&
    inner.top >= outer.top - _clipTolerance &&
    inner.right <= outer.right + _clipTolerance &&
    inner.bottom <= outer.bottom + _clipTolerance;

/// Reads every visible text of the screen in [tester]'s tree. [screen] and [size] label the rows; [screenSize] is the
/// view's logical size. Exceptions the build or layout reported (a RenderFlex overflow) become one failing row each
/// kind: they are taken off the tester so the test does not die on them.
List<ReadabilityRow> probeReadability(WidgetTester tester, {required String screen, required String size}) {
  final view = tester.binding.renderViews.first;
  final screenSize = view.size;
  final screenRect = Offset.zero & screenSize;
  final allSeen = <_Seen>[];
  final canvases = <(RenderCustomPaint, int)>[];
  // Paint order: the walk is depth first, so a node later in it paints over every earlier node that is not its parent.
  var order = 0;
  // Opaque boxes (a ColoredBox with a solid color) and the order they paint at: a text under one, wholly inside it, is
  // covered, not shown to the player.
  final covers = <({int order, Rect rect})>[];
  void walk(RenderObject node) {
    order++;
    if (node is RenderParagraph) {
      final one = _read(node, screenRect);
      if (one != null) allSeen.add(one..order = order);
    }
    if (node is RenderCustomPaint && node.painter is CityOverlayPainter) canvases.add((node, order));
    if (node is RenderBox && node.hasSize && _isOpaqueCover(node) && !_hidden(node)) {
      covers.add((order: order, rect: MatrixUtils.transformRect(node.getTransformTo(null), Offset.zero & node.size)));
    }
    node.visitChildren(walk);
  }

  view.visitChildren(walk);
  // The map paints its place pills and Bolts numbers on a canvas: ask the painter to paint once more on a throwaway
  // canvas with the marks' test seam set, and read what it reports.
  for (final (canvas, at) in canvases) {
    allSeen.addAll(_readCanvas(canvas, screenRect).map((s) => s..order = at));
  }
  final seen = [
    for (final s in allSeen)
      if (!covers.any((c) => s.order < c.order && _within(s.rect, c.rect))) s,
  ];

  final rows = <String, ReadabilityRow>{};
  final copies = <String, int>{};
  for (var i = 0; i < seen.length; i++) {
    final a = seen[i];
    final overlaps = <String>[];
    for (var j = 0; j < seen.length; j++) {
      if (i == j) continue;
      final b = seen[j];
      // The same words drawn twice (an outline under its fill) are one text.
      if (a.text == b.text) continue;
      final shared = a.rect.intersect(b.rect);
      if (shared.width > 1 && shared.height > 1 && shared.width * shared.height > _overlapMinArea) {
        overlaps.add(b.text);
      }
    }
    // Each drawn copy of a text is its own row; the first keeps the plain key, copy n >= 2 gets `|#n`.
    final base = '$screen|$size|${a.text}';
    final occurrence = (copies[base] ?? 0) + 1;
    copies[base] = occurrence;
    final row = ReadabilityRow(
      screen: screen,
      size: size,
      text: a.text,
      px: a.px,
      floor: readabilityFloor(screenSize, badge: a.isBadge),
      lines: a.lines,
      clipped: a.clipped,
      overlaps: overlaps.take(3).join(' , '),
      isBadge: a.isBadge,
      occurrence: occurrence,
      fontUnknown: a.fontUnknown,
    );
    rows[row.key] = row;
  }
  // A layout exception (a RenderFlex overflow) is a failure of the screen, not of one text.
  for (var e = tester.takeException(); e != null; e = tester.takeException()) {
    final overflow = e.toString().contains('overflowed');
    final label = overflow ? '(RenderFlex overflow)' : '(exception ${e.runtimeType})';
    rows['$screen|$size|$label'] = ReadabilityRow(
      screen: screen,
      size: size,
      text: label,
      px: 999,
      floor: 0,
      lines: 0,
      clipped: overflow ? 'overflow' : 'exception',
      overlaps: '',
      isBadge: false,
    );
  }
  return rows.values.toList();
}

/// The texts the map painter [node] paints on its canvas: pill names (place labels, the smaller floor) and Bolts numbers
/// (player text). Size is the drawn size times the transform to the screen, as for a paragraph.
List<_Seen> _readCanvas(RenderCustomPaint node, Rect screenRect) {
  if (!node.hasSize || !node.attached || _hidden(node)) return const [];
  final painter = node.painter;
  if (painter == null) return const [];
  final toScreen = node.getTransformTo(null);
  final scale = math.sqrt(toScreen.entry(0, 0) * toScreen.entry(0, 0) + toScreen.entry(1, 0) * toScreen.entry(1, 0));
  final found = <_Seen>[];
  debugCityTextSink = (text, fontPx, box, {required isNumber}) {
    final rect = MatrixUtils.transformRect(toScreen, box);
    if (!rect.overlaps(screenRect)) return;
    final off =
        rect.left < screenRect.left - _clipTolerance ||
        rect.top < screenRect.top - _clipTolerance ||
        rect.right > screenRect.right + _clipTolerance ||
        rect.bottom > screenRect.bottom + _clipTolerance;
    found.add(_Seen(node, text, fontPx * scale, rect, 1, off ? 'screen' : '', !isNumber, false));
  };
  try {
    painter.paint(Canvas(PictureRecorder()), node.size);
  } finally {
    debugCityTextSink = null;
  }
  return found;
}

/// One paragraph as the eye gets it, or null when it is not drawn (empty, hidden, or wholly off the screen or its clip).
_Seen? _read(RenderParagraph p, Rect screenRect) {
  if (!p.hasSize || !p.attached) return null;
  final plain = p.text.toPlainText(includeSemanticsLabels: false);
  final folded = plain.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (folded.isEmpty) return null;
  // An icon is a glyph in a private-use slot (or a placeholder), not words: its size is the icon's, not a text's.
  if (plain.runes.every((r) => (r >= 0xE000 && r <= 0xF8FF) || r == 0xFFFC || r >= 0xF0000)) return null;
  if (_hidden(p)) return null;

  final toScreen = p.getTransformTo(null);
  final scale = math.sqrt(toScreen.entry(0, 0) * toScreen.entry(0, 0) + toScreen.entry(1, 0) * toScreen.entry(1, 0));
  final font = _smallestFont(p.text, _inheritedFontSize(p));
  final px = font == null ? 0.0 : p.textScaler.scale(font) * scale;

  final boxes = p.getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: plain.length));
  var local = boxes.isEmpty
      ? Offset.zero & p.size
      : boxes.map((b) => b.toRect()).reduce((a, b) => a.expandToInclude(b));
  if (local.isEmpty) local = Offset.zero & p.size;
  final rect = MatrixUtils.transformRect(toScreen, local);

  // Wholly outside the screen: a page waiting off to the side, not a text the player sees.
  if (!rect.overlaps(screenRect)) return null;

  final why = <String>[];
  if (rect.left < screenRect.left - _clipTolerance ||
      rect.top < screenRect.top - _clipTolerance ||
      rect.right > screenRect.right + _clipTolerance ||
      rect.bottom > screenRect.bottom + _clipTolerance) {
    why.add('screen');
  }
  if (p.didExceedMaxLines) why.add('maxLines');
  // Text wider than its own box is cut by the paragraph's clip (the default overflow); an ellipsis shows as maxLines.
  if (boxes.any((b) => b.right > p.size.width + _clipTolerance) && p.overflow == TextOverflow.clip) why.add('wide');
  RenderObject child = p;
  for (var parent = p.parent; parent != null; parent = parent.parent) {
    if (parent is RenderAbstractViewport) {
      child = parent;
      continue;
    }
    final clip = parent.describeApproximatePaintClip(child);
    if (clip != null) {
      final global = MatrixUtils.transformRect(parent.getTransformTo(null), clip);
      if (!rect.overlaps(global)) return null;
      if (rect.left < global.left - _clipTolerance ||
          rect.top < global.top - _clipTolerance ||
          rect.right > global.right + _clipTolerance ||
          rect.bottom > global.bottom + _clipTolerance) {
        why.add('clip');
      }
    }
    child = parent;
  }

  return _Seen(
    p,
    folded.length > 60 ? folded.substring(0, 60) : folded,
    px,
    rect,
    _lineCount(boxes),
    why.toSet().join('+'),
    _inBadge(p),
    font == null,
  );
}

/// The font size the paragraph's surroundings give a span that says none: the nearest DefaultTextStyle above the
/// widget that made it, or null when there is none with a size.
double? _inheritedFontSize(RenderParagraph p) {
  final creator = p.debugCreator;
  if (creator is! DebugCreator) return null;
  return creator.element.getInheritedWidgetOfExactType<DefaultTextStyle>()?.style.fontSize;
}

/// How many lines the text boxes make: boxes that share more than half of the smaller height are on one line.
int _lineCount(List<TextBox> boxes) {
  final rows = <({double top, double bottom})>[];
  for (final box in boxes) {
    final height = box.bottom - box.top;
    var matched = false;
    for (var i = 0; i < rows.length; i++) {
      final shared = math.min(rows[i].bottom, box.bottom) - math.max(rows[i].top, box.top);
      final smaller = math.min(rows[i].bottom - rows[i].top, height);
      if (shared > smaller / 2) {
        rows[i] = (top: math.min(rows[i].top, box.top), bottom: math.max(rows[i].bottom, box.bottom));
        matched = true;
        break;
      }
    }
    if (!matched) rows.add((top: box.top, bottom: box.bottom));
  }
  return math.max(rows.length, 1);
}

/// The smallest font size any text run of [span] has, with styles inherited down the spans and then from [fallback]
/// (the surrounding default style). Null (unknown) when a text run has no size from either: never a guessed 14.
double? _smallestFont(InlineSpan span, double? fallback) {
  var smallest = double.infinity;
  var unknown = false;
  void visit(InlineSpan s, double? inherited) {
    final size = s.style?.fontSize ?? inherited;
    if (s is TextSpan && (s.text ?? '').trim().isNotEmpty) {
      if (size == null) {
        unknown = true;
      } else {
        smallest = math.min(smallest, size);
      }
    }
    if (s is TextSpan) {
      for (final child in s.children ?? const <InlineSpan>[]) {
        visit(child, size);
      }
    }
  }

  visit(span, fallback);
  if (unknown) return null;
  return smallest.isFinite ? smallest : (span.style?.fontSize ?? fallback);
}

/// The keys in [known] that are stale: the row now passes, or there is no such row any more. Each must be removed.
List<String> staleKnownKeys(List<ReadabilityRow> rows, Set<String> known) {
  final byKey = {for (final r in rows) r.key: r};
  return [
    for (final k in known)
      if (byKey[k] == null || byKey[k]!.passes) k,
  ];
}

/// Whether the paragraph is not drawn: under an Offstage subtree or a fully transparent layer.
bool _hidden(RenderObject p) {
  for (RenderObject? node = p.parent; node != null; node = node.parent) {
    if (node is RenderOffstage && node.offstage) return true;
    if (node is RenderOpacity && node.opacity == 0) return true;
    if (node is RenderAnimatedOpacity && node.opacity.value == 0) return true;
  }
  return false;
}

/// Whether a `*Badge*` widget is among the paragraph's ancestors (the place-label rule of this probe).
bool _inBadge(RenderParagraph p) {
  final creator = p.debugCreator;
  if (creator is! DebugCreator) return false;
  var found = false;
  creator.element.visitAncestorElements((e) {
    if (e.widget.runtimeType.toString().contains('Badge')) {
      found = true;
      return false;
    }
    return true;
  });
  return found;
}

/// The table: a summary on top, then one row per text. [known] are the keys listed as today's failures; one that now
/// passes is marked "now passes", one that fails and is not listed is marked "NEW FAILURE". [notCovered] go in the header.
String readabilityTable(List<ReadabilityRow> rows, Set<String> known, List<String> notCovered) {
  final sizes = <String>[];
  for (final r in rows) {
    if (!sizes.contains(r.size)) sizes.add(r.size);
  }
  final out = StringBuffer()
    ..writeln('# City Rush readability table')
    ..writeln()
    ..writeln('Rows: ${rows.length}. Failing rows: ${rows.where((r) => !r.passes).length}.')
    ..writeln(
      'Failures per size: ${sizes.map((s) => '$s=${rows.where((r) => r.size == s && !r.passes).length}').join(', ')}.',
    )
    ..writeln('Rows per size: ${sizes.map((s) => '$s=${rows.where((r) => r.size == s).length}').join(', ')}.');
  for (final line in notCovered) {
    out.writeln('NOT COVERED: $line');
  }
  out
    ..writeln()
    ..writeln('| screen | size | text | px | floor | lines | clipped | overlaps | result |')
    ..writeln('|---|---|---|---|---|---|---|---|---|');
  String cell(String s) => s.replaceAll('|', '/');
  for (final r in rows) {
    final listed = known.contains(r.key);
    final result = r.passes
        ? (listed ? 'now passes' : 'pass')
        : (listed ? 'FAIL (known) ${r.failure}' : 'FAIL ${r.failure}');
    out.writeln(
      '| ${cell(r.screen)} | ${r.size} | ${cell(r.text)}${r.occurrence > 1 ? ' |#${r.occurrence}'.replaceAll('|', '/') : ''} | ${r.px.toStringAsFixed(1)} | ${r.floor.toStringAsFixed(1)} | '
      '${r.lines} | ${cell(r.clipped)} | ${cell(r.overlaps)} | $result |',
    );
  }
  return out.toString();
}

/// The failing keys as Dart string literals, one per line, ready for a `knownFailures` set.
String readabilityKeyLiterals(List<ReadabilityRow> rows) {
  String literal(String key) => "  '${key.replaceAll(r'\', r'\\').replaceAll("'", r"\'").replaceAll(r'$', r'\$')}',";
  return rows.where((r) => !r.passes).map((r) => literal(r.key)).join('\n');
}

/// Writes [content] to [path], making the folder first.
void writeReadabilityFile(String path, String content) {
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(content);
}
