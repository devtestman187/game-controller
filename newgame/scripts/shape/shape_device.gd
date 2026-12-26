## Whether the screen is a phone, which has its own sizes of the controls (shape_fit.gd), or a tablet, TV or PC. Today's app
## calls a screen a tablet when its shorter side is at least 600 dp; a TV is told apart by device.gd.
extends RefCounted

const Same := preload("res://scripts/shape/shape_device.gd")
const Device := preload("res://scripts/device.gd")
const TABLET_SHORT_SIDE_DP := 600.0
## A dp is this many to the inch.
const DP_PER_INCH := 160.0


## size_px and dpi: the whole screen's, as DisplayServer gives them. A TV's picture is under 600 dp high too.
static func is_phone(size_px: Vector2, dpi: int, mobile: bool, tv: bool) -> bool:
	if not mobile or tv or dpi <= 0:
		return false
	return minf(size_px.x, size_px.y) * DP_PER_INCH / dpi < TABLET_SHORT_SIDE_DP


static func here() -> bool:
	return Same.is_phone(Vector2(DisplayServer.screen_get_size()), DisplayServer.screen_get_dpi(),
		OS.has_feature("mobile"), Device.is_tv())
