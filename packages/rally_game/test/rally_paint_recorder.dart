import 'dart:typed_data';
import 'dart:ui' show Canvas, Color, Image, Offset, Paint, Paragraph, PaintingStyle, Path, Rect;

/// What kind of draw call was recorded.
enum RecKind { path, circle, oval, arc, line, image, other }

/// One recorded draw call: its kind, its bounds, its color, style and whether its paint blurs.
class RecDraw {
  RecDraw(this.kind, this.bounds, this.color, this.style, this.blurred, [this.strokeWidth = 0]);

  final RecKind kind;

  /// The paint's stroke width (0 for a fill). Not part of [signature].
  final double strokeWidth;
  final Rect bounds;
  final int color;
  final PaintingStyle style;
  final bool blurred;

  /// A text form that is equal exactly when two calls look the same.
  String get signature =>
      '${kind.name}|${bounds.left.toStringAsFixed(3)},${bounds.top.toStringAsFixed(3)},'
      '${bounds.right.toStringAsFixed(3)},${bounds.bottom.toStringAsFixed(3)}|$color|${style.name}|$blurred';
}

/// A canvas that records every draw call and ignores the rest. Its transform is the identity.
class RecordingCanvas implements Canvas {
  final draws = <RecDraw>[];

  Offset _shift = Offset.zero;
  final _saved = <Offset>[];

  void _add(RecKind kind, Rect bounds, Paint paint) => draws.add(
    RecDraw(
      kind,
      bounds.shift(_shift),
      paint.color.toARGB32(),
      paint.style,
      paint.maskFilter != null,
      paint.strokeWidth,
    ),
  );

  @override
  void save() => _saved.add(_shift);

  @override
  void restore() => _shift = _saved.removeLast();

  @override
  void translate(double dx, double dy) => _shift += Offset(dx, dy);

  int count(RecKind kind) => draws.where((d) => d.kind == kind).length;

  int get paths => count(RecKind.path);

  @override
  void drawPath(Path path, Paint paint) => _add(RecKind.path, path.getBounds(), paint);

  @override
  void drawCircle(Offset c, double radius, Paint paint) =>
      _add(RecKind.circle, Rect.fromCircle(center: c, radius: radius), paint);

  @override
  void drawOval(Rect rect, Paint paint) => _add(RecKind.oval, rect, paint);

  @override
  void drawArc(Rect rect, double startAngle, double sweepAngle, bool useCenter, Paint paint) =>
      _add(RecKind.arc, rect, paint);

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => _add(RecKind.line, Rect.fromPoints(p1, p2), paint);

  @override
  void drawRect(Rect rect, Paint paint) => _add(RecKind.other, rect, paint);

  /// An image draw: its box is the image's size at [offset].
  @override
  void drawImage(Image image, Offset offset, Paint paint) =>
      _add(RecKind.image, Rect.fromLTWH(offset.dx, offset.dy, image.width.toDouble(), image.height.toDouble()), paint);

  /// Text is recorded as an "other" call filled with no colour; its box is the paragraph's size.
  @override
  void drawParagraph(Paragraph paragraph, Offset offset) => draws.add(
    RecDraw(
      RecKind.other,
      Rect.fromLTWH(offset.dx, offset.dy, paragraph.width, paragraph.height).shift(_shift),
      0,
      PaintingStyle.fill,
      false,
    ),
  );

  @override
  Float64List getTransform() => Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// A color as a 32-bit value, for comparing fills.
int argb(Color c) => c.toARGB32();
