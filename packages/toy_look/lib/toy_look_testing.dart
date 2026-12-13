import 'dart:typed_data';
import 'dart:ui';

/// Test helpers for code that paints a toy_look board. Not exported from the main barrel: import this file only from
/// tests. It depends on dart:ui alone, so a package with no flutter_test dependency can use it too.

/// One recorded draw call: the method name, the positional arguments exactly as given, and the paint it used
/// (null for a draw that takes none).
final class ToyDrawCall {
  const ToyDrawCall(this.name, this.args, this.paint);

  /// The dart:ui Canvas method name, for example `drawRect`.
  final String name;

  /// The geometry and other arguments as they were passed.
  final List<Object?> args;

  /// The paint the call used, or null.
  final ToyPaintRecord? paint;
}

/// The parts of a Paint a test can compare. dart:ui keeps shaders and mask filters opaque, so those are recorded
/// by type name only: null when the paint has none.
final class ToyPaintRecord {
  ToyPaintRecord._({
    required this.argb,
    required this.blend,
    required this.style,
    required this.strokeWidth,
    required this.shaderType,
    required this.maskFilterType,
  });

  /// Reads the comparable parts of [paint].
  factory ToyPaintRecord.of(Paint paint) {
    return ToyPaintRecord._(
      argb: paint.color.toARGB32(),
      blend: paint.blendMode,
      style: paint.style,
      strokeWidth: paint.strokeWidth,
      shaderType: paint.shader?.runtimeType.toString(),
      maskFilterType: paint.maskFilter?.runtimeType.toString(),
    );
  }

  /// The paint color as ARGB, for example 0xFFFF0000 for opaque red.
  final int argb;

  /// The blend mode.
  final BlendMode blend;

  /// Fill or stroke.
  final PaintingStyle style;

  /// The stroke width in logical pixels.
  final double strokeWidth;

  /// The runtime type of the shader, or null when no shader is set.
  final String? shaderType;

  /// The runtime type of the mask filter, or null when none is set.
  final String? maskFilterType;
}

/// A canvas that records every draw call it is asked for, in order, in [calls].
///
/// Only the draw methods listed here are recorded. State changes (save, translate, clip and so on) and any draw
/// method not listed are accepted and ignored, so a test that depends on one must not rely on this canvas for it.
final class ToyRecordingCanvas implements Canvas {
  /// Every recorded draw call, in the order it was made.
  final List<ToyDrawCall> calls = <ToyDrawCall>[];

  /// The identity transform: this canvas is never turned.
  @override
  Float64List getTransform() => Float64List.fromList(<double>[
    1, 0, 0, 0, //
    0, 1, 0, 0, //
    0, 0, 1, 0, //
    0, 0, 0, 1, //
  ]);

  @override
  void drawRect(Rect rect, Paint paint) => _record('drawRect', [rect], paint);

  @override
  void drawRRect(RRect rrect, Paint paint) => _record('drawRRect', [rrect], paint);

  @override
  void drawDRRect(RRect outer, RRect inner, Paint paint) => _record('drawDRRect', [outer, inner], paint);

  @override
  void drawOval(Rect rect, Paint paint) => _record('drawOval', [rect], paint);

  @override
  void drawCircle(Offset c, double radius, Paint paint) => _record('drawCircle', [c, radius], paint);

  @override
  void drawArc(Rect rect, double startAngle, double sweepAngle, bool useCenter, Paint paint) =>
      _record('drawArc', [rect, startAngle, sweepAngle, useCenter], paint);

  @override
  void drawPath(Path path, Paint paint) => _record('drawPath', [path], paint);

  @override
  void drawLine(Offset p1, Offset p2, Paint paint) => _record('drawLine', [p1, p2], paint);

  @override
  void drawPaint(Paint paint) => _record('drawPaint', const [], paint);

  @override
  void drawImage(Image image, Offset offset, Paint paint) => _record('drawImage', [image, offset], paint);

  @override
  void drawImageRect(Image image, Rect src, Rect dst, Paint paint) =>
      _record('drawImageRect', [image, src, dst], paint);

  @override
  void drawColor(Color color, BlendMode blendMode) => calls.add(ToyDrawCall('drawColor', [color, blendMode], null));

  @override
  void drawShadow(Path path, Color color, double elevation, bool transparentOccluder) =>
      calls.add(ToyDrawCall('drawShadow', [path, color, elevation, transparentOccluder], null));

  @override
  void drawPoints(PointMode pointMode, List<Offset> points, Paint paint) =>
      _record('drawPoints', [pointMode, points], paint);

  /// Calls that are not recorded (state changes and unlisted draws) do nothing and return nothing.
  @override
  dynamic noSuchMethod(Invocation invocation) => null;

  void _record(String name, List<Object?> args, Paint paint) {
    calls.add(ToyDrawCall(name, args, ToyPaintRecord.of(paint)));
  }
}
