/// How the board's moving layer is drawn on one screen (M17 map3): the numbers that depend on the device,
/// not on the game.
library;

/// The device-dependent settings of one paint of the moving layer.
final class CityPaintSpec {
  /// Creates a spec; the defaults are a big screen at pixel ratio 1.
  const CityPaintSpec({this.minTokenDiameter = 0, this.phone = false, this.pixelRatio = 1.0});

  /// The smallest a token's head may be across, in frame px (the view divides its dp floor by the frame
  /// scale), so a small screen keeps tokens a thumb can see; 0 leaves the size to the stage.
  final double minTokenDiameter;

  /// Whether this is the phone-host frame, which shows fewer names and bigger marks.
  final bool phone;

  /// Physical px per frame px: the frame scale times the device's pixel ratio, which keeps text readable.
  final double pixelRatio;

  @override
  bool operator ==(Object other) =>
      other is CityPaintSpec &&
      other.minTokenDiameter == minTokenDiameter &&
      other.phone == phone &&
      other.pixelRatio == pixelRatio;

  @override
  int get hashCode => Object.hash(minTokenDiameter, phone, pixelRatio);
}
